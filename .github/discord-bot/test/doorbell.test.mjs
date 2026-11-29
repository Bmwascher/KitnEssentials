import test from 'node:test';
import assert from 'node:assert/strict';
import { start, doorbell, GATEWAY, RING_DELAY_MS, CONNECT_GAP_MS } from '../gateway/doorbell.mjs';

const ENV = { DISCORD_BOT_TOKEN: 'tok-123', WORKER_URL: 'https://bot.example', DOORBELL_SECRET: 'sec-456' };
const INTERVAL = 40000;

// A gateway the test drives: sockets it hands out, timers on a fake clock, a
// fetch that keeps each call's whole init, and the log.
function rig({ answer = () => new Response('ok', { status: 200 }) } = {}) {
  const r = { sockets: [], timers: [], clock: 1000000, lines: [], rings: [] };
  let nextTimer = 1;
  class FakeSocket {
    constructor(url) {
      this.url = url;
      this.sent = [];
      this.closed = null;
      r.sockets.push(this);
    }
    send(text) { this.sent.push(JSON.parse(text)); }
    close(code) { this.closed = code; }
    deliver(m) { this.onmessage({ data: JSON.stringify(m) }); }
  }
  r.deps = {
    WebSocket: FakeSocket,
    log: (line) => r.lines.push(line),
    now: () => r.clock,
    setTimeout: (fn, ms) => { const id = nextTimer++; r.timers.push({ id, at: r.clock + ms, fn }); return id; },
    clearTimeout: (id) => { r.timers = r.timers.filter((t) => t.id !== id); },
    fetch: async (url, init) => { r.rings.push({ url: String(url), init }); return answer(); },
  };
  // Runs every timer due by `ms` from now, in time order, and lets each
  // ring's promise settle.
  r.advance = async (ms) => {
    const end = r.clock + ms;
    for (;;) {
      const due = r.timers.filter((t) => t.at <= end).sort((a, b) => a.at - b.at)[0];
      if (!due) break;
      r.timers = r.timers.filter((t) => t !== due);
      r.clock = due.at;
      due.fn();
      for (let i = 0; i < 5; i++) await new Promise((done) => setImmediate(done));
    }
    r.clock = end;
  };
  r.last = () => r.sockets.at(-1);
  // A connection through Hello, its first heartbeat and READY.
  r.ready = async () => {
    const s = r.last();
    s.deliver({ op: 10, d: { heartbeat_interval: INTERVAL } });
    await r.advance(INTERVAL);
    s.deliver({ op: 11 });
    s.deliver({ op: 0, t: 'READY', s: 1, d: { user: { username: 'Bot' } } });
    return s;
  };
  r.beats = (s) => s.sent.filter((m) => m.op === 1);
  return r;
}

test('the doorbell names each variable it lacks and exits 1, connecting nothing', () => {
  const r = rig();
  let code = null;
  start({ WORKER_URL: 'https://bot.example' }, { ...r.deps, exit: (c) => { code = c; } });
  assert.equal(code, 1);
  assert.deepEqual(r.lines, ['doorbell: not started, set DISCORD_BOT_TOKEN, DOORBELL_SECRET']);
  assert.equal(r.sockets.length, 0);
});

test('the doorbell will not send its secret over plain http', () => {
  const r = rig();
  let code = null;
  start({ ...ENV, WORKER_URL: 'http://bot.example' }, { ...r.deps, exit: (c) => { code = c; } });
  assert.equal(code, 1);
  assert.deepEqual(r.lines, ['doorbell: not started, WORKER_URL must start with https://']);
  assert.equal(r.sockets.length, 0);
});

test('it identifies with the GUILDS intent alone and no presence, and says when it is ready', async () => {
  const r = rig();
  start(ENV, { ...r.deps, exit: () => assert.fail('no exit') });
  assert.equal(r.last().url, GATEWAY);
  await r.ready();
  const identify = r.last().sent.find((m) => m.op === 2);
  assert.deepEqual([identify.d.token, identify.d.intents, 'presence' in identify.d], ['tok-123', 1, false]);
  assert.ok(r.lines.includes('doorbell: ready as Bot'));
});

test('a new thread rings the Worker once, 12 seconds later, with the secret and the post id', async () => {
  const r = rig();
  doorbell(ENV, r.deps);
  const s = await r.ready();
  s.deliver({ op: 0, t: 'THREAD_CREATE', s: 2, d: { id: '1234567890' } });
  await r.advance(RING_DELAY_MS - 1);
  assert.equal(r.rings.length, 0, 'nothing before the wait');
  await r.advance(1);
  assert.equal(r.rings.length, 1);
  const [{ url, init }] = r.rings;
  assert.equal(url, 'https://bot.example/doorbell');
  assert.deepEqual([init.method, init.headers.Authorization, JSON.parse(init.body)], ['POST', 'Bearer sec-456', { post: '1234567890' }]);
  // A redirect (a URL that moved, or a proxy in front) would turn the POST into a GET
  // that answers 200: it is logged as its own status, never followed.
  assert.equal(init.redirect, 'manual');
});

