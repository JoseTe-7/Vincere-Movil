'use strict';
/**
 * VincereHandball relay.
 *
 * What it does (and nothing else):
 *  1. Rendezvous. A camera keeps one outbound "control" WebSocket open. When a viewer connects to
 *     the same room, the relay tells the camera, the camera opens a dedicated "data" WebSocket for
 *     that viewer, and the relay pipes the two sockets together byte for byte. Everything the app
 *     speaks over that pipe (HTTP-like requests, WebSocket messages, clip downloads) is opaque to
 *     the relay. Nothing is stored.
 *  2. Pairing-code lookup. The 6-digit code the camera shows is registered here as a SHA-256 hash;
 *     a viewer that only knows the code asks for the room(s) behind that hash. Rate limited.
 *  3. ICE servers. Live video is WebRTC and flows peer to peer (or through a TURN server); this
 *     service hands both sides STUN/TURN servers, with short-lived TURN credentials, only for rooms
 *     whose camera is online. The video itself never passes through this process.
 *
 * Camera authentication: the first time a room id is used, its secret is bound to it (kept as a
 * hash on disk), so nobody who merely saw a QR code can impersonate the camera later.
 * The relay operator can see the tunnelled traffic, as with any relay: run your own.
 */
const http = require('http');
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const { WebSocketServer, WebSocket } = require('ws');

const config = {
  port: Number(process.env.PORT || 8080),
  trustProxy: process.env.TRUST_PROXY === '1',
  stunUrls: (process.env.STUN_URLS || 'stun:stun.l.google.com:19302,stun:stun1.l.google.com:19302').split(',').map((s) => s.trim()).filter(Boolean),
  turnUrls: (process.env.TURN_URLS || '').split(',').map((s) => s.trim()).filter(Boolean),
  turnSecret: process.env.TURN_SECRET || '', // coturn `static-auth-secret` (TURN REST API credentials)
  turnTtl: Number(process.env.TURN_TTL || 86400),
  turnUsername: process.env.TURN_USERNAME || '', // static credentials alternative
  turnCredential: process.env.TURN_CREDENTIAL || '',
  meteredDomain: process.env.METERED_DOMAIN || '', // e.g. myapp.metered.live
  meteredApiKey: process.env.METERED_API_KEY || '',
  roomsFile: process.env.ROOMS_FILE || path.join(__dirname, 'data', 'rooms.json'),
  maxSessionsPerRoom: Number(process.env.MAX_SESSIONS_PER_ROOM || 8),
  maxBufferedBytes: Number(process.env.MAX_BUFFERED_BYTES || 8 * 1024 * 1024),
  pairTimeoutMs: Number(process.env.DATA_SOCKET_TIMEOUT_MS || 10000),
  pingIntervalMs: Number(process.env.PING_INTERVAL_MS || 25000),
  roomRetentionDays: 90,
};

const ROOM_RE = /^[0-9a-f]{32}$/;
const SECRET_RE = /^[0-9a-f]{32,128}$/;
const HASH_RE = /^[0-9a-f]{64}$/;
const SID_RE = /^[0-9a-f]{16,64}$/;

const sha256 = (s) => crypto.createHash('sha256').update(s).digest('hex');
const safeEqual = (a, b) => {
  const x = Buffer.from(a), y = Buffer.from(b);
  return x.length === y.length && crypto.timingSafeEqual(x, y);
};

// region State ------------------------------------------------------------------------------

/** room id -> { secretHash, lastSeen, control: ws|null, codeHash: string|null, sessions: Map } */
const rooms = new Map();

function loadRooms() {
  try {
    const saved = JSON.parse(fs.readFileSync(config.roomsFile, 'utf8'));
    const cutoff = Date.now() - config.roomRetentionDays * 86400000;
    for (const [id, r] of Object.entries(saved)) {
      if (ROOM_RE.test(id) && HASH_RE.test(r.secretHash) && r.lastSeen > cutoff) {
        rooms.set(id, { secretHash: r.secretHash, lastSeen: r.lastSeen, control: null, codeHash: null, sessions: new Map() });
      }
    }
  } catch (_) { /* first run */ }
}

