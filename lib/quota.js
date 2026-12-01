'use strict';

// Only quota events leave this reader. Conversation text and credentials never do.
const fs = require('node:fs');
const path = require('node:path');
const { StringDecoder } = require('node:string_decoder');
const { defaultCodexHome } = require('./session');

const MAX_LINE = 1024 * 1024;
const STALE_MS = 15 * 60 * 1000;

function listSessions(root) {
  const files = [];
  const pending = [root];
  while (pending.length) {
    let entries;
    const dir = pending.pop();
    try { entries = fs.readdirSync(dir, { withFileTypes: true }); } catch { continue; }
    for (const entry of entries) {
      const file = path.join(dir, entry.name);
      if (entry.isDirectory()) pending.push(file);
      else if (entry.isFile() && entry.name.endsWith('.jsonl')) files.push(file);
    }
  }
  return files;
}

function normalizeWindow(raw, observedAt, now) {
  if (!raw || typeof raw.used_percent !== 'number' || !Number.isFinite(raw.used_percent)
    || raw.used_percent < 0 || raw.used_percent > 100) return null;
  const minutes = typeof raw.window_minutes === 'number' && Number.isFinite(raw.window_minutes)
    && raw.window_minutes > 0 ? raw.window_minutes : null;
  const reset = typeof raw.resets_at === 'number' && Number.isFinite(raw.resets_at)
    && raw.resets_at > 0 && raw.resets_at <= 253402300799 ? raw.resets_at : null;
  const expired = reset != null && reset * 1000 <= now;
  return {
    windowMinutes: minutes,
    usedPercent: raw.used_percent,
    lastRemainingPercent: Math.round((100 - raw.used_percent) * 10) / 10,
    remainingPercent: expired ? null : Math.round((100 - raw.used_percent) * 10) / 10,
    resetsAt: reset,
    expired,
    stale: now - observedAt > STALE_MS,
  };
}

function createQuotaReader({ codexHome = defaultCodexHome(), now = Date.now } = {}) {
  const cache = new Map();

  function consume(line, state) {
    if (!line.includes('"rate_limits"') || !line.includes('"token_count"')) return;
    let record;
    try { record = JSON.parse(line); } catch { return; }
    if (!record || record.type !== 'event_msg' || record.payload?.type !== 'token_count') return;
    const raw = record.payload.rate_limits;
    const timestamp = Date.parse(record.timestamp);
    if (!raw || !Number.isFinite(timestamp)) return;
    if (!normalizeWindow(raw.primary, timestamp, now()) && !normalizeWindow(raw.secondary, timestamp, now())) return;
    const id = typeof raw.limit_id === 'string' && raw.limit_id ? raw.limit_id : 'codex';
    if (!state.limits.has(id) || state.limits.get(id).timestamp <= timestamp) {
      state.limits.set(id, { raw, timestamp });
    }
  }

  function update(file) {
    const stat = fs.statSync(file);
    let state = cache.get(file);
    if (state && state.offset === stat.size && state.mtime === stat.mtimeMs) return state;
    const prefix = Buffer.alloc(Math.min(64, stat.size));
    const prefixFd = fs.openSync(file, 'r');
    try { fs.readSync(prefixFd, prefix, 0, prefix.length, 0); } finally { fs.closeSync(prefixFd); }
    // A rotated, replaced or truncated file must not retain its former quotas.
    if (!state || !prefix.subarray(0, state.prefix.length).equals(state.prefix)
      || state.ino !== stat.ino || state.birth !== stat.birthtimeMs || stat.size < state.offset
      || (stat.size === state.offset && stat.mtimeMs !== state.mtime)) {
      state = { ino: stat.ino, birth: stat.birthtimeMs, offset: 0, mtime: null, prefix,
        decoder: new StringDecoder('utf8'), pending: '', skipping: false, limits: new Map() };
      cache.set(file, state);
    }
    state.prefix = prefix;
    if (state.offset === stat.size) return state;
    const fd = fs.openSync(file, 'r');
    const buffer = Buffer.allocUnsafe(64 * 1024);
    try {
      while (state.offset < stat.size) {
        const count = fs.readSync(fd, buffer, 0, Math.min(buffer.length, stat.size - state.offset), state.offset);
        if (!count) break;
        state.offset += count;
        const chunk = state.decoder.write(buffer.subarray(0, count));
        let start = 0;
        for (let end = chunk.indexOf('\n'); end !== -1; end = chunk.indexOf('\n', start)) {
          if (!state.skipping && state.pending.length + end - start <= MAX_LINE) {
            consume(state.pending + chunk.slice(start, end), state);
          }
          state.pending = '';
          state.skipping = false;
          start = end + 1;
        }
        if (!state.skipping) {
          state.pending += chunk.slice(start);
          if (state.pending.length > MAX_LINE) { state.pending = ''; state.skipping = true; }
        }
      }
      state.mtime = stat.mtimeMs;
    } finally { fs.closeSync(fd); }
    return state;
  }

  function getSnapshot() {
    const files = [...listSessions(path.join(codexHome, 'sessions')),
      ...listSessions(path.join(codexHome, 'archived_sessions'))];
    const present = new Set(files);
    for (const file of cache.keys()) if (!present.has(file)) cache.delete(file);
    const latest = new Map();
    let unreadableFiles = 0;
    for (const file of files) {
      let state;
      try { state = update(file); } catch { unreadableFiles++; continue; }
      for (const [id, entry] of state.limits) {
        if (!latest.has(id) || latest.get(id).timestamp <= entry.timestamp) latest.set(id, entry);
      }
    }
    const generatedAt = now();
    const limits = [...latest].sort(([a], [b]) => a === b ? 0 : a === 'codex' ? -1 : b === 'codex' ? 1 : a.localeCompare(b))
      .map(([id, { raw, timestamp }]) => ({
        id,
        name: typeof raw.limit_name === 'string' ? raw.limit_name : id,
        plan: typeof raw.plan_type === 'string' ? raw.plan_type : null,
        observedAt: new Date(timestamp).toISOString(),
        primary: normalizeWindow(raw.primary, timestamp, generatedAt),
        secondary: normalizeWindow(raw.secondary, timestamp, generatedAt),
      }));
    return { status: limits.length ? 'ready' : 'waiting', generatedAt: new Date(generatedAt).toISOString(),
      source: 'local-session-logs', filesScanned: files.length, unreadableFiles, limits };
  }

  return { getSnapshot };
}

module.exports = { createQuotaReader, normalizeWindow };
