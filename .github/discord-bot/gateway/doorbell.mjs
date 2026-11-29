// The doorbell: an optional always-on program that holds one Discord gateway
// connection and, 12 seconds after each new thread, rings the Worker
// (POST /doorbell) so the post's greeting and queue card go out then
// instead of at the next minute's scan. The Worker decides what each thread
// gets; the scan stays the backup for any ring that is missed or fails.
// Node 22 or later (its built-in WebSocket), no packages. README, The doorbell.
import { realpathSync } from 'node:fs';
import { pathToFileURL } from 'node:url';

export const GATEWAY = 'wss://gateway.discord.gg/?v=10&encoding=json';
const GUILDS = 1;
// The wait before a ring, so the greeting reads as natural and the post's
// first message is there for its card.
export const RING_DELAY_MS = 12000;
const RING_TIMEOUT_MS = 30000;
// No resume: each new connection is a fresh Identify, at most one every 2
// minutes (720 a day), well under Discord's 1,000 a day per bot.
export const CONNECT_GAP_MS = 2 * 60 * 1000;
const NEEDED = ['DISCORD_BOT_TOKEN', 'WORKER_URL', 'DOORBELL_SECRET'];

export function start(env, deps) {
  const missing = NEEDED.filter((k) => !env[k]);
  if (missing.length) {
    (deps.log || console.log)(`doorbell: not started, set ${missing.join(', ')}`);
    deps.exit(1);
    return;
  }
  // The secret travels in a header: never over plain http.
  if (!env.WORKER_URL.startsWith('https://')) {
    (deps.log || console.log)('doorbell: not started, WORKER_URL must start with https://');
    deps.exit(1);
    return;
  }
  doorbell(env, deps);
}

export function doorbell(env, deps = {}) {
  const log = deps.log || console.log;
  const post = deps.fetch || fetch;
  const later = deps.setTimeout || setTimeout;
  const cancel = deps.clearTimeout || clearTimeout;
  const now = deps.now || Date.now;
  let lastConnect = -Infinity;
  // Per connection, reset by connect(): a new session never inherits the
  // old one's sequence number or unanswered heartbeat.
  let ws = null;
  let seq = null;
  let answered = true;
  let beat = null;

  const send = (op, d) => ws.send(JSON.stringify({ op, d }));

  const heartbeat = (interval) => {
    if (!answered) return restart('no heartbeat answer');
    answered = false;
    send(1, seq);
    beat = later(() => heartbeat(interval), interval);
  };

  // The Worker's answer is never read, so nothing an endpoint echoes back
  // (the secret among it) can reach the log. Its body is canceled to free
  // the connection; a cancel rejects when the body has already errored (the
  // connection dropped after the status), which changes nothing here.
  async function ring(id) {
    try {
      const res = await post(new URL('/doorbell', env.WORKER_URL), {
        method: 'POST',
        headers: { Authorization: `Bearer ${env.DOORBELL_SECRET}`, 'Content-Type': 'application/json' },
        body: JSON.stringify({ post: id }),
        redirect: 'manual',
        signal: AbortSignal.timeout(RING_TIMEOUT_MS),
      });
      log(`ring ${id}: ${res.status}`);
      res.body?.cancel().catch(() => {});
    } catch (e) {
      log(`ring ${id} failed: ${e.name}${e.cause && e.cause.code ? ` ${e.cause.code}` : ''}`);
    }
  }

  function onMessage(m) {
    if (m.op === 0) {
      seq = m.s;
      if (m.t === 'READY') log(`doorbell: ready as ${m.d.user.username}`);
      else if (m.t === 'THREAD_CREATE') later(() => ring(m.d.id), RING_DELAY_MS);
    } else if (m.op === 10) {
      const interval = m.d.heartbeat_interval;
      beat = later(() => heartbeat(interval), interval * Math.random());
      send(2, { token: env.DISCORD_BOT_TOKEN, intents: GUILDS, properties: { os: process.platform, browser: 'doorbell', device: 'doorbell' } });
    } else if (m.op === 11) answered = true;
    // Discord's own heartbeat request: answered at once, never counted as
    // the scheduled heartbeat's answer.
    else if (m.op === 1) send(1, seq);
    else if (m.op === 7) restart('Discord asked for a reconnect');
    else if (m.op === 9) restart('invalid session');
  }

  function connect() {
    lastConnect = now();
    seq = null;
    answered = true;
    beat = null;
    const Socket = deps.WebSocket || globalThis.WebSocket;
    ws = new Socket(GATEWAY);
    ws.onmessage = (e) => onMessage(JSON.parse(e.data));
    // An error is always followed by its close, so close is the one way out.
    ws.onclose = (e) => restart(`connection closed (${e.code})`);
  }

  // Each socket restarts once: its handlers are detached before it closes.
  function restart(why) {
    cancel(beat);
    const old = ws;
    old.onmessage = null;
    old.onclose = null;
    old.close(4000);
    const wait = Math.max(0, lastConnect + CONNECT_GAP_MS - now());
    log(`doorbell: ${why}, connecting again in ${Math.round(wait / 1000)} s`);
    later(connect, wait);
  }

  connect();
}

// Node loads the main file by its real path, so a run through a symlink or
// junction is compared by that path too.
if (import.meta.url === pathToFileURL(realpathSync(process.argv[1])).href) start(process.env, { exit: process.exit });