let saveTimer = null;
function saveRoomsSoon() {
  if (saveTimer) return;
  saveTimer = setTimeout(() => {
    saveTimer = null;
    const out = {};
    for (const [id, r] of rooms) out[id] = { secretHash: r.secretHash, lastSeen: r.lastSeen };
    try {
      fs.mkdirSync(path.dirname(config.roomsFile), { recursive: true });
      fs.writeFileSync(config.roomsFile + '.tmp', JSON.stringify(out));
      fs.renameSync(config.roomsFile + '.tmp', config.roomsFile);
    } catch (e) {
      console.error('could not persist rooms:', e.message);
    }
  }, 2000);
  saveTimer.unref?.();
}

/** Sliding-window limiter keyed by string. */
function limiter(max, windowMs) {
  const hits = new Map();
  return (key) => {
    const now = Date.now();
    const recent = (hits.get(key) || []).filter((t) => now - t < windowMs);
    if (recent.length >= max) { hits.set(key, recent); return false; }
    recent.push(now);
    hits.set(key, recent);
    return true;
  };
}
const resolveLimit = limiter(10, 60000);
const viewerLimit = limiter(30, 60000);
const iceLimit = limiter(30, 60000);
const cameraLimit = limiter(60, 60000);

setInterval(() => {
  // Forget idle limiter state is not needed (windows are filtered on use); drop long-offline rooms.
  const cutoff = Date.now() - config.roomRetentionDays * 86400000;
  for (const [id, r] of rooms) if (!r.control && r.lastSeen < cutoff) rooms.delete(id);
}, 3600000).unref();

function clientIp(req) {
  if (config.trustProxy) {
    const fwd = String(req.headers['x-forwarded-for'] || '').split(',')[0].trim();
    if (fwd) return fwd;
  }
  return req.socket.remoteAddress || 'unknown';
}

// endregion

// region ICE servers ------------------------------------------------------------------------

let meteredCache = { at: 0, servers: null };

async function turnServers(room) {
  if (config.meteredDomain && config.meteredApiKey) {
    if (meteredCache.servers && Date.now() - meteredCache.at < 10 * 60000) return meteredCache.servers;
    try {
      const res = await fetch(`https://${config.meteredDomain}/api/v1/turn/credentials?apiKey=${encodeURIComponent(config.meteredApiKey)}`);
      if (res.ok) {
        const servers = await res.json();
        meteredCache = { at: Date.now(), servers };
        return servers;
      }
    } catch (e) {
      console.error('metered fetch failed:', e.message);
    }
    return meteredCache.servers || [];
  }
  if (config.turnUrls.length && config.turnSecret) {
    // TURN REST API (coturn `use-auth-secret`): username = expiry:label, credential = HMAC-SHA1.
    const expiry = Math.floor(Date.now() / 1000) + config.turnTtl;
    const username = `${expiry}:${room.slice(0, 8)}`;
    const credential = crypto.createHmac('sha1', config.turnSecret).update(username).digest('base64');
    return [{ urls: config.turnUrls, username, credential }];
  }
  if (config.turnUrls.length && config.turnUsername) {
    return [{ urls: config.turnUrls, username: config.turnUsername, credential: config.turnCredential }];
  }
  return [];
}

async function iceServers(room) {
  const servers = [];
  if (config.stunUrls.length) servers.push({ urls: config.stunUrls });
  servers.push(...(await turnServers(room)));
  return { iceServers: servers, ttlSeconds: Math.min(config.turnTtl, 3600) };
}

// endregion

// region HTTP -------------------------------------------------------------------------------

function json(res, status, body) {
  const text = JSON.stringify(body);
  res.writeHead(status, { 'content-type': 'application/json', 'cache-control': 'no-store', 'content-length': Buffer.byteLength(text) });
  res.end(text);
}

