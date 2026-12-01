#!/usr/bin/env node
'use strict';

const { createQuotaReader } = require('../lib/quota');
const args = process.argv.slice(2);
const homeIndex = args.indexOf('--codex-home');
if (args.some((arg, i) => !['--watch', '--codex-home'].includes(arg) && !(homeIndex !== -1 && i === homeIndex + 1))
  || (homeIndex !== -1 && (!args[homeIndex + 1] || args[homeIndex + 1].startsWith('--')))) {
  console.error('Usage: node bin/codex-quota.js [--watch] [--codex-home PATH]');
  process.exit(1);
}
const reader = createQuotaReader(homeIndex === -1 ? {} : { codexHome: args[homeIndex + 1] });
function refresh() {
  try { process.stdout.write(`${JSON.stringify(reader.getSnapshot())}\n`); }
  catch { process.stdout.write(`${JSON.stringify({ status: 'error', limits: [], message: 'Unable to read quota snapshots.' })}\n`); }
}
refresh();
if (args.includes('--watch')) {
  setInterval(refresh, 5000);
  process.stdin.setEncoding('utf8');
  process.stdin.on('data', refresh);
  process.stdin.on('end', () => process.exit(0));
}
