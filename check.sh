#!/usr/bin/env bash
# sanity check for the transcription progress bar logic (run: ./check.sh)
node - <<'EOF'
const fs = require('fs');
const src = fs.readFileSync('index.html', 'utf8');

function grab(name) {
    const i = src.indexOf('function ' + name);
    if (i < 0) throw new Error('missing function ' + name);
    return src.slice(i, src.indexOf('\n            }', i) + 15);
}

// tiny DOM stub
const els = {};
global.document = { getElementById: id => els[id] ??= { style: {}, hidden: true, textContent: '' } };
eval(grab('fmtTime') + grab('updateJobProgress'));

function run(segs, durMs, endMs) {
    segLines = segs; audioDurMs = durMs; lastEndMs = endMs;
    updateJobProgress();
    return els['job-progress'];
}

let el = run([], 100000, 0);
assert(el.hidden, 'bar hidden when no segments');

el = run(['x'], 100000, 25000);
assert(!el.hidden, 'bar visible while transcribing');
assert(els['job-progress-bar'].style.width === '25.0%', 'width 25%, got ' + els['job-progress-bar'].style.width);
assert(/25% - 00:00:25 \/ 00:01:40 transcribed/.test(els['job-progress-text'].textContent), 'label: ' + els['job-progress-text'].textContent);

el = run(['x'], 100000, 98500); // within 3s of end = done
assert(els['job-progress-bar'].style.width === '100.0%', 'done => 100%');
assert(/complete/.test(els['job-progress-text'].textContent), 'done label');

el = run(['x'], 100000, 500000); // overshoot never exceeds 100
assert(els['job-progress-bar'].style.width === '100.0%', 'clamped at 100%');

el = run(['x'], 0, 5000); // unknown duration => hidden, no divide-by-zero
assert(el.hidden, 'hidden when duration unknown');

console.log('OK: updateJobProgress behaves');
function assert(cond, msg) { if (!cond) { console.error('FAIL: ' + msg); process.exit(1); } }
EOF