function readBody(req, limit = 4096) {
  return new Promise((resolve, reject) => {
    let size = 0; const chunks = [];
    req.on('data', (c) => { size += c.length; if (size > limit) { reject(new Error('too large')); req.destroy(); } else chunks.push(c); });
    req.on('end', () => resolve(Buffer.concat(chunks).toString('utf8')));
    req.on('error', reject);
  });
}

const server = http.createServer(async (req, res) => {
  const url = new URL(req.url, 'http://relay');
  try {
    if (req.method === 'GET' && url.pathname === '/health') {
      let online = 0; for (const r of rooms.values()) if (r.control) online++;
      return json(res, 200, { ok: true, camerasOnline: online });
    }
    if (req.method === 'GET' && url.pathname === '/v1/ice') {
      if (!iceLimit(clientIp(req))) return json(res, 429, { error: 'rate_limited' });
      const id = url.searchParams.get('room') || '';
      const room = rooms.get(id);
      if (!ROOM_RE.test(id) || !room || !room.control) return json(res, 404, { error: 'camera_offline' });
      return json(res, 200, await iceServers(id));
    }
    if (req.method === 'POST' && url.pathname === '/v1/resolve') {
      if (!resolveLimit(clientIp(req))) return json(res, 429, { error: 'rate_limited' });
      let body;
      try { body = JSON.parse(await readBody(req)); } catch (_) { return json(res, 400, { error: 'bad_request' }); }
      const codeHash = String((body && body.codeHash) || '');
      if (!HASH_RE.test(codeHash)) return json(res, 400, { error: 'bad_request' });
      const found = [];
      for (const [id, r] of rooms) if (r.control && r.codeHash && safeEqual(r.codeHash, codeHash)) found.push(id);
      return json(res, 200, { rooms: found.slice(0, 3) });
    }
    json(res, 404, { error: 'not_found' });
  } catch (e) {
    json(res, 500, { error: 'internal' });
  }
});

// endregion

// region WebSocket pipes --------------------------------------------------------------------

const wss = new WebSocketServer({ noServer: true, maxPayload: 4 * 1024 * 1024, perMessageDeflate: false });

server.on('upgrade', (req, socket, head) => {
  const url = new URL(req.url, 'http://relay');
  const route = { '/v1/camera': onCamera, '/v1/camera-data': onCameraData, '/v1/viewer': onViewer }[url.pathname];
  if (!route) { socket.write('HTTP/1.1 404 Not Found\r\n\r\n'); return socket.destroy(); }
  wss.handleUpgrade(req, socket, head, (ws) => {
    ws.isAlive = true;
    ws.on('pong', () => { ws.isAlive = true; });
    ws.on('error', () => {});
    route(ws, req, url);
  });
});

const closeWith = (ws, code, reason) => { try { ws.close(code, reason); } catch (_) { try { ws.terminate(); } catch (__) {} } };

function onCamera(ws, req, url) {
  const id = url.searchParams.get('room') || '';
  const secret = url.searchParams.get('secret') || '';
  if (!cameraLimit(clientIp(req))) return closeWith(ws, 4429, 'rate_limited');
  if (!ROOM_RE.test(id) || !SECRET_RE.test(secret)) return closeWith(ws, 4400, 'bad_request');
  let room = rooms.get(id);
  const secretHash = sha256(secret);
  if (room && !safeEqual(room.secretHash, secretHash)) return closeWith(ws, 4401, 'unauthorized');
  if (!room) {
    room = { secretHash, lastSeen: Date.now(), control: null, codeHash: null, sessions: new Map() };
    rooms.set(id, room);
  }
  // A camera reconnecting replaces its stale control socket.
  if (room.control && room.control !== ws) closeWith(room.control, 4000, 'replaced');
  room.control = ws;
  room.lastSeen = Date.now();
  saveRoomsSoon();

  ws.on('message', (data, isBinary) => {
    if (isBinary) return;
    let msg; try { msg = JSON.parse(data.toString()); } catch (_) { return; }
    if (msg && msg.t === 'hello' && HASH_RE.test(String(msg.codeHash || ''))) room.codeHash = msg.codeHash;
  });
  ws.on('close', () => {
    if (room.control === ws) {
      room.control = null;
      room.codeHash = null;
      room.lastSeen = Date.now();
      saveRoomsSoon();
      for (const s of room.sessions.values()) closeWith(s.viewer, 4404, 'camera_offline');
    }
  });
  ws.send(JSON.stringify({ t: 'ready' }));
}

