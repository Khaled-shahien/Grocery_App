// Summarizes coverage/lcov.info by architectural layer and enforces the
// project's target (>= 80% on domain + state management).
//
//   flutter test --coverage && node tool/coverage_report.mjs [--min=80]
import { readFileSync } from 'node:fs';

const minArg = process.argv.find((a) => a.startsWith('--min='));
const minimum = minArg ? Number(minArg.split('=')[1]) : 80;

const files = {};
let current = null;
for (const line of readFileSync('coverage/lcov.info', 'utf8').split(/\r?\n/)) {
  if (line.startsWith('SF:')) {
    current = line.slice(3).split('\\').join('/');
    files[current] = { hit: 0, found: 0 };
  } else if (line.startsWith('DA:') && current) {
    const count = Number(line.slice(3).split(',')[1]);
    files[current].found++;
    if (count > 0) files[current].hit++;
  }
}

const generated = /\.g\.dart$|l10n\/gen\//;
function summarize(pattern) {
  let hit = 0;
  let found = 0;
  for (const [file, value] of Object.entries(files)) {
    if (!pattern.test(file) || generated.test(file)) continue;
    hit += value.hit;
    found += value.found;
  }
  return { hit, found, pct: found ? (100 * hit) / found : 100 };
}

const layers = {
  'domain': /\/domain\//,
  'state (cubits)': /cubit|auth_cubits|load_state/,
  'data': /\/data\//,
  'core logic': /core\/(error|money|network|utils|storage)|app_config\.dart|app_redirect\.dart/,
  'all lib': /lib\//,
};

for (const [name, pattern] of Object.entries(layers)) {
  const { hit, found, pct } = summarize(pattern);
  console.log(`${name.padEnd(16)} ${pct.toFixed(1).padStart(5)}%  (${hit}/${found})`);
}

const target = summarize(/\/domain\/|cubit|auth_cubits|load_state/);
console.log(`\ndomain + state  ${target.pct.toFixed(1)}%  (target >= ${minimum}%)`);
if (target.pct < minimum) {
  console.error('Coverage target not met.');
  process.exit(1);
}
