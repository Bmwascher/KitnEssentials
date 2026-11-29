// Pure helpers shared by the Discord worker and the GitHub status script.
// No network, no globals: everything here is covered by test/core.test.mjs.

export const STATUS = {
  triaged: 'Triaged',
  inProgress: 'In progress',
  fixed: 'Fixed, next update',
  shipped: 'Shipped',
  closed: 'Closed',
};
export const STATUS_NAMES = Object.values(STATUS);

// The staff checklist forum's status tags: finer close reasons than a
// player's post.
export const CHECKLIST = {
  triaged: 'Triaged',
  inProgress: 'In progress',
  fixed: 'Fixed',
  shipped: 'Shipped',
  done: 'Done',
  wontFix: "Won't fix",
  duplicate: 'Duplicate',
};
export const CHECKLIST_NAMES = Object.values(CHECKLIST);
const CHECKLIST_FINISHED = new Set([CHECKLIST.shipped, CHECKLIST.done, CHECKLIST.wontFix, CHECKLIST.duplicate]);
// The tag an `accepted` label sets on an open issue's thread.
export const ACCEPTED = 'Accepted';

// A public status and the issue's close reason, as a checklist status.
export function checklistStatus(status, stateReason) {
  if (status === STATUS.fixed) return CHECKLIST.fixed;
  if (status !== STATUS.closed) return status;
  if (stateReason === 'not_planned') return CHECKLIST.wontFix;
  if (stateReason === 'duplicate') return CHECKLIST.duplicate;
  return CHECKLIST.done;
}

// A finished checklist status's archive key, one per close, so a reopen and
// a new close are told apart. Null while nothing is finished.
export function checklistKey(name, close) {
  return CHECKLIST_FINISHED.has(name) && close ? `${name}:${close.id}` : null;
}

// The account the status workflow comments as (GITHUB_TOKEN). Only its
// records count: anyone can comment on a public issue.
export const BOT_LOGIN = 'github-actions[bot]';

export const LABELS = {
  fromDiscord: 'from-discord',
  pendingRelease: 'pending-release',
  shipped: 'shipped',
  needsInfo: 'needs-info',
  accepted: 'accepted',
  playerReport: 'player-report',
};

// Every label the bot or the status workflow sets: [name, color, description].
export const LABEL_DEFS = [
  [LABELS.fromDiscord, '2da44e', 'Filed from a Discord forum post'],
  ['type: bug', 'd73a4a', 'Something is broken'],
  ['type: feature', '0075ca', 'Feature request or feedback'],
  ['client: retail', 'bfbfbf', 'Retail client'],
  ['client: forever', 'bfbfbf', 'WoW: Forever client'],
  ['client: all', 'bfbfbf', 'Both clients'],
  [LABELS.needsInfo, 'fbca04', 'Waiting on the reporter for details'],
  [LABELS.pendingRelease, 'f9a03f', 'Fixed in dev, ships with the next release tag'],
  [LABELS.shipped, '0e8a16', 'Released'],
  [LABELS.accepted, '1d76db', 'Staff plan to do this (sets the Accepted tag)'],
  [LABELS.playerReport, 'd4c5f9', 'Reported by a player through Discord; not reproduced yet'],
];

export const PERMS = {
  administrator: 1n << 3n, viewChannel: 1n << 10n, sendMessages: 1n << 11n, readMessageHistory: 1n << 16n,
  manageWebhooks: 1n << 29n, manageThreads: 1n << 34n, sendMessagesInThreads: 1n << 38n,
};

// Messages to the moderator channel stay under Discord's 2,000 characters:
// cut only between lines, and a line longer than a message is cut to fit.
export const MESSAGE_MAX = 1900;
export const clipLine = (l) => (l.length > MESSAGE_MAX ? `${l.slice(0, MESSAGE_MAX - 1)}…` : l);

// The lines' indexes, grouped one message per group, in one pass.
export function packGroups(lines) {
  const out = [];
  let group = null;
  let size = 0;
  lines.forEach((raw, i) => {
    const n = clipLine(raw).length;
    if (group && size + 1 + n <= MESSAGE_MAX) {
      group.push(i);
      size += 1 + n;
    } else {
      group = [i];
      size = n;
      out.push(group);
    }
  });
  return out;
}

// Lines to the moderator channel in as few messages as fit (packGroups).
// `post(text)` says whether a message was taken; the indexes of the lines
// taken are returned, so equal lines in different messages are told apart.
export async function postLines(post, lines) {
  const took = [];
  for (const g of packGroups(lines)) {
    if (await post(g.map((i) => clipLine(lines[i])).join('\n'))) took.push(...g);
  }
  return took;
}

// Whether a failed post was taken all the same: Discord answered 2xx and
// only its body could not be read.
export const taken = (err) => !!(err && err.discord && err.discord.notJson && err.discord.status >= 200 && err.discord.status < 300);

// The HTTP status a failed Discord or GitHub call answered, from the request
// its client kept beside the error: the answer text in the message can quote
// any status. Undefined for an error no call answered (out of time, no
// network, KV).
export const statusOf = (err) => (err.discord || err.github || {}).status;

// Each counted call is one request: a redirect is answered, never followed,
// so a call count bounds what a Worker run sends and a redirect cannot
// move a post to another channel.
export const oneHop = (f) => (url, init = {}) => f(url, { ...init, redirect: 'manual' });

// A Discord id: digits, at most 20 (a snowflake fits in 64 bits), exactly as
// written.
export const isDiscordId = (v) => /^\d{1,20}$/.test(String(v ?? ''));
// Discord's channel types: a text or announcement channel takes the bot's
// messages; a thread (a forum post among them) takes its parent's permissions.
export const TEXT_TYPES = [0, 5];
export const THREAD_TYPES = [10, 11, 12];
export const FORUM_TYPE = 15;

const CLIENTS = { retail: 'Retail', forever: 'Forever', all: 'All' };
export const CLIENT_NAMES = Object.values(CLIENTS);
const TYPES = { bug: 'Bug', feature: 'Feature', feedback: 'Feature', request: 'Feature' };
export const TYPE_NAMES = [...new Set(Object.values(TYPES))];
const own = (obj, k) => (Object.prototype.hasOwnProperty.call(obj, k) ? obj[k] : null);

// REPOS is required config: {"KE":"owner/repo", ...}. A missing or broken value
// stops the bot instead of filing into a default repo. A key is letters and
// digits only: it starts the issue's title and the post's name, as a
// bracket group the form's pre-fill removes. `badKeys` names every other
// key, in order, and `repos` keeps the map for the setup check's other
// checks.
export function parseRepos(raw) {
  let repos;
  try { repos = JSON.parse(String(raw || '')); } catch { repos = null; }
  if (!repos || typeof repos !== 'object' || Array.isArray(repos) || !Object.keys(repos).length) {
    throw new Error('REPOS is not set: expected JSON like {"KE":"owner/repo"}');
  }
  const bad = Object.keys(repos).filter((k) => !/^[A-Za-z0-9]+$/.test(k));
  if (bad.length) throw Object.assign(new Error(`REPOS keys not made of letters and digits: ${bad.join(', ')}`), { badKeys: bad, repos });
  return repos;
}

// Free text from the form -> canonical value, or null when unrecognized.
export function normClient(s) {
  return own(CLIENTS, String(s || '').trim().toLowerCase());
}
export function normType(s) {
  return own(TYPES, String(s || '').trim().toLowerCase().split(/[\s/]+/)[0]);
}
export function normRepoKey(s, repos) {
  const k = String(s || '').trim().toUpperCase();
  return Object.prototype.hasOwnProperty.call(repos, k) ? k : null;
}