function onViewer(ws, req, url) {
  const id = url.searchParams.get('room') || '';
  if (!viewerLimit(clientIp(req))) return closeWith(ws, 4429, 'rate_limited');
  const room = rooms.get(id);
  if (!ROOM_RE.test(id) || !room || !room.control) return closeWith(ws, 4404, 'camera_offline');
  if (room.sessions.size >= config.maxSessionsPerRoom) return closeWith(ws, 4503, 'room_full');

  const sid = crypto.randomBytes(12).toString('hex');
  const session = { viewer: ws, camera: null, pending: [], pendingBytes: 0, timer: null };
  room.sessions.set(sid, session);
  session.timer = setTimeout(() => { if (!session.camera) closeWith(ws, 4408, 'camera_timeout'); }, config.pairTimeoutMs);

  ws.on('message', (data, isBinary) => {
    if (session.camera) return forward(session.camera, ws, data, isBinary);
    session.pendingBytes += data.length;
    if (session.pendingBytes > config.maxBufferedBytes) return closeWith(ws, 4413, 'too_large');
    session.pending.push([data, isBinary]);
  });
  ws.on('close', () => {
    clearTimeout(session.timer);
    room.sessions.delete(sid);
    if (session.camera) closeWith(session.camera, 1000, 'viewer_gone');
    else if (room.control && room.control.readyState === WebSocket.OPEN) room.control.send(JSON.stringify({ t: 'gone', sid }));
  });
  room.control.send(JSON.stringify({ t: 'viewer', sid }));
}

function onCameraData(ws, req, url) {
  const id = url.searchParams.get('room') || '';
  const secret = url.searchParams.get('secret') || '';
  const sid = url.searchParams.get('sid') || '';
  const room = rooms.get(id);
  if (!ROOM_RE.test(id) || !SECRET_RE.test(secret) || !SID_RE.test(sid) || !room || !safeEqual(room.secretHash, sha256(secret))) {
    return closeWith(ws, 4401, 'unauthorized');
  }
  const session = room.sessions.get(sid);
  if (!session || session.camera) return closeWith(ws, 4404, 'no_such_session');
  clearTimeout(session.timer);
  session.camera = ws;
  for (const [data, isBinary] of session.pending) forward(ws, session.viewer, data, isBinary);
  session.pending = []; session.pendingBytes = 0;
  ws.on('message', (data, isBinary) => forward(session.viewer, ws, data, isBinary));
  ws.on('close', () => closeWith(session.viewer, 1000, 'camera_closed'));
}

function forward(to, from, data, isBinary) {
  if (to.readyState !== WebSocket.OPEN) return;
  // The app flow-controls downloads with credits; this only protects the relay if a peer misbehaves.
  if (to.bufferedAmount > config.maxBufferedBytes) { closeWith(to, 4413, 'backpressure'); closeWith(from, 4413, 'backpressure'); return; }
  to.send(data, { binary: isBinary });
}

// Detect half-dead mobile links: ping everybody, drop who did not answer the previous ping.
const heartbeat = setInterval(() => {
  for (const ws of wss.clients) {
    if (!ws.isAlive) { ws.terminate(); continue; }
    ws.isAlive = false;
    try { ws.ping(); } catch (_) {}
  }
}, config.pingIntervalMs);
heartbeat.unref();

// endregion

function start(port = config.port) {
  loadRooms();
  return new Promise((resolve) => server.listen(port, () => {
    console.log(`VincereHandball relay listening on :${server.address().port}`);
    resolve(server);
  }));
}

if (require.main === module) {
  start();
  const stop = () => { server.close(); for (const ws of wss.clients) ws.terminate(); process.exit(0); };
  process.on('SIGTERM', stop);
  process.on('SIGINT', stop);
}

module.exports = { start, server, config, rooms };
