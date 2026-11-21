'use strict';
process.env.TURN_URLS = 'turn:turn.example.com:3478?transport=udp,turns:turn.example.com:443?transport=tcp';
process.env.TURN_SECRET = 'unit-test-secret';
process.env.ROOMS_FILE = require('path').join(require('os').tmpdir(), `rooms-${process.pid}.json`);
process.env.DATA_SOCKET_TIMEOUT_MS = '800';

const test = require('node:test');
const assert = require('node:assert/strict');
const crypto = require('crypto');
const { WebSocket } = require('ws');
const relay = require('../server.js');

const hex = (n) => crypto.randomBytes(n).toString('hex');
const sha = (s) => crypto.createHash('sha256').update(s).digest('hex');
let base, wsBase;

test.before(async () => {
  const srv = await relay.start(0);
  const port = srv.address().port;
  base = `http://127.0.0.1:${port}`;
  wsBase = `ws://127.0.0.1:${port}`;
});
test.after(() => { relay.server.close(); setTimeout(() => process.exit(0), 50); });

const open = (url) => new Promise((resolve, reject) => {
  const ws = new WebSocket(url);
  ws.messages = []; ws.waiters = [];
  ws.on('message', (data, isBinary) => {
    const m = { data: isBinary ? Buffer.from(data) : data.toString(), isBinary };
    const w = ws.waiters.shift();
    if (w) w(m); else ws.messages.push(m);
  });
  ws.once('open', () => resolve(ws));
  ws.once('error', reject);
  ws.closed = new Promise((r) => ws.once('close', (code, reason) => r({ code, reason: reason.toString() })));
});
const next = (ws) => ws.messages.length ? Promise.resolve(ws.messages.shift()) : new Promise((r) => ws.waiters.push(r));
const closedWith = (url) => new Promise((resolve) => {
  const ws = new WebSocket(url);
  ws.on('error', () => {});
  ws.once('close', (code, reason) => resolve({ code, reason: reason.toString() }));
});

async function camera(room, secret, code) {
  const ws = await open(`${wsBase}/v1/camera?room=${room}&secret=${secret}`);
  assert.equal(JSON.parse((await next(ws)).data).t, 'ready');
  if (code) ws.send(JSON.stringify({ t: 'hello', codeHash: sha(`vincere:${code}`) }));
  return ws;
}

test('health, resolve by code hash and ICE servers for an online camera', async () => {
  const room = hex(16), secret = hex(16);
  const cam = await camera(room, secret, '123456');
  await new Promise((r) => setTimeout(r, 50));
  const health = await (await fetch(`${base}/health`)).json();
  assert.equal(health.camerasOnline, 1);

  const resolved = await (await fetch(`${base}/v1/resolve`, { method: 'POST', body: JSON.stringify({ codeHash: sha('vincere:123456') }) })).json();
  assert.deepEqual(resolved.rooms, [room]);
  const none = await (await fetch(`${base}/v1/resolve`, { method: 'POST', body: JSON.stringify({ codeHash: sha('vincere:000000') }) })).json();
  assert.deepEqual(none.rooms, []);

  const ice = await (await fetch(`${base}/v1/ice?room=${room}`)).json();
  assert.ok(ice.iceServers[0].urls[0].startsWith('stun:'));
  const turn = ice.iceServers[1];
  assert.equal(turn.urls.length, 2);
  const expected = crypto.createHmac('sha1', 'unit-test-secret').update(turn.username).digest('base64');
  assert.equal(turn.credential, expected);
  assert.ok(Number(turn.username.split(':')[0]) > Date.now() / 1000);

  assert.equal((await fetch(`${base}/v1/ice?room=${hex(16)}`)).status, 404);
  cam.close();
});

test('a viewer is piped to the camera in both directions, text and binary, with early frames buffered', async () => {
  const room = hex(16), secret = hex(16);
  const cam = await camera(room, secret);
  const viewer = await open(`${wsBase}/v1/viewer?room=${room}`);
  viewer.send(Buffer.from([1, 2, 3]));            // sent before the camera data socket exists
  const notice = JSON.parse((await next(cam)).data);
  assert.equal(notice.t, 'viewer');
  const data = await open(`${wsBase}/v1/camera-data?room=${room}&secret=${secret}&sid=${notice.sid}`);

  const early = await next(data);
  assert.ok(early.isBinary); assert.deepEqual([...early.data], [1, 2, 3]);

  viewer.send('hello-text');
  assert.equal((await next(data)).data, 'hello-text');
  const big = crypto.randomBytes(300000);
  data.send(big);
  const got = await next(viewer);
  assert.ok(got.isBinary); assert.equal(Buffer.compare(got.data, big), 0);

  viewer.close();
  assert.equal((await data.closed).code, 1000);
  cam.close();
});

test('camera data socket needs the room secret and a pending session', async () => {
  const room = hex(16), secret = hex(16);
  const cam = await camera(room, secret);
  const viewer = await open(`${wsBase}/v1/viewer?room=${room}`);
  const notice = JSON.parse((await next(cam)).data);
  assert.equal((await closedWith(`${wsBase}/v1/camera-data?room=${room}&secret=${hex(16)}&sid=${notice.sid}`)).code, 4401);
  assert.equal((await closedWith(`${wsBase}/v1/camera-data?room=${room}&secret=${secret}&sid=${hex(12)}`)).code, 4404);
  viewer.close(); cam.close();
});

test('a viewer is dropped if the camera never opens its data socket', async () => {
  const room = hex(16), secret = hex(16);
  const cam = await camera(room, secret);
  const viewer = await open(`${wsBase}/v1/viewer?room=${room}`);
  assert.equal((await viewer.closed).code, 4408);
  cam.close();
});

test('room secret stays bound after the camera disconnects', async () => {
  const room = hex(16), secret = hex(16);
  const cam = await camera(room, secret);
  cam.close(); await cam.closed;
  assert.equal((await closedWith(`${wsBase}/v1/camera?room=${room}&secret=${hex(16)}`)).code, 4401);
  const again = await camera(room, secret);   // the real camera is welcome back
  again.close();
});

test('viewer of an offline room is refused', async () => {
  assert.equal((await closedWith(`${wsBase}/v1/viewer?room=${hex(16)}`)).code, 4404);
  assert.equal((await closedWith(`${wsBase}/v1/viewer?room=nothex`)).code, 4404);
});

test('camera going offline closes its viewers', async () => {
  const room = hex(16), secret = hex(16);
  const cam = await camera(room, secret);
  const viewer = await open(`${wsBase}/v1/viewer?room=${room}`);
  cam.close();
  assert.equal((await viewer.closed).code, 4404);
});

test('resolve is rate limited per IP', async () => {
  let last;
  for (let i = 0; i < 12; i++) last = await fetch(`${base}/v1/resolve`, { method: 'POST', body: JSON.stringify({ codeHash: sha(`x${i}`) }) });
  assert.equal(last.status, 429);
});