test('a ring logs the status alone, cancels the answer unread, and logs a failure by its name', async () => {
  // A body that records whether it was read or canceled.
  const watched = (status) => {
    const seen = { pulled: false, canceled: false };
    const body = new ReadableStream({ pull() { seen.pulled = true; }, cancel() { seen.canceled = true; } }, { highWaterMark: 0 });
    return Object.assign(new Response(body, { status }), { seen });
  };
  const cases = [
    [() => watched(200), 'ring 7: 200'],
    [() => watched(401), 'ring 7: 401'],
    [() => watched(500), 'ring 7: 500'],
    [() => { throw Object.assign(new TypeError('fetch failed'), { cause: { code: 'ECONNREFUSED' } }); }, 'ring 7 failed: TypeError ECONNREFUSED'],
    [() => { throw new DOMException('timed out', 'TimeoutError'); }, 'ring 7 failed: TimeoutError'],
  ];
  for (const [answer, line] of cases) {
    let res = null;
    const r = rig({ answer: () => (res = answer()) });
    doorbell(ENV, r.deps);
    const s = await r.ready();
    s.deliver({ op: 0, t: 'THREAD_CREATE', s: 2, d: { id: '7' } });
    await r.advance(RING_DELAY_MS);
    assert.deepEqual(r.lines.filter((l) => l.startsWith('ring')), [line]);
    if (res) assert.deepEqual(res.seen, { pulled: false, canceled: true }, 'canceled, never read');
    await r.advance(10 * 60000);
    assert.equal(r.rings.length, 1, `${line}: never retried`);
  }
});

test('a body whose cancel rejects leaves the status line alone and throws nothing', async () => {
  const body = new ReadableStream({ start(c) { c.error(new Error('connection dropped')); } });
  const r = rig({ answer: () => new Response(body, { status: 200 }) });
  doorbell(ENV, r.deps);
  const s = await r.ready();
  s.deliver({ op: 0, t: 'THREAD_CREATE', s: 2, d: { id: '7' } });
  await r.advance(RING_DELAY_MS);
  assert.deepEqual(r.lines.filter((l) => l.startsWith('ring')), ['ring 7: 200']);
});

test('no log line holds the token or the secret, whatever the answer or the error echoes', async () => {
  const echo = 'Authorization: Bearer sec-456 tok-123';
  for (const answer of [
    () => new Response(echo, { status: 200 }),
    () => new Response(JSON.stringify({ greeted: [echo], left: echo }), { status: 200 }),
    () => { throw Object.assign(new Error(echo), { cause: { message: echo } }); },
  ]) {
    const r = rig({ answer });
    doorbell(ENV, r.deps);
    const s = await r.ready();
    s.deliver({ op: 0, t: 'THREAD_CREATE', s: 2, d: { id: '7' } });
    await r.advance(RING_DELAY_MS);
    assert.ok(r.lines.every((l) => !l.includes('sec-456') && !l.includes('tok-123')), r.lines.join('\n'));
  }
});

test('heartbeats carry the last sequence number; one left unanswered makes a new connection', async () => {
  const r = rig();
  doorbell(ENV, r.deps);
  const s = await r.ready();
  s.deliver({ op: 0, t: 'GUILD_CREATE', s: 5, d: {} });
  await r.advance(INTERVAL);
  assert.equal(r.beats(s).at(-1).d, 5);
  await r.advance(INTERVAL + CONNECT_GAP_MS);
  assert.equal(s.closed, 4000);
  assert.equal(r.sockets.length, 2);
  assert.ok(r.lines.some((l) => l.startsWith('doorbell: no heartbeat answer, connecting again in')), r.lines.join('\n'));
});

test('a socket closed between a heartbeat and its answer is replaced by one with a clean start', async () => {
  const r = rig();
  doorbell(ENV, r.deps);
  const s = await r.ready();
  s.deliver({ op: 0, t: 'GUILD_CREATE', s: 9, d: {} });
  await r.advance(INTERVAL);
  s.onclose({ code: 1006 });
  assert.ok(r.lines.some((l) => l.startsWith('doorbell: connection closed (1006), connecting again in')));
  await r.advance(CONNECT_GAP_MS);
  const next = r.last();
  assert.notEqual(next, s);
  next.deliver({ op: 10, d: { heartbeat_interval: INTERVAL } });
  await r.advance(INTERVAL);
  assert.equal(r.beats(next)[0].d, null, 'no sequence number from the old session');
  next.deliver({ op: 11 });
  await r.advance(INTERVAL);
  next.deliver({ op: 11 });
  await r.advance(INTERVAL);
  assert.equal(r.sockets.length, 2, 'survives its first and second heartbeats');
});

test('a heartbeat request is answered at once, also between a heartbeat and its answer', async () => {
  const r = rig();
  doorbell(ENV, r.deps);
  const s = await r.ready();
  await r.advance(INTERVAL);
  const before = r.beats(s).length;
  s.deliver({ op: 1 });
  assert.equal(r.beats(s).length, before + 1);
  s.deliver({ op: 11 });
  // After the answer too: a request never makes the next heartbeat look unanswered.
  s.deliver({ op: 1 });
  await r.advance(INTERVAL);
  assert.equal(r.sockets.length, 1, 'still up through the next heartbeat');
});

test('a reconnect, an invalid session and a close each make one new socket, no sooner than 2 minutes after the last connect', async () => {
  for (const end of [(s) => s.deliver({ op: 7 }), (s) => s.deliver({ op: 9, d: false }), (s) => s.onclose({ code: 4004 })]) {
    const r = rig();
    doorbell(ENV, r.deps);
    const s = r.last();
    end(s);
    assert.equal(s.closed, 4000);
    assert.equal(s.onclose, null, 'the old socket restarts nothing more');
    await r.advance(CONNECT_GAP_MS - 1);
    assert.equal(r.sockets.length, 1, 'not before the gap');
    await r.advance(1);
    assert.equal(r.sockets.length, 2);
    // A session that lasted the gap is replaced at once.
    await r.advance(CONNECT_GAP_MS);
    r.last().deliver({ op: 7 });
    await r.advance(0);
    assert.equal(r.sockets.length, 3);
  }
});
