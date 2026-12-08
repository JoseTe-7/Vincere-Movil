/* VincereHandball landing · JS vanilla, sin dependencias */
(function () {
  'use strict';

  var $ = function (s, r) { return (r || document).querySelector(s); };
  var $$ = function (s, r) { return Array.prototype.slice.call((r || document).querySelectorAll(s)); };
  var reduced = window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  var SVGNS = 'http://www.w3.org/2000/svg';

  /* ---------- Tema ---------- */
  var THEME_COLORS = { light: '#F8F9FB', dark: '#0B0C0E', vincere: '#061426' };
  var root = document.documentElement;
  var themeMeta = $('meta[name="theme-color"]');

  function applyTheme(t, persist) {
    root.setAttribute('data-theme', t);
    if (themeMeta) themeMeta.setAttribute('content', THEME_COLORS[t]);
    $$('[data-theme-btn]').forEach(function (b) {
      b.setAttribute('aria-pressed', String(b.getAttribute('data-theme-btn') === t));
    });
    if (persist) { try { localStorage.setItem('vh-theme', t); } catch (e) { /* almacenamiento no disponible */ } }
  }
  applyTheme(root.getAttribute('data-theme') || 'light', false);
  $$('[data-theme-btn]').forEach(function (b) {
    b.addEventListener('click', function () { applyTheme(b.getAttribute('data-theme-btn'), true); });
  });

  /* ---------- Menú móvil ---------- */
  (function () {
    var btn = $('#menu-btn'), nav = $('#nav'); if (!btn || !nav) return;
    function set(o) { nav.classList.toggle('open', o); btn.setAttribute('aria-expanded', String(o)); }
    btn.addEventListener('click', function () { set(!nav.classList.contains('open')); });
    nav.addEventListener('click', function (e) { if (e.target.closest('a')) set(false); });
    document.addEventListener('keydown', function (e) { if (e.key === 'Escape' && nav.classList.contains('open')) { set(false); btn.focus(); } });
  })();

  /* ---------- Reveal al scroll ---------- */
  var revealEls = $$('.reveal');
  if ('IntersectionObserver' in window && !reduced) {
    var io = new IntersectionObserver(function (entries) {
      entries.forEach(function (e) {
        if (e.isIntersecting) { e.target.classList.add('is-in'); io.unobserve(e.target); }
      });
    }, { threshold: 0.12, rootMargin: '0px 0px -5% 0px' });
    revealEls.forEach(function (el) { io.observe(el); });
  } else {
    revealEls.forEach(function (el) { el.classList.add('is-in'); });
  }

  /* ---------- Mock 1: botonera multi-etiquetador ---------- */
  (function () {
    var box = $('#tagger'); if (!box) return;
    var list = $('[data-evlist]', box), tl = $('[data-timeline]', box), clockEl = $('[data-clock]', box);
    var colors = ['#25C3E8', '#BD48CF', '#FFB547'];
    var names = ['Entrenador', 'Ayudante', 'Analista'];
    var tags = $$('[data-tag]', box).map(function (b) { return b.getAttribute('data-tag'); });
    var seconds = 0, count = 0, MAX = 300, simTimer = null;

    function fmt(s) { var m = Math.floor(s / 60), r = s % 60; return (m < 10 ? '0' : '') + m + ':' + (r < 10 ? '0' : '') + r; }
    setInterval(function () { if (document.hidden) return; seconds = (seconds + 1) % (MAX + 1); clockEl.textContent = fmt(seconds); }, 1000);

    function add(tag, who) {
      var empty = $('.empty', list); if (empty) empty.remove();
      var li = document.createElement('li');
      var dot = document.createElement('i'); dot.className = 'dot'; dot.style.setProperty('--c', colors[who]);
      var t = document.createElement('time'); t.textContent = fmt(seconds);
      var n = document.createElement('span'); n.textContent = tag;
      var w = document.createElement('span'); w.className = 'who'; w.textContent = names[who];
      li.appendChild(dot); li.appendChild(t); li.appendChild(n); li.appendChild(w);
      list.insertBefore(li, list.firstChild);
      while (list.children.length > 30) list.removeChild(list.lastChild);
      var mark = document.createElement('i');
      mark.style.setProperty('--c', colors[who]);
      mark.style.left = (seconds / MAX * 100) + '%';
      mark.style.top = (28 + (who * 22)) + '%';
      tl.appendChild(mark);
      while (tl.children.length > 40) tl.removeChild(tl.firstChild);
      count++;
    }
    function current() { var r = $('input[name="tagger"]:checked', box); return r ? +r.value : 0; }

    $('[data-tag-grid]', box).addEventListener('click', function (e) {
      var b = e.target.closest('[data-tag]'); if (!b) return;
      add(b.getAttribute('data-tag'), current());
      b.classList.add('hit'); setTimeout(function () { b.classList.remove('hit'); }, 140);
    });
    $('[data-clear]', box).addEventListener('click', function () {
      list.innerHTML = '<li class="empty">Pulsa una acción para etiquetarla.</li>';
      tl.innerHTML = ''; count = 0;
    });
    var sim = $('[data-sim]', box);
    sim.addEventListener('click', function () {
      var on = sim.getAttribute('aria-pressed') !== 'true';
      sim.setAttribute('aria-pressed', String(on));
      clearInterval(simTimer);
      if (on) simTimer = setInterval(function () {
        add(tags[Math.floor(Math.random() * tags.length)], Math.floor(Math.random() * 3));
      }, 1400);
    });
  })();

  /* ---------- Mock 2: pista + telestrator ---------- */
  (function () {
    var box = $('#telestrator'); if (!box) return;
    var svg = $('#pitch'), focus = $('#focus'), gDef = $('#defs'), gAtt = $('#atts');
    var status = $('[data-pitch-status]', box);

    var DEF = [
      [[80, 105], [125, 122], [172, 136], [228, 136], [275, 122], [320, 105]],            /* 6:0 */
      [[85, 108], [135, 126], [200, 138], [265, 126], [315, 108], [200, 200]],            /* 5:1 */
      [[130, 124], [200, 136], [270, 124], [150, 170], [250, 170], [200, 215]]            /* 3:2:1 */
    ];
    var DEF_NAMES = ['6:0', '5:1', '3:2:1'];
    var ATT = [
      { n: 'EI', l: 'Extremo izquierdo', x: 35, y: 70 }, { n: 'LI', l: 'Lateral izquierdo', x: 105, y: 205 },
      { n: 'CE', l: 'Central', x: 200, y: 228 }, { n: 'LD', l: 'Lateral derecho', x: 295, y: 205 },
      { n: 'ED', l: 'Extremo derecho', x: 365, y: 70 }, { n: 'PI', l: 'Pivote', x: 200, y: 152 }
    ];
    var PASS = [2, 3, 4, 3];            /* secuencia de balón: central, lateral dcho., extremo dcho., lateral dcho. */
    var fx = 100, fy = 175;

    function mk(tag, attrs) { var el = document.createElementNS(SVGNS, tag); for (var k in attrs) el.setAttribute(k, attrs[k]); return el; }
    function place(el, x, y) { el.style.transform = 'translate(' + x + 'px,' + y + 'px)'; }
    function setFocus(x, y) {
      fx = Math.max(20, Math.min(380, x)); fy = Math.max(20, Math.min(255, y));
      place(focus, fx, fy);
    }
    function say(t) { if (status) status.textContent = t; }

    var defEls = DEF[0].map(function (p, i) {
      var g = mk('g', { 'class': 'pl def', 'aria-hidden': 'true' });
      g.appendChild(mk('circle', { r: 10 }));
      var t = mk('text', {}); t.textContent = String(i + 1); g.appendChild(t);
      place(g, p[0], p[1]); gDef.appendChild(g); return g;
    });
    var attEls = ATT.map(function (a, i) {
      var g = mk('g', { 'class': 'pl att', tabindex: '0', role: 'button', 'aria-label': 'Atacante: ' + a.l + '. Mover el foco aquí.' });
      g.appendChild(mk('circle', { r: 24, 'class': 'hit' }));
      g.appendChild(mk('circle', { r: 11 }));
      var t = mk('text', {}); t.textContent = a.n; g.appendChild(t);
      place(g, a.x, a.y); gAtt.appendChild(g);
      function go() { setFocus(a.x, a.y); say('Foco en ' + a.l); }
      g.addEventListener('click', go);
      g.addEventListener('keydown', function (e) { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); go(); } });
      return g;
    });
    setFocus(ATT[2].x, ATT[2].y);

    /* Defensa */
    var defBtns = $$('[data-def]', box);
    function setDef(i) {
      DEF[i].forEach(function (p, k) { place(defEls[k], p[0], p[1]); });
      defBtns.forEach(function (b) { b.setAttribute('aria-pressed', String(+b.getAttribute('data-def') === i)); });
      say('Defensa ' + DEF_NAMES[i]);
    }
    defBtns.forEach(function (b) { b.addEventListener('click', function () { setDef(+b.getAttribute('data-def')); }); });

    /* Toggles */
    var followTimer = null, step = 0;
    $$('[data-t]', box).forEach(function (b) {
      b.addEventListener('click', function () {
        var on = b.getAttribute('aria-pressed') !== 'true', k = b.getAttribute('data-t');
        b.setAttribute('aria-pressed', String(on));
        if (k === 'follow') {
          clearInterval(followTimer);
          if (on) {
            var tick = function () { var a = ATT[PASS[step++ % PASS.length]]; setFocus(a.x, a.y); };
            tick(); followTimer = setInterval(tick, 1600);
          }
          say(on ? 'El foco sigue al balón' : 'Seguimiento detenido');
          return;
        }
        var el = $('#' + k);
        if (el) el.classList.toggle('off', !on);
      });
    });

    /* Arrastre del foco */
    function toSvg(e) {
      var pt = svg.createSVGPoint(); pt.x = e.clientX; pt.y = e.clientY;
      var m = svg.getScreenCTM(); return m ? pt.matrixTransform(m.inverse()) : { x: fx, y: fy };
    }
    var drag = false;
    focus.addEventListener('pointerdown', function (e) {
      drag = true; focus.classList.add('dragging'); focus.setPointerCapture(e.pointerId); e.preventDefault();
    });
    focus.addEventListener('pointermove', function (e) { if (drag) { var p = toSvg(e); setFocus(p.x, p.y); } });
    function end() { drag = false; focus.classList.remove('dragging'); }
    focus.addEventListener('pointerup', end); focus.addEventListener('pointercancel', end);
    focus.addEventListener('keydown', function (e) {
      var d = e.shiftKey ? 20 : 8, k = e.key;
      if (k === 'ArrowLeft') setFocus(fx - d, fy);
      else if (k === 'ArrowRight') setFocus(fx + d, fy);
      else if (k === 'ArrowUp') setFocus(fx, fy - d);
      else if (k === 'ArrowDown') setFocus(fx, fy + d);
      else return;
      e.preventDefault();
    });
    /* Toque en la pista: reubica el foco */
    svg.addEventListener('click', function (e) {
      if (e.target.closest('.pl') || e.target.closest('#focus')) return;
      var p = toSvg(e); setFocus(p.x, p.y);
    });
  })();

  /* ---------- Mock 3: cámara y buffer ---------- */
  (function () {
    var range = $('#buf-range'); if (!range) return;
    var out = $('#buf-out'), pills = $('#buf-clips'), n = 0;
    range.addEventListener('input', function () { out.textContent = range.value + ' s'; });
    $('#buf-btn').addEventListener('click', function () {
      n++;
      var s = document.createElement('span'); s.textContent = 'Clip ' + n + ' · últimos ' + range.value + ' s';
      pills.appendChild(s);
      while (pills.children.length > 4) pills.removeChild(pills.firstChild);
    });
  })();

  /* ---------- Mock 4: recopilaciones + presentación ---------- */
  (function () {
    var box = $('#collection'); if (!box) return;
    var clips = $$('.clip', box), overlay = $('[data-overlay]', box), count = $('[data-count]', box);
    var openBtn = $('[data-present]', box), sel = [], idx = 0;
    function selected() { return clips.filter(function (c) { return c.getAttribute('aria-pressed') === 'true'; }); }
    function upd() { var s = selected(); count.textContent = s.length + ' en la recopilación'; openBtn.disabled = !s.length; }
    clips.forEach(function (c) {
      c.addEventListener('click', function () { c.setAttribute('aria-pressed', String(c.getAttribute('aria-pressed') !== 'true')); upd(); });
    });
    function show() {
      $('[data-pname]', overlay).textContent = sel[idx].getAttribute('data-name');
      $('[data-pos]', overlay).textContent = (idx + 1) + ' / ' + sel.length;
    }
    function close() { overlay.hidden = true; openBtn.focus(); }
    openBtn.addEventListener('click', function () {
      sel = selected(); if (!sel.length) return; idx = 0; show(); overlay.hidden = false; $('[data-close]', overlay).focus();
    });
    $('[data-next]', overlay).addEventListener('click', function () { idx = (idx + 1) % sel.length; show(); });
    $('[data-prev]', overlay).addEventListener('click', function () { idx = (idx - 1 + sel.length) % sel.length; show(); });
    $('[data-close]', overlay).addEventListener('click', close);
    overlay.addEventListener('keydown', function (e) {
      if (e.key === 'Tab') {
        var f = $('button', overlay), first = f[0], last = f[f.length - 1];
        if (e.shiftKey && document.activeElement === first) { e.preventDefault(); last.focus(); }
        else if (!e.shiftKey && document.activeElement === last) { e.preventDefault(); first.focus(); }
      }
      if (e.key === 'Escape') close();
      else if (e.key === 'ArrowRight') $('[data-next]', overlay).click();
      else if (e.key === 'ArrowLeft') $('[data-prev]', overlay).click();
    });
    upd();
  })();

  /* ---------- Selección de plan ---------- */
  $$('[data-pick]').forEach(function (b) {
    b.addEventListener('click', function () {
      var v = b.getAttribute('data-pick');
      $('#perfil').value = v;
      $$('[data-plan]').forEach(function (p) { p.setAttribute('data-selected', String(p.getAttribute('data-plan') === v)); });
      var f = $('#f-nombre');
      var form = $('#waitlist');
      if (form) form.scrollIntoView({ behavior: reduced ? 'auto' : 'smooth', block: 'center' });
      if (f) setTimeout(function () { f.focus({ preventScroll: true }); }, reduced ? 0 : 350);
    });
  });

  /* ---------- Formulario lista de espera ---------- */
  (function () {
    var form = $('#waitlist'); if (!form) return;
    var status = $('#f-status'), btn = $('#f-submit');
    var MSG = {
      nombre: 'Introduce tu nombre.',
      email: 'Introduce un email válido, por ejemplo nombre@club.es.',
      club: 'Indica el club con el que trabajas.',
      ok: 'Debes aceptar la política de privacidad para continuar.'
    };
    var EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;

    function field(id) { return $('#f-' + id); }
    function check(id) {
      var el = field(id), v = el.value.trim(), bad;
      if (id === 'email') bad = !EMAIL_RE.test(v);
      else if (id === 'ok') bad = !el.checked;
      else bad = v.length < 2;
      $('#e-' + id).textContent = bad ? MSG[id] : '';
      el.setAttribute('aria-invalid', String(bad));
      return !bad;
    }
    ['nombre', 'email', 'club', 'ok'].forEach(function (id) {
      var el = field(id);
      el.addEventListener('blur', function () { if (el.value || id === 'ok') check(id); });
      el.addEventListener('input', function () { if (el.getAttribute('aria-invalid') === 'true') check(id); });
    });
    function show(kind, text) {
      status.className = 'status ' + kind; status.textContent = text; status.hidden = false; status.focus();
    }
    function setBusy(b) { btn.disabled = b; btn.textContent = b ? 'Enviando...' : 'Solicitar acceso'; }

    form.addEventListener('submit', function (e) {
      e.preventDefault();
      var results = ['nombre', 'email', 'club', 'ok'].map(check);
      var firstBad = results.indexOf(false);
      if (firstBad !== -1) { field(['nombre', 'email', 'club', 'ok'][firstBad]).focus(); return; }

      var data = new FormData(form);
      if (data.get('website')) { /* honeypot: fingimos éxito sin enviar */
        show('ok', 'Solicitud recibida. Te escribiremos al email que nos has indicado cuando abramos tu acceso.'); form.reset(); return;
      }
      var endpoint = (form.getAttribute('data-endpoint') || '').trim();
      var mailto = (form.getAttribute('data-mailto') || '').trim();
      var params = new URLSearchParams();
      data.forEach(function (v, k) { if (k !== 'website') params.append(k, String(v)); });

      if (!endpoint) {
        if (mailto) {
          var body = ['Nombre: ' + data.get('nombre'), 'Email: ' + data.get('email'), 'Club: ' + data.get('club'),
            'Rol: ' + (data.get('rol') || '-'), 'Perfil: ' + (data.get('perfil') || '-')].join('\n');
          window.location.href = 'mailto:' + mailto + '?subject=' + encodeURIComponent('Solicitud de acceso beta VincereHandball') + '&body=' + encodeURIComponent(body);
          show('info', 'Se ha abierto tu aplicación de correo con la solicitud. Envíala para completar el registro.');
        } else {
          show('info', 'Modo demostración: el formulario aún no tiene destino configurado, así que no se ha enviado ningún dato.');
        }
        return;
      }

      setBusy(true);
      fetch(endpoint, {
        method: 'POST',
        headers: { 'Accept': 'application/json', 'Content-Type': 'application/x-www-form-urlencoded' },
        body: params.toString()
      }).then(function (r) {
        if (!r.ok) throw new Error('HTTP ' + r.status);
        show('ok', 'Solicitud recibida. Te escribiremos al email que nos has indicado cuando abramos tu acceso.');
        form.reset(); $('#perfil').value = '';
        $$('[data-plan]').forEach(function (p) { p.removeAttribute('data-selected'); });
      }).catch(function () {
        show('bad', 'No hemos podido enviar tu solicitud. Revisa tu conexión e inténtalo de nuevo. Si persiste, escríbenos al email de contacto (pendiente de publicar).');
      }).then(function () { setBusy(false); });
    });
  })();
})();