// The REPOS keys Send to GitHub's dropdown offers: letters and digits, read
// back by the submit as themselves (upper case), and short enough that the
// filed title and renamed post they start keep their subject.
export const REPO_KEY_MAX = 10;
export const usableRepoKeys = (repos) => Object.keys(repos).filter((k) => /^[A-Za-z0-9]+$/.test(k) && normRepoKey(k, repos) === k && k.length <= REPO_KEY_MAX);
// Discord's select takes 25 options, and Discord refuses a whole modal with
// more: the forms do not open past it, and the setup checks warn first.
export const SELECT_MAX = 25;

// The bot's own moved copy: Discord marks a message a webhook posted with
// the webhook's id and the id of the application that owns the webhook. A
// deleted message is null.
export const isBotCopy = (m, appId) => !!m && !!m.webhook_id && m.application_id === appId;

// Each word's first character in upper case and the rest as typed, so "UI"
// stays "UI". A letter whose capital has another length (ß, a ligature)
// stays as typed, so the module keeps its length and the post's prefix fits.
const capWords = (s) => s.replace(/(^|\s)(\S)/gu, (m, space, first) => {
  const up = first.toUpperCase();
  return space + (up.length === first.length ? up : first);
});

// "[KE] [Retail] [Bug] [Bags] Bank tab icons overlap": the issue's title, and
// the post's name once cut to fit (fitName). The form pre-fills the title
// from the post's name, which a player typed, so control and direction marks
// go, as in names. The module loses its brackets, so each bracket group of
// the name stays whole.
export function buildTitle({ repoKey, client, type, module, title }) {
  const mod = capWords(oneLine(module).replace(/[[\]]/g, '').trim()) || 'General';
  return `[${repoKey}] [${client}] [${type}] [${mod}] ${titleText(title)}`;
}

// A title of the bot's shape, `[KEY] [Client] [Type] [Module] Title`, as its
// key, client and type and the rest from the module on; null for any other
// title (one a maintainer retitled).
export function splitTitle(title) {
  const m = /^\[([A-Za-z0-9]+)\] \[([^\]]*)\] \[([^\]]*)\] (\[[^\]]*\] .*)$/s.exec(title);
  return m ? { repoKey: m[1], client: m[2], type: m[3], rest: m[4] } : null;
}

// A moved issue's title: the new key, client and type, a null type keeping
// the title's own, and the module and text exactly as written; null for a
// title not of the bot's shape.
export function movedTitle(title, { repoKey, client, type }) {
  const t = splitTitle(title);
  return t ? `[${repoKey}] [${client}] [${type || t.type}] ${t.rest}` : null;
}

// The title as the issue gets it. The form's check uses it too, so a title
// of direction marks alone is empty.
export const titleText = (title) => oneLine(title).trim();

// Forum post name minus any [..] prefixes a player typed, for pre-filling the form.
export function cleanPostTitle(name) {
  return oneLine(name).replace(/^(\s*\[[^\]]*\])+\s*/, '').trim().slice(0, 100);
}

// Guess client and type from the forum post's existing tags (names, any case).
export function guessFromTags(tagNames) {
  const names = (tagNames || []).map((n) => String(n).toLowerCase());
  const has = (re) => names.some((n) => re.test(n));
  let client = null;
  if (has(/retail/) && has(/forever/)) client = 'All';
  else if (has(/forever/)) client = 'Forever';
  else if (has(/retail/)) client = 'Retail';
  let type = null;
  if (has(/bug/)) type = 'Bug';
  else if (has(/feedback|request|feature|suggest/)) type = 'Feature';
  return { client, type };
}

// Player text goes into the issue as data: no HTML (so no fake marker comment)
// and no @mentions that would notify GitHub users; an & that starts an entity
// is escaped, so a typed &#64; shows as typed and never becomes an @, and a
// URL's & is left alone so its link still works. A fenced code block keeps
// what the player typed, since Markdown shows it literally; only `<!--` is
// broken there, so no marker comment can form. The bot writes both fence lines
// itself, with more backticks than any run inside the block, so GitHub can
// end the block only where the bot does, whatever the player typed. All else
// is text: each backtick, and each run of three or more tildes, is
// backslashed, so GitHub shows it as typed and opens no code or fence there.
// A $ is left alone: GitHub draws $a$ as math even when escaped, and keeps
// what is inside escaped, so it costs only looks.
// Discord's no-preview link forms, [text](<url>), [text](<url> "title") and
// <url>, become explicit Markdown links. An explicit destination keeps every
// character (a bare URL would lose trailing punctuation): Markdown takes a
// backslashed punctuation mark literally, so every one is backslashed, which
// leaves the URL itself unchanged. Only @ is percent-encoded, since a mention
// escape would change it. A bare URL's link text gets the same backslashes,
// so a backtick or bracket in it cannot break the link. One pass handles
// each piece once, so a title or a link's text is never rewritten again.
const BRACKETED_URL = /<(https?:\/\/[^\s<>]+)>/;
// A link title in any of its three forms, with backslash escapes.
const TITLE = /"((?:[^"\\\n]|\\.)*)"|'((?:[^'\\\n]|\\.)*)'|\(((?:[^()\\\n]|\\.)*)\)/;
// A no-preview link's destination, with an optional title.
const NO_PREVIEW = new RegExp(`\\]\\(${BRACKETED_URL.source}(?:[ \\t]+(?:${TITLE.source}))?[ \\t]*\\)`);
// One pass over text: a no-preview link, a bracketed URL, a run of backticks
// or of three or more tildes with the backslashes before it, a < or @, or an
// & that starts an entity.
const PROSE = new RegExp([NO_PREVIEW.source, BRACKETED_URL.source, '(\\\\*)(`+|~{3,})', '[<@]|&(?=#?\\w+;)'].join('|'), 'g');
const PUNCT = /[!-/:-?[-`{-~]/g;
// A zero-width space, written by code point so the source shows it.
const ZWSP = String.fromCharCode(0x200b);
const linkDest = (url) => url.replace(/@/g, '%40').replace(PUNCT, '\\$&');
const plain = (s) => s.replace(/&(?=#?\w+;)/g, '&amp;').replace(/</g, '&lt;').replace(/@/g, `@${ZWSP}`);
const escapeEach = (s) => s.replace(/[\s\S]/g, '\\$&');
// A title keeps its text: the player's escapes are read, then its quote
// marks, backslashes and backticks are escaped, and its < and @ as anywhere
// else (a title shows the &lt; entity as <).
const linkTitle = (t) => plain(t.replace(/\\([!-/:-@[-`{-~])/g, '$1').replace(/[\\"`]/g, '\\$&'));

function neutralizeProse(text) {
  return text.replace(PROSE, (m, url, t1, t2, t3, bare, slashes, marks) => {
    if (url) {
      const title = t1 ?? t2 ?? t3;
      return title === undefined ? `](${linkDest(url)})` : `](${linkDest(url)} "${linkTitle(title)}")`;
    }
    if (bare) return `[${plain(bare.replace(PUNCT, '\\$&'))}](${linkDest(bare)})`;
    // A mark the player escaped stays as it is; the rest are escaped.
    if (marks) return slashes + (slashes.length % 2 ? marks[0] + escapeEach(marks.slice(1)) : escapeEach(marks));
    return m === '&' ? '&amp;' : plain(m);
  });
}

// CR and CRLF are line endings to GitHub too; one form keeps lines aligned.
const lf = (text) => String(text || '').replace(/\r\n?/g, '\n');

// A fence the bot accepts: a line that starts, with no indent, with three or
// more backticks or tildes, then at most one plain language word
// (FENCE_OPEN), or three or more backticks and other text with no three
// backticks in a row, which Discord shows as the block's first line
// (FENCE_LINE). Any other fence-like line is text, its marks escaped, so
// GitHub opens nothing there.
const FENCE_LINE = /^(`{3,})((?:(?!```).)*)$/;
const FENCE_OPEN = /^(`{3,}|~{3,})[ \t]*([A-Za-z0-9+#.-]*)[ \t]*$/;
// GitHub reads at most this many backticks of a fence line, so a block that
// holds a run this long cannot be outrun and stays text.
const MAX_FENCE = 255;
const longestRun = (lines) => Math.max(0, ...lines.flatMap((l) => (l.match(/`+/g) || []).map((r) => r.length)));

