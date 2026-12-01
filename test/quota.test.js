'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { createQuotaReader, normalizeWindow } = require('../lib/quota');

const now = Date.parse('2026-11-29T18:00:00Z');
function event(timestamp, percent, id = 'codex', window = {}) {
  return JSON.stringify({ timestamp, type: 'event_msg', payload: { type: 'token_count', rate_limits: {
    limit_id: id, plan_type: 'plus',
    primary: { used_percent: percent, window_minutes: 300, resets_at: now / 1000 + 3600, ...window },
  } } });
}
function setup(t) {
  const home = fs.mkdtempSync(path.join(os.tmpdir(), 'codex-quota-'));
  t.after(() => fs.rmSync(home, { recursive: true, force: true }));
  fs.mkdirSync(path.join(home, 'sessions'));
  return { home, file: path.join(home, 'sessions', 'session.jsonl'), reader: createQuotaReader({ codexHome: home, now: () => now }) };
}

test('picks the newest quota timestamp across sessions, independently of file modification time', (t) => {
  const { home, file, reader } = setup(t);
  fs.writeFileSync(file, event('2026-11-29T17:59:00Z', 20) + '\n');
  const old = path.join(home, 'sessions', 'touched-old.jsonl');
  fs.writeFileSync(old, event('2026-11-28T17:59:00Z', 99) + '\n');
  fs.writeFileSync(path.join(home, 'sessions', 'new-without-quota.jsonl'), '{"type":"session_meta"}\n');
  fs.utimesSync(old, new Date(now), new Date(now + 60000));
  const snapshot = reader.getSnapshot();
  assert.equal(snapshot.status, 'ready');
  assert.equal(snapshot.limits[0].primary.remainingPercent, 80);
  assert.equal(snapshot.limits[0].observedAt, '2026-11-29T17:59:00.000Z');
});

test('incremental reads complete split UTF-8 JSON records and ignore duplicate events', (t) => {
  const { file, reader } = setup(t);
  const line = Buffer.from(event('2026-11-29T17:59:00Z', 12, 'spécial'));
  const split = line.indexOf(Buffer.from('é')) + 1;
  fs.writeFileSync(file, line.subarray(0, split));
  assert.equal(reader.getSnapshot().status, 'waiting');
  fs.appendFileSync(file, Buffer.concat([line.subarray(split), Buffer.from('\n')]));
  assert.equal(reader.getSnapshot().limits[0].primary.remainingPercent, 88);
  assert.equal(reader.getSnapshot().limits[0].id, 'spécial');
  fs.appendFileSync(file, Buffer.concat([line, Buffer.from('\n')]));
  assert.equal(reader.getSnapshot().limits.length, 1);
});

test('retains different quota buckets and discovers newly created archived files', (t) => {
  const { home, file, reader } = setup(t);
  fs.writeFileSync(file, event('2026-11-29T17:59:00Z', 10) + '\n');
  reader.getSnapshot();
  fs.mkdirSync(path.join(home, 'archived_sessions'));
  fs.writeFileSync(path.join(home, 'archived_sessions', 'other.jsonl'), event('2026-11-29T17:59:30Z', 50, 'other') + '\n');
  assert.deepEqual(reader.getSnapshot().limits.map(l => l.id), ['codex', 'other']);
});

test('expired windows become unknown instead of resetting automatically to 100%', (t) => {
  const { file, reader } = setup(t);
  fs.writeFileSync(file, event('2026-11-29T16:00:00Z', 75, 'codex', { resets_at: now / 1000 - 1 }) + '\n');
  const quota = reader.getSnapshot().limits[0].primary;
  assert.equal(quota.remainingPercent, null);
  assert.equal(quota.lastRemainingPercent, 25);
  assert.equal(quota.expired, true);
  assert.equal(quota.stale, true);
});

test('file truncation and deletion discard cached quota data', (t) => {
  const { file, reader } = setup(t);
  fs.writeFileSync(file, event('2026-11-29T17:59:00Z', 12) + '\n');
  assert.equal(reader.getSnapshot().status, 'ready');
  fs.writeFileSync(file, '\n');
  assert.equal(reader.getSnapshot().status, 'waiting');
  fs.writeFileSync(file, event('2026-11-29T17:59:00Z', 12) + '\n');
  assert.equal(reader.getSnapshot().status, 'ready');
  fs.unlinkSync(file);
  assert.equal(reader.getSnapshot().status, 'waiting');
});

test('malformed data and huge non-quota lines do not prevent later quota reads', (t) => {
  const { file, reader } = setup(t);
  fs.writeFileSync(file, 'bad json\n' + 'x'.repeat(2 * 1024 * 1024) + '\n'
    + event('2026-11-29T17:59:00Z', 15) + '\n');
  assert.equal(reader.getSnapshot().limits[0].primary.remainingPercent, 85);
  assert.equal(normalizeWindow({ used_percent: null }, now, now), null);
  assert.equal(normalizeWindow({ used_percent: -1 }, now, now), null);
  assert.equal(normalizeWindow({ used_percent: 101 }, now, now), null);
  assert.equal(normalizeWindow({ used_percent: 0 }, now, now).remainingPercent, 100);
});

test('out-of-order events never roll back the most recent quota', (t) => {
  const { file, reader } = setup(t);
  fs.writeFileSync(file, event('2026-11-29T17:59:00Z', 15) + '\n'
    + event('2026-11-29T17:58:00Z', 70) + '\n');
  assert.equal(reader.getSnapshot().limits[0].primary.remainingPercent, 85);
});