export function neutralize(text) {
  const lines = lf(text).split('\n');
  const out = [];
  let prose = [];
  const flush = () => {
    if (prose.length) out.push(neutralizeProse(prose.join('\n')));
    prose = [];
  };
  for (let i = 0; i < lines.length; i++) {
    const word = FENCE_OPEN.exec(lines[i]);
    const open = word || FENCE_LINE.exec(lines[i]);
    if (!open) {
      prose.push(lines[i]);
      continue;
    }
    // A backtick block ends where Discord ends it, at the next three
    // backticks (the rest of that line is handled below). A tilde
    // block ends at a line of up to three spaces, then at least as many
    // tildes, then only spaces or tabs (CommonMark). Either runs to the end of
    // the text when nothing ends it. Where it ends here only decides how much
    // shows as code: the fence lines written below leave GitHub no other
    // place to end it.
    const ticks = open[1][0] === '`';
    const close = ticks ? /```/ : new RegExp('^ {0,3}~{' + open[1].length + ',}[ \\t]*$');
    let end = i + 1;
    while (end < lines.length && !close.test(lines[end])) end++;
    const at = ticks && end < lines.length ? lines[end].indexOf('```') : -1;
    const last = at > 0 && lines[end].slice(0, at).trim() ? [lines[end].slice(0, at)] : [];
    const body = [...(word ? [] : [open[2].trimEnd()]), ...lines.slice(i + 1, end), ...last];
    const longest = longestRun(body);
    if (longest >= MAX_FENCE) {
      prose.push(...lines.slice(i, end + 1));
    } else {
      flush();
      const fence = '`'.repeat(Math.max(3, longest + 1));
      out.push([fence + (word ? word[2] : ''), ...body.map((l) => l.replace(/<!--/g, `<${ZWSP}!--`)), fence].join('\n'));
    }
    // Without its leading spaces, the rest cannot become indented code. Only
    // three more backticks there open a block, as in Discord; anything else
    // is text.
    const rest = at >= 0 ? lines[end].slice(at + 3).trimStart() : '';
    i = end;
    if (rest.startsWith('```')) {
      lines[end] = rest;
      i = end - 1;
    } else if (rest) prose.push(rest);
  }
  flush();
  return out.join('\n');
}

// Direction marks, which could reorder a line of the bot's own or of a
// quoted report.
const BIDI = /[\u061c\u200e\u200f\u202a-\u202e\u2066-\u2069]/g;
// Control, bidirectional and line-separator characters, which could reorder
// or break a line of the bot's own; a line break becomes a space.
const CONTROLS = new RegExp(`[\\u0000-\\u001f\\u007f-\\u009f]|${BIDI.source}`, 'g');
const oneLine = (s) => String(s ?? '').replace(/\r\n?|[\n\u2028\u2029]/g, ' ').replace(CONTROLS, '');

// A name inside a table cell of the bot's own: Markdown marks, pipes and
// brackets are backslashed; <, @ and & go as in player text.
const nameText = (s) => plain(oneLine(s).replace(/[\\`*_~|[\]]/g, '\\$&'));

// A code span no backtick inside `s` can end early, so the text shows as
// written: never a link, a mention or Markdown. Markdown needs a space
// between a fence and a backtick, and drops one space from each end of a
// span that starts and ends with one: the padding keeps both as written.
export function inlineCode(s) {
  const fence = '`'.repeat(longestRun([s]) + 1);
  const pad = /^`|`$|^ .* $/.test(s) ? ' ' : '';
  return `${fence}${pad}${s}${pad}${fence}`;
}

// A username as typed, with \| for a pipe, which a table cell needs even
// inside code.
function codeSpan(s) {
  return inlineCode(oneLine(s).replace(/\|/g, '\\|'));
}

// A person as the issue shows them: the name linked to the Discord profile,
// then the username. With no id (a webhook) there is no profile: the name
// alone. Never a <@id> mention.
function personCell(p) {
  const { name, username, id } = p || {};
  const text = nameText(name || username || 'unknown');
  if (!/^\d+$/.test(String(id || ''))) return text;
  const shown = `[${text}](https://discord.com/users/${id})`;
  return username ? `${shown} (${codeSpan(username)})` : shown;
}

// The name a server shows: the nickname, else the display name, else the username.
export function personName(user, member) {
  return (member && member.nick) || (user && (user.global_name || user.username)) || 'unknown';
}

function quote(text) {
  const t = neutralize(String(text || '').replace(BIDI, '')).trim() || '(no text, see the Discord post)';
  return t.split('\n').map((l) => `> ${l}`).join('\n');
}

export function marker({ threadId, reporterId }) {
  return `<!-- discord-thread: ${threadId} reporter: ${reporterId || 'unknown'} -->`;
}

// The bot writes the marker last; player text cannot hold one (neutralize), and
// the last match wins in case an older body predates that.
export function parseMarker(body) {
  const all = [...String(body || '').matchAll(/<!--\s*discord-thread:\s*(\d+)(?:\s+reporter:\s*(\d+|unknown))?\s*-->/g)];
  const m = all[all.length - 1];
  if (!m) return null;
  return { threadId: m[1], reporterId: m[2] && m[2] !== 'unknown' ? m[2] : null };
}

// The line a moved post's copy adds before the footer: the filed message was
// posted by the bot's webhook, so a reply to it pings no one. Player text
// cannot hold it (neutralize).
export const COPY_MARK = '<!-- discord-copy -->';
const MARKER_LINE = /^<!--\s*discord-thread:\s*\d+(?:\s+reporter:\s*(?:\d+|unknown))?\s*-->\s*$/;
const MESSAGE_LINE = /^<!-- discord-message: (\d+) -->$/;

// The bot's footer as lines: the last marker line, with the filed-message
// line and the copy line when they stand directly before it. A maintainer's
// text may follow it; an older body may quote such lines above it.
function footerOf(lines) {
  let end = -1;
  lines.forEach((l, i) => { if (MARKER_LINE.test(l)) end = i; });
  if (end < 0) return null;
  let start = end;
  const message = start > 0 ? MESSAGE_LINE.exec(lines[start - 1]) : null;
  if (message) start--;
  const copy = !!message && start > 0 && lines[start - 1] === COPY_MARK;
  if (copy) start--;
  return { start, end, id: message ? message[1] : null, copy };
}

// The footer's filed message id, and whether the copy line sits directly
// before it; null with no footer, or a footer with no message line (an issue
// filed before the bot wrote it).
export function parseFiledMessage(body) {
  const f = footerOf(lf(body).split('\n'));
  return f && f.id ? { id: f.id, copy: f.copy } : null;
}

// The issue's body once its post moved to `newId`: the bot's footer is
// replaced where it stands by a line naming the new post and its mover, then
// a copy footer naming the new post with the old marker's reporter. Every
// other line stays as written. A body with no marker gets both at its end.
export function movedBody(body, { guildId, newId, mover }) {
  const lines = lf(body).split('\n');
  const f = footerOf(lines);
  const at = f ? f.start : lines.length;
  const reporterId = f ? parseMarker(lines[f.end]).reporterId : null;
  const added = [
    `Moved to [the new post](https://discord.com/channels/${guildId}/${newId}) by ${personCell(mover)}.`,
    COPY_MARK, `<!-- discord-message: ${newId} -->`, marker({ threadId: newId, reporterId }),
  ];
  const gap = at > 0 && lines[at - 1].trim() !== '' ? [''] : [];
  return [...lines.slice(0, at), ...gap, ...added, ...(f ? lines.slice(f.end + 1) : [])].join('\n');
}

const isShotField = (field) => /screenshot|image|visual/i.test(field);
const firstHeading = (type) => (type === 'Feature' ? 'What a player notices' : 'What happens');
const HEADINGS = { Bug: ['Expected', 'How it was found', 'Where'], Feature: ['Why', 'Where'] };

// The heading a template field's answer goes under, the hand-filed issue
// form's own for the type; null for a screenshots field, which the
// attachment count covers. A heading the type's form lacks becomes the first.
function sectionOf(field, type) {
  if (isShotField(field)) return null;
  const name = /\bwhy\b|matters/i.test(field) ? 'Why'
    : /expect/i.test(field) ? 'Expected'
      : /step|reproduc|happen again/i.test(field) ? 'How it was found'
        : /version|updated|client|area|module|addon/i.test(field) ? 'Where' : null;
  return (HEADINGS[type] || HEADINGS.Bug).includes(name) ? name : firstHeading(type);
}
const SECTION_ORDER = ['What happens', 'What a player notices', 'Expected', 'How it was found', 'Why', 'Where'];

// `reporter` and `sender` are { name, username, id }, any part missing;
// `check` is templateCheck's result; `copied` marks an issue filed from a
// moved post's copy. The template's answers go under the issue forms'
// headings and the whole post folds below them; with no answer outside Where
// the post is the first section. Where's answers keep their labels, one line
// each.
export function buildBody({ content, reporter, sender, threadUrl, attachments, threadId, messageId, templateLine, type, client, check = [], copied = false }) {
  const sections = new Map();
  for (const c of check) {
    const name = c.answer && sectionOf(c.field, type);
    if (!name) continue;
    if (!sections.has(name)) sections.set(name, []);
    sections.get(name).push(name === 'Where' ? `${c.field}: ${c.answer.replace(/\n/g, ' ')}` : c.answer);
  }
  const answered = [...sections.keys()].some((k) => k !== 'Where');
  if (!answered) sections.set(firstHeading(type), [content]);
  const lines = [];
  for (const name of SECTION_ORDER.filter((k) => sections.has(k))) {
    lines.push(`## ${name}`, '', quote(sections.get(name).join(name === 'Where' ? '\n' : '\n\n')), '');
  }
  const tail = [client, `[Discord post](${threadUrl})`,
    attachments && attachments.length ? `${attachments.length} attachment(s) there (Discord image links expire)` : null].filter(Boolean);
  if (!sections.has('Where')) lines.push('## Where', '');
  lines.push(tail.join(' · '), '');
  if (templateLine) lines.push(`Template check (advisory): ${neutralize(templateLine)}`, '');
  if (answered) lines.push('<details><summary>Original post</summary>', '', quote(content), '', '</details>', '');
  lines.push(
    `| Reporter | ${personCell(reporter)} |`, '| --- | --- |',
    `| Filed by | ${personCell(sender)} |`, '',
  );
  if (copied) lines.push(COPY_MARK);
  if (messageId) lines.push(`<!-- discord-message: ${messageId} -->`);
  lines.push(marker({ threadId, reporterId: reporter && reporter.id }));
  return lines.join('\n');
}

export function labelsFor({ type, client }) {
  const out = [LABELS.fromDiscord];
  if (type) out.push(`type: ${type.toLowerCase()}`);
  if (client) out.push(`client: ${client.toLowerCase()}`);
  out.push(LABELS.playerReport);
  return out;
}

// A post's tags other than the bot's status tags (`names`, the forum's
// status names): staff and player tags.
export function otherTags(current, available, names = STATUS_NAMES) {
  const statusNames = new Set(names.map((s) => s.toLowerCase()));
  const byId = new Map((available || []).map((t) => [t.id, t]));
  return (current || []).filter((id) => {
    const t = byId.get(id);
    return !(t && statusNames.has(t.name.toLowerCase()));
  });
}

// New applied_tags for a forum post: keep every non-status tag, swap the status.
// Discord allows at most 5 applied tags; the status tag always wins a slot.
export function nextAppliedTags(current, available, statusName, names = STATUS_NAMES) {
  const keep = otherTags(current, available, names);
  const target = (available || []).find((t) => t.name.toLowerCase() === statusName.toLowerCase());
  if (!target) return null; // forum has no such tag: caller leaves tags alone
  return [...keep.slice(0, 4), target.id];
}

// Every player status tag a post shows (canonical names), in tag order.
export function shownStatuses(applied, available) {
  const byLower = new Map(STATUS_NAMES.map((s) => [s.toLowerCase(), s]));
  const byId = new Map((available || []).map((t) => [t.id, t]));
  return (applied || []).map((id) => byId.get(id)).filter((t) => t && byLower.has(t.name.toLowerCase()))
    .map((t) => byLower.get(t.name.toLowerCase()));
}

// The status shown by a post's status tags: the `prefer` one wherever it
// sits (a second status tag beside it is no reason to move, or reopen, the
// post), else the first, else null.
export const preferStatus = (statuses, prefer = null) => (prefer && statuses.includes(prefer) ? prefer : (statuses[0] || null));

// The status a post shows now (a status tag's canonical name), or null.
export function currentStatus(applied, available, prefer = null) {
  return preferStatus(shownStatuses(applied, available), prefer);
}

// The only post the sweep's Accepted-only write touches: a status move that
// lands inside that write is then put back to Triaged alone, under the tag
// names last read.
export const triagedAlone = (statuses) => statuses.length === 1 && statuses[0] === STATUS.triaged;

const tagNamed = (available, name) => (available || []).find((t) => t.name.toLowerCase() === name.toLowerCase());
export const hasTag = (available, name) => !!tagNamed(available, name);
// A forum read's tags, or null for a channel that is no forum, which has no
// tags to name. A forum answer without its tag list (an optional field)
// reads as none, as the planner reads it.
export const forumTags = (c) => (c.type === FORUM_TYPE ? c.available_tags || [] : null);
// A tag a forum lacks, as a setup line: `where` names the forum.
export const tagLine = (where, name) => `${where} has no "${name}" tag: add it, spelled as the README lists it`;
export const acceptedLine = (where) => `${where} has no "${ACCEPTED}" tag, which issues with the accepted label need: add it, spelled as the README lists it`;
// Every tag id the forum names Accepted, in any letter case: all are the bot's.
const acceptedIds = (available) => new Set((available || []).filter((t) => t.name.toLowerCase() === ACCEPTED.toLowerCase()).map((t) => t.id));

// Whether a post shows Accepted: any tag the forum names Accepted, as the
// player sees it.
export const showsAccepted = (applied, available) => {
  const ids = acceptedIds(available);
  return (applied || []).some((id) => ids.has(id));
};

export const sameTags = (a, b) => a.length === b.length && a.every((id) => b.includes(id));

// The Accepted tag added to `tags` when wanted and a slot is free, or taken
// off. Nobody's tag is removed to make room for it.
export function withAccepted(tags, available, want) {
  const t = tagNamed(available, ACCEPTED);
  const ids = acceptedIds(available);
  const rest = (tags || []).filter((id) => !ids.has(id));
  if (!t) return { tags: rest, noRoom: false, noAccepted: true };
  if (!want) return { tags: rest, noRoom: false, noAccepted: false };
  if (rest.length >= 5) return { tags: rest, noRoom: true, noAccepted: false };
  return { tags: [...rest, t.id], noRoom: false, noAccepted: false };
}

// A post's whole tag list: its status, from the forum's status `names`, and
// with `accepted` true or false the Accepted tag. An Accepted tag already
// there is set aside first, so it never costs another tag its slot; the
// status is placed, then Accepted takes a free slot or waits (`noRoom`).
// `missing`: the forum has no such status tag, so the list stays as it is.
// `full`: with `dropOther` false, five other tags leave the status no slot,
// and none is dropped.
export function planTags(current, available, statusName, { names = STATUS_NAMES, accepted = false, dropOther = true } = {}) {
  const acc = tagNamed(available, ACCEPTED);
  if (!tagNamed(available, statusName)) return { tags: [...(current || [])], missing: true, full: false, noRoom: false, noAccepted: !acc };
  const accIds = acceptedIds(available);
  const base = (current || []).filter((id) => !accIds.has(id));
  const full = !dropOther && otherTags(base, available, names).length >= 5;
  const placed = full ? base : nextAppliedTags(base, available, statusName, names);
  const a = withAccepted(placed, available, accepted);
  return { tags: a.tags, missing: false, full, noRoom: a.noRoom, noAccepted: a.noAccepted };
}

// A moved post's tag ids in its new forum. Each applied tag whose name, in
// any letter case, the new forum has is kept as that forum's tag. A tag
// REPO_TAGS maps is a repo tag only: kept by name, never read as a client or
// a type, never added. A client tag that disagrees with the post's client
// goes, and a forum with no client of its own gets a tag for each client no
// kept tag names: on an All move its combined tag ("Retail Forever") when it
// has one, else its first tag for each such client. An added tag names no
// type, or the post's own: the forum's, else the one the kept tags name;
// with neither known, only a tag naming none is added. A type tag that
// disagrees with the forum's own type goes, and is never added. Discord takes
// five: the status tag, a repo tag per key, a tag per client and Accepted come
// first, then the rest in the post's order. `applied` is absent on a thread
// read that carries no tag list. A filed post passes its issue's `repoKey`:
// a repo tag of another key goes, and the forum's first tag of that key is
// added when no kept tag names it.
export function movedTags({ applied = [], from, to, client, fixedClient, fixedType, repoTags, repoKey = null }) {
  const target = new Map();
  for (const t of to) if (!target.has(t.name.toLowerCase())) target.set(t.name.toLowerCase(), t.id);
  const oldTags = new Map(from.map((t) => [t.id, t.name.toLowerCase()]));
  const repoOf = (n) => own(repoTags, n) || '';
  const kind = (n) => (repoOf(n) ? {} : guessFromTags([n]));
  // The clients a tag names, a combined one both.
  const covers = (n) => {
    const c = kind(n).client;
    return c === 'All' ? ['Retail', 'Forever'] : c ? [c] : [];
  };
  const typeFits = (n) => !(fixedType && kind(n).type && kind(n).type !== fixedType);
  // The post and its forum's tags are read in separate calls, so a tag
  // removed from the forum between them names nothing.
  const kept = applied.map((id) => oldTags.get(id)).filter((n) => n !== undefined && target.has(n)
    && !(covers(n).length && client !== 'All' && kind(n).client !== client) && typeFits(n)
    && !(repoKey && repoOf(n) && repoOf(n) !== repoKey));
  const added = [];
  if (repoKey && !kept.some((n) => repoOf(n) === repoKey)) {
    const tag = [...target.keys()].find((n) => repoOf(n) === repoKey);
    if (tag) added.push(tag);
  }
  if (!fixedClient) {
    const need = (client === 'All' ? ['Retail', 'Forever'] : [client]).filter((c) => !kept.some((n) => covers(n).includes(c)));
    // Send to GitHub guesses the type from the tags, so an added tag naming
    // another type would change what the post is filed as.
    const postType = fixedType || guessFromTags(kept.filter((n) => !repoOf(n))).type;
    const pick = (want) => [...target.keys()].find((n) => !repoOf(n) && want(n) && (!kind(n).type || kind(n).type === postType));
    const combined = pick((n) => kind(n).client === 'All');
    // On an All move the forum's combined tag is added in place of single
    // ones, so one tag says both clients and the five leave room for the
    // rest. On a Retail or Forever move it would say both, so only single
    // tags are added.
    const picks = client === 'All' && combined && need.length ? [combined] : need.map((c) => pick((n) => kind(n).client === c));
    added.push(...picks.filter(Boolean));
  }
  const statuses = new Set(STATUS_NAMES.map((s) => s.toLowerCase()));
  const all = [...new Set([...kept, ...added])];
  // A tag ranks as a client tag when it names a client no wider tag already
  // names: a combined tag is counted first, so a single tag it covers ranks
  // with the rest.
  const fresh = new Set();
  const covered = new Set();
  for (const n of [...all].sort((a, b) => covers(b).length - covers(a).length)) {
    if (covers(n).some((c) => !covered.has(c))) fresh.add(n);
    covers(n).forEach((c) => covered.add(c));
  }
  // The first status tag, the first tag of each repo key, and the client tags
  // above rank as such; a further status, repo or client alias ranks with the
  // rest, so it cannot crowd out a client or Accepted.
  const keys = new Set();
  let status = false;
  const ranked = all.map((n, i) => {
    const firstStatus = statuses.has(n) && !status;
    if (statuses.has(n)) status = true;
    const firstRepo = !!repoOf(n) && !keys.has(repoOf(n));
    if (repoOf(n)) keys.add(repoOf(n));
    const r = firstStatus ? 0 : statuses.has(n) ? 4 : firstRepo ? 1 : fresh.has(n) ? 2 : n === ACCEPTED.toLowerCase() ? 3 : 4;
    return { n, i, r };
  });
  return ranked.sort((a, b) => a.r - b.r || a.i - b.i).slice(0, 5).map(({ n }) => target.get(n));
}

// A thread name cut to Discord's 100 characters, never between the two
// halves of a surrogate pair: a checklist thread's, and a filed post's
// (its issue's title, where the form's limits keep the prefix under 100
// while Discord counts them in UTF-16 units, so the cut normally falls
// inside the title).
export function fitName(s) {
  return cutUnits(s, 100);
}

// `s` cut to `max` UTF-16 units, never between the two halves of a
// surrogate pair.
export function cutUnits(s, max) {
  if (s.length <= max) return s;
  const c = s.charCodeAt(max - 1);
  return s.slice(0, c >= 0xd800 && c <= 0xdbff ? max - 1 : max);
}

// A webhook's name as Discord takes it: one line, at most 80 units, without
// "discord" or "clyde" in any letter case. The words are removed until none
// is left, since one removal can join two halves into the word. A name empty
// after that falls back to the username, then to Player.
export function webhookName(name, username) {
  const clean = (s) => {
    let t = oneLine(s);
    for (let was = null; was !== t;) {
      was = t;
      t = t.replace(/discord|clyde/gi, '');
    }
    return cutUnits(t.trim(), 80).trim();
  };
  return clean(name) || clean(username) || 'Player';
}

// The avatar Discord shows for a member: the server avatar, else the user's,
// else the default one. A user id is past 2^53, so the default's index is
// computed on BigInt; a user still on the old name system has a discriminator
// other than "0".
export function avatarUrl({ guildId, user, member }) {
  const cdn = 'https://cdn.discordapp.com';
  if (member && member.avatar) return `${cdn}/guilds/${guildId}/users/${user.id}/avatars/${member.avatar}.png`;
  if (user.avatar) return `${cdn}/avatars/${user.id}/${user.avatar}.png`;
  const index = user.discriminator !== '0' ? Number(user.discriminator) % 5 : Number((BigInt(user.id) >> 22n) % 6n);
  return `${cdn}/embed/avatars/${index}.png`;
}

// A checklist thread's name, `#<n> <title>`, cut to fit.
export function threadName(n, title) {
  return fitName(`#${n} ${titleText(title)}`);
}

// "owner/SomeAddon" + "v5.0.120" -> "SomeAddon v5.0.120"; a tag that does not
// start with a version number is shown as it is.
export function repoDisplay(repoFullName, tag) {
  const name = String(repoFullName).split('/').pop();
  const v = /^\d/.test(tag) ? `v${tag}` : tag;
  return `${name} ${v}`;
}

// Which tags count as releases. Each repo sets its own pattern
// (RELEASE_TAG_PATTERN); the default takes plain version numbers, with or
// without a v. A pre-release word never counts, whatever the pattern says.
export const DEFAULT_RELEASE_PATTERN = '^v?\\d+(\\.\\d+)*$';
const PRERELEASE = /(^|[^a-z])(alpha|beta|rc|pre)([^a-z]|$)/i;
export function isRelease(name, pattern) {
  return pattern.test(name) && !PRERELEASE.test(name);
}

export const MESSAGES = {
  tracked: (key, n) => `Thanks! This is now tracked as ${key} #${n}. We'll post here when a fix is being tested and when it ships.`,
  inProgress: () => "**In progress.** A fix for this is being worked on and tested. We'll post here when it's done.",
  fixed: () => "**Fixed!** The fix will be in the next update. We'll post here when that update is out.",
  shipped: (repoFullName, tag) => `**Out now in ${repoDisplay(repoFullName, tag)}.** Update your addons, and let us know here if you still see the problem.`,
  done: () => "**Closed.** A moderator has closed this. If it's still happening for you, reply here and we'll take another look.",
  // `link` is the other report's Discord post, when there is one.
  closed: (reason, link) => {
    if (reason !== 'duplicate') return "**Not planned.** We've decided not to change this for now, so we're closing this post. Thanks for the suggestion!";
    const other = link ? `another report (${link})` : 'another report';
    return `**Duplicate.** This is the same problem as ${other}, so we'll follow it there and close this one. Thanks for reporting it!`;
  },
  needsInfo: (uid) => `${uid ? `<@${uid}> ` : ''}Could you add a bit more detail? A screenshot, your addon version and the steps to make it happen help a lot.`,
  // The reply in a post added to an issue as a repeat report.
  added: ({ key, number, original }) => `This is the same problem as ${key} #${number}: ${original}. We've added your report and will ping you there with updates.`,
  alsoReported: (ids) => `Also reported by ${ids.map((id) => `<@${id}>`).join(' ')}.`,
  // The bot's message in a moved post's new post. Only the reporter is
  // pinged (allowed_mentions); the mover's mention pings no one.
  movedHere: ({ from, by, reporter, left, cut, tracked = null }) => [
    `Moved here from ${from} by ${shownStaff(by)}.`,
    `First posted by ${reporter.id ? `<@${reporter.id}>` : discordText(reporter.name)}.`,
    tracked ? `Tracked as ${tracked.key} #${tracked.number}.` : '',
    left ? `${left} file(s) could not be copied (too large, or not downloaded); they are on the original post.` : '',
    cut ? 'The first message was too long to copy whole; the full text is on the original post.' : '',
  ].filter(Boolean).join(' '),
  movedTo: ({ to, by }) => `This post moved to ${to} (moved by ${shownStaff(by)}).`,
};

// A fetch whose every call gives up after `ms`, and that refuses to start once
// `deadline` (epoch ms) has passed, so a stalled call fails instead of hanging.
export function timedFetch(fetchImpl, ms, deadline = Infinity) {
  return async (url, init = {}) => {
    const left = Math.min(ms, deadline - Date.now());
    if (left <= 0) throw new Error(`out of time before ${init.method || 'GET'} ${url}`);
    return fetchImpl(url, { ...init, signal: AbortSignal.timeout(left) });
  };
}

// A Discord message link (right-click the message > Copy Message Link) -> the
// channel and the message it names, or null.
function messageLink(raw) {
  const m = /^https:\/\/(?:(?:ptb|canary)\.)?discord(?:app)?\.com\/channels\/\d+\/(\d+)\/(\d+)\/?$/.exec(String(raw || '').trim());
  return m ? { channelId: m[1], messageId: m[2] } : null;
}

// FORUMS is JSON keyed by forum channel id; each value may name the client and
// type every post there has, and the link of the forum's pinned template
// message: {"123":{"client":"Retail","type":"Bug","template":"https://discord.com/channels/1/2/3"}}. A value
// of {} means "guess from the post's tags". The older FORUM_CHANNEL_IDS (a
// comma list) still works and guesses for every forum. Broken JSON gives no
// forums, so the bot works nowhere rather than everywhere.
function forumsOf(env) {
  const out = {};
  if (env.FORUMS && String(env.FORUMS).trim()) {
    let raw;
    try { raw = JSON.parse(String(env.FORUMS)); } catch { return out; }
    if (!raw || typeof raw !== 'object' || Array.isArray(raw)) return out;
    for (const [id, v] of Object.entries(raw)) {
      if (!/^\d+$/.test(id)) continue;
      const o = v && typeof v === 'object' ? v : {};
      const template = messageLink(o.template);
      // A template value that is not a message link is flagged, not dropped
      // quietly, so the moderator's reply can say the defaults were checked.
      const badTemplate = !template && String(o.template ?? '').trim() !== '';
      out[id] = { client: normClient(o.client), type: normType(o.type), template, badTemplate };
    }
    return out;
  }
  for (const id of String(env.FORUM_CHANNEL_IDS || '').split(',').map((s) => s.trim()).filter(Boolean)) {
    out[id] = { client: null, type: null, template: null, badTemplate: false };
  }
  return out;
}

// The staff checklist forum is never a player forum, even when FORUMS lists
// it by mistake: its threads get no greeting, card or filing.
export function parseForums(env) {
  const out = forumsOf(env);
  if (env.CHECKLIST_FORUM_ID) delete out[String(env.CHECKLIST_FORUM_ID).trim()];
  return out;
}

// Role ids allowed to press the send button (comma list), besides
// moderators. Empty: moderators only.
export function parseRoleIds(raw) {
  return String(raw || '').split(',').map((s) => s.trim()).filter((s) => /^\d+$/.test(s));
}

// The shape REPO_TAGS must have: tag names, each naming a REPOS key.
export const isRepoTags = (t) => !!t && typeof t === 'object' && !Array.isArray(t) && Object.values(t).every((v) => typeof v === 'string');
// The bot's own tag names, in lower case: a status or Accepted tag is never a
// repo tag, since a move would drop it as one.
export const OWN_TAG_NAMES = new Set([...STATUS_NAMES, ACCEPTED].map((s) => s.toLowerCase()));

// REPO_TAGS: {"<tag name>":"<REPOS key>"}, the tag that marks a post's repo,
// keyed here by the tag's name in lower case, its key read as normRepoKey
// reads a key. A value that is blank or is not of that
// shape gives none: Send to GitHub loses only its pre-fill, and the setup
// check names it. The bot's own tag names are left out, and so is a name
// that two entries, in two letter cases, give two keys: which one the map
// meant cannot be told.
export function parseRepoTags(raw) {
  let t = null;
  try { t = JSON.parse(String(raw ?? '')); } catch { /* none */ }
  if (!isRepoTags(t)) return {};
  const keys = new Map();
  for (const [name, key] of Object.entries(t)) {
    const n = name.toLowerCase();
    const k = key.trim().toUpperCase();
    if (!OWN_TAG_NAMES.has(n)) keys.set(n, keys.has(n) && keys.get(n) !== k ? null : k);
  }
  return Object.fromEntries([...keys].filter(([, k]) => k !== null));
}

// The REPOS key a post's tag names give, or null when they give none or two:
// players choose their own tags.
export function repoFromTags(names, repoTags) {
  const keys = new Set(names.map((n) => own(repoTags, String(n).toLowerCase())).filter(Boolean));
  return keys.size === 1 ? [...keys][0] : null;
}

// A repeat report's comment on the issue it joins, and its hidden line: the
// post and the player, whom status messages mention ("unknown" for a webhook).
export function reportComment({ number, guildId, postId, player, by }) {
  const pid = player.id || 'unknown';
  return `Report ${number} of this problem: [the Discord post](https://discord.com/channels/${guildId}/${postId}), from ${personCell(player)}, added by ${personCell(by)}.\n\n<!-- discord-report: ${postId} player: ${pid} -->`;
}
export function parseReport(body) {
  const m = /<!-- discord-report: (\d+) player: (\d+|unknown) -->/.exec(String(body || ''));
  return m ? { postId: m[1], playerId: m[2] === 'unknown' ? null : m[2] } : null;
}
// The report comments the bot wrote: by the account that filed the issue,
// since anyone can comment on a public issue.
export function ownReports(issue, comments) {
  return comments.filter((c) => c.user && c.user.login === issue.user.login).map((c) => parseReport(c.body)).filter(Boolean);
}

export const hasLabel = (issue, name) => (issue.labels || []).some((l) => (l.name || l) === name);
// The bot's own issues: the label and the marker it writes last.
export const eligible = (issue) => hasLabel(issue, LABELS.fromDiscord) && parseMarker(issue.body) !== null;

// A post's tag names less its repo tags: a repo tag names the repo only, so
// it gives the forms no client or type.
export const plainTags = (names, repoTags) => names.filter((n) => !own(repoTags, String(n).toLowerCase()));

// The custom ids of the send button ("send:<post>"), its form
// ("gh:<post>:<message>[:<button message or 0>[:<queue card>]]"), the move
// button ("move:<post>") and the move form ("mv:<post>:<queue card or
// 0>:<repo key>:<client>", the key and the client it pre-selected, either
// empty; "mv:<post>[:<queue card>]" from an older form). Their id parts go
// into API paths, so they are taken only when every one is digits.
export const SEND_BUTTON = 'send';
export const MOVE_BUTTON = 'move';
// The add button ("add:<post>") and its form ("ai:<post>:<message>:<queue card or 0>").
export const ADD_BUTTON = 'add';
export function parseCustomId(id) {
  const s = String(id || '');
  let m = new RegExp(`^${SEND_BUTTON}:(\\d+)$`).exec(s);
  if (m) return { kind: 'send', threadId: m[1] };
  m = new RegExp(`^${ADD_BUTTON}:(\\d+)$`).exec(s);
  if (m) return { kind: 'add', threadId: m[1] };
  m = /^ai:(\d+):(\d+):(\d+)$/.exec(s);
  if (m) return { kind: 'addForm', threadId: m[1], messageId: m[2], cardId: m[3] !== '0' ? m[3] : '' };
  m = /^gh:(\d+):(\d+)(?::(\d+)(?::(\d+))?)?$/.exec(s);
  if (m) return { kind: 'form', threadId: m[1], messageId: m[2], greetingId: m[3] && m[3] !== '0' ? m[3] : '', cardId: m[4] || '' };
  m = new RegExp(`^${MOVE_BUTTON}:(\\d+)$`).exec(s);
  if (m) return { kind: 'move', threadId: m[1] };
  m = /^mv:(\d+)(?::(\d+))?$/.exec(s);
  if (m) return { kind: 'moveForm', threadId: m[1], cardId: m[2] || '' };
  m = new RegExp(`^mv:(\\d+):(\\d+):([A-Za-z0-9]{0,${REPO_KEY_MAX}}):(${CLIENT_NAMES.join('|')}|)$`).exec(s);
  if (m) return { kind: 'moveForm', threadId: m[1], cardId: m[2] !== '0' ? m[2] : '', shownKey: m[3], shownClient: m[4] };
  return null;
}

// A URL's :// and the dot after www or discord broken, so text makes no
// link, invite or preview.
const noLinks = (s) => s.replace(/:\/\//g, `:${ZWSP}//`).replace(/\b(www|discord(?:app)?)\./gi, `$1${ZWSP}.`);

// A post or person name inside a message of the bot's own, as text: one
// line with no control or direction marks, Discord's Markdown marks
// backslashed so it cannot format or mention, and no link.
export function discordText(s) {
  return noLinks(oneLine(s).replace(/[\\*_~|>`<[\]]/g, '\\$&'));
}

// A username as code, beside a mention: Discord shows a mention of someone
// who left the server as an unknown user.
const usernameTag = (username) => `(\`${oneLine(username).replace(/`/g, '')}\`)`;

// A staff member in the bot's own messages: their mention, which shows their
// server name and pings no one (each message's allowed_mentions), and their
// username; or what an older filing record saved: a bare mention, or a name
// as text.
export const staffRef = (user) => `<@${user.id}> ${usernameTag(user.username)}`;
export const shownStaff = (by) => (/^<@\d+>( \(`[^`\n]*`\))?$/.test(String(by)) ? by : discordText(by));

// The message flag that shows no link previews: a card stays text whatever a
// name holds.
const SUPPRESS_EMBEDS = 1 << 2;

const openPost = (guildId, postId) => ({ type: 2, style: 5, label: 'Open post', url: `https://discord.com/channels/${guildId}/${postId}` });
const moveButton = (postId) => ({ type: 2, style: 2, label: 'Move', custom_id: `${MOVE_BUTTON}:${postId}` });
// The card's first line: the forum and the post as Discord's own mentions, so
// Discord shows the post's current name as a link to it, and no text a player
// chose is in the line.
export const cardHead = (forumId, postId) => `**New post in <#${forumId}>:** <#${postId}>`;

// How to file a post whose message to file is gone. The right-click command
// is for moderators only, so the advice says who can use it.
export const BY_RIGHT_CLICK = 'a moderator can open the post and right-click a message › Apps › Send to GitHub.';

// The queue channel's card for a post nobody has filed: the post, who posted
// it and what kind it is, with the send button and a link. The poster is a
// mention, which opens their profile and pings no one (allowed_mentions),
// beside their username; a poster with no user id (a webhook) is named as
// text. Unknown parts are left out. The form files the post's first message,
// so a post whose first message is gone gets no send or Move button, only the
// way to file it by hand. `moved` names who moved the post here.
export function queueCard({ guildId, forumId, postId, author, client, type, starterGone = false, moved = null }) {
  const who = author && (/^\d+$/.test(String(author.id ?? '')) ? `<@${author.id}>` : discordText(author.name));
  const by = author ? `by ${who}${author.username ? ` ${usernameTag(author.username)}` : ''}` : '';
  const second = [by, type, client].filter(Boolean).join(' · ');
  const lines = [cardHead(forumId, postId), second,
    starterGone ? `Its first message was deleted: ${BY_RIGHT_CLICK}` : '', moved ? `Moved by ${shownStaff(moved)}` : ''].filter(Boolean);
  return {
    content: lines.join('\n'),
    allowed_mentions: { parse: [] },
    flags: SUPPRESS_EMBEDS,
    components: [{ type: 1, components: [
      ...(starterGone ? [] : [{ type: 2, style: 1, label: 'Send to GitHub', custom_id: `${SEND_BUTTON}:${postId}` },
        { type: 2, style: 2, label: 'Add to issue', custom_id: `${ADD_BUTTON}:${postId}` }, moveButton(postId)]),
      openPost(guildId, postId),
    ] }],
  };
}

// The card once its post is filed. `head` is the pressed card's own first
// line as its content holds it (already escaped, so never escaped again; an
// older card names the post as text there), or cardHead for the post. A card
// an older version sent may still show a live link or a direction mark
// there, so the head goes on one line with its links broken. `by`, the
// filer, is left out when unknown. Move stays: a filed post moves with its
// issue. A post added to another issue as a repeat report does not move.
export function filedCard({ guildId, postId, head, key, number, by, added = false }) {
  return {
    content: `~~${noLinks(oneLine(head))}~~\n**${added ? 'Added to' : 'Filed as'} ${key} #${number}**${by ? ` by ${shownStaff(by)}` : ''}`,
    allowed_mentions: { parse: [] },
    flags: SUPPRESS_EMBEDS,
    components: [{ type: 1, components: [...(added ? [] : [moveButton(postId)]), openPost(guildId, postId)] }],
  };
}

// A Discord id's creation time in epoch ms.
export function snowflakeMs(id) {
  return Number(BigInt(id) >> 22n) + 1420070400000;
}

// The template fields each kind of post should fill, as the published help
// templates label them. TEMPLATES (JSON, same shape) replaces these.
export const DEFAULT_TEMPLATES = {
  Bug: ['Addon version', 'UI version', 'Updated with the game closed', 'What happened', 'What you expected', 'How to make it happen again', 'Screenshots'],
  Feature: ['Area', 'My idea or feedback', 'Why it matters', 'Screenshots'],
};

// The shape TEMPLATES must have: each type names a list of field labels.
export const isTemplates = (t) => !!t && typeof t === 'object' && !Array.isArray(t)
  && Object.values(t).every((v) => Array.isArray(v) && v.every((f) => typeof f === 'string'));

export function parseTemplates(raw) {
  if (!raw || !String(raw).trim()) return DEFAULT_TEMPLATES;
  try {
    const t = JSON.parse(String(raw));
    if (isTemplates(t)) return t;
  } catch { /* fall through */ }
  return DEFAULT_TEMPLATES;
}

const escapeRe = (s) => s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
// Not an answer: a hint in ( ), inside any * marks (a bold label's hint
// copied as it is), a bare list number, or code-block marks (a template
// pasted with its ``` lines).
const isParenHint = (s) => /^\**\s*\(.*\)\s*\**$/.test(s);
const isHint = (s) => isParenHint(s) || /^\d+\.\s*$/.test(s) || /^`+\w*$/.test(s);

// Advisory check of a post against its template: for each field, "present"
// (labeled and answered), "missing" (labeled, left empty) or "unsure" (no
// label found; the player may have answered in their own words). A field
// about screenshots counts as present when the post has an attachment.
export function templateCheck(content, fields, attachments = 0) {
  const text = String(content || '');
  const lines = text.split('\n');
  // A label may carry words before the field name ("Addon Version:").
  const labels = fields.map((f) => new RegExp(`^\\W*(?:[a-z][\\w ]*\\s)?${escapeRe(f)}[^:\\n]*:\\**`, 'i'));
  // A line that two fields match ("UI version:" for "Version" and "UI
  // version") belongs to the field with the longer name.
  const owner = (l) => {
    let best = -1;
    labels.forEach((re, j) => { if (re.test(l) && (best < 0 || fields[j].length > fields[best].length)) best = j; });
    return best;
  };
  // Lines inside a code block a player opened after the first label are code:
  // a label-like or ( ) line there is no label and no hint. A fence before any
  // label is the template's own, pasted with it, and is not.
  const fence = (l) => /^(```|~~~)/.test(l.trim());
  const code = [];
  let open = false;
  let seen = false;
  for (const l of lines) {
    if (!open && owner(l.trim()) >= 0) seen = true;
    code.push(open);
    if (fence(l) && (open || seen)) open = !open;
  }
  return fields.map((field, k) => {
    if (isShotField(field) && attachments > 0) return { field, state: 'present' };
    const at = lines.findIndex((l, i) => !code[i] && owner(l.trim()) === k);
    if (at < 0) return { field, state: 'unsure' };
    // The answer as typed, code marks and blank lines kept.
    const rest = [lines[at].trim().replace(labels[k], '').trim()];
    const kept = isParenHint(rest[0]) ? [] : [rest[0]];
    for (let i = at + 1; i < lines.length; i++) {
      const t = lines[i].trim();
      if (!code[i] && labels.some((re) => re.test(t))) break;
      rest.push(lines[i]);
      if (code[i] || fence(t) || !isParenHint(t)) kept.push(lines[i]);
    }
    if (!rest.some((l) => l.trim() && !isHint(l.trim()))) return { field, state: 'missing' };
    // A template pasted in a code block leaves its closing fence, unpaired,
    // after the last answer.
    if (kept.filter(fence).length % 2) kept.splice(kept.findLastIndex(fence), 1);
    while (!kept[0].trim()) kept.shift();
    while (!kept[kept.length - 1].trim() || /^\d+\.\s*$/.test(kept[kept.length - 1].trim())) kept.pop();
    return { field, state: 'present', answer: kept.join('\n') };
  });
}

// A label line: one to eight words of letters, digits, _, ', / and -; then
// optionally a ? and a ( ) group; the colon; then at most one ( ) hint, which
// may be in * marks. * bold marks may wrap the name or the whole line. Any
// other text after the colon ("Note: only in raids") makes it no label.
const LABEL_LINE = /^\**\s*([A-Za-z0-9][\w'/-]*(?:\s+[\w'/-]+){0,7})\s*\??\s*(?:\(([^()]*)\))?\s*\**\s*:\s*\**\s*(?:\**\([^()]*\)\**)?\s*$/;

// The field labels of a template message: the label lines of its first code
// block, or of the whole message when it has none. Discord shows text on a
// block's opening line unless it is one plain language word (the word
// FENCE_OPEN takes), so that text is the block's first line. A label with
// the word "optional" in its ( ) before the colon is optional. An empty list
// means the message holds no template.
export function templateLabels(content) {
  const text = String(content || '');
  const block = /```([^\n]*)\n([\s\S]*?)```/.exec(text);
  const lines = (block ? block[2] : text).split('\n');
  if (block && !FENCE_OPEN.test('```' + block[1])) lines.unshift(block[1]);
  const labels = [];
  for (const line of lines) {
    const m = LABEL_LINE.exec(line.trim());
    if (!m) continue;
    const name = m[1].trim();
    if (labels.some((x) => x.name.toLowerCase() === name.toLowerCase())) continue;
    labels.push({ name, optional: /\boptional\b/i.test(m[2] || '') });
  }
  return labels;
}

// The fields a post did not answer, as "field state". The issue's template
// line and the moderator's note both come from it, so they agree. An
// optional field is never a gap.
export function templateGaps(check, optional = []) {
  const skip = new Set(optional.map((f) => f.toLowerCase()));
  return check.filter((c) => c.state !== 'present' && !skip.has(c.field.toLowerCase())).map((c) => `${c.field} ${c.state}`);
}

// The moderator's note when the template message could not be read; the raw
// error goes to the log.
export function templateNote(err) {
  const status = (/^Discord \S+ \S+ -> (\d{3}) /.exec(String((err && err.message) || '')) || [])[1];
  if (status === '404') return "the template message was not found; check the forum's template link, so the default fields were checked";
  if (status === '403') return 'the bot may not read the template message; check its access to that post, so the default fields were checked';
  return 'the template message could not be read just now, so the default fields were checked';
}
