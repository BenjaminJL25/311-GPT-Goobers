// Behavioral model and source structure checks; not an HDL simulator.
const fs = require('fs');
const path = require('path');
const root = path.join(__dirname, '..');
const read = p => fs.readFileSync(path.join(root, p), 'utf8');
const morse = read('Project.srcs/sources_1/new/games/game_morse.v');
const table = new Map([...morse.matchAll(/8'd(\d+): encode=6'd(\d+)/g)].map(m => [String.fromCharCode(+m[1]), +m[2]]));
if (table.size !== 36 || new Set(table.values()).size !== 36) throw Error('Morse alphabet incomplete or ambiguous');
const spell = c => table.get(c).toString(2).slice(1).replace(/0/g, '.').replace(/1/g, '-');
if (['s', 'o', 's'].map(spell).join(' ') !== '... --- ...') throw Error('SOS encoding');
if (spell('0') !== '-----' || spell('9') !== '----.') throw Error('Morse digits');
for (const [letter, code] of table) {
  let received = 1;
  for (const mark of spell(letter)) received = received * 2 + (mark === '-' ? 1 : 0);
  if (received !== code) throw Error('Morse roundtrip ' + letter);
}
// Match the directed RTL test's real jump policy across all speed changes.
let bottom = 6400, velocity = 0, metric = 0, score = 0, frames = 0;
let obstacle = [500, 800, 1100], passed = [false, false, false];
while (metric < 30 && frames++ < 3000) {
  const speed = metric < 10 ? 4 : metric < 20 ? 5 : 6;
  const jump = bottom === 6400 && obstacle.some(x => x >= 154 && x <= 174);
  let nv = velocity + 8, nb = bottom + nv;
  if (jump) { nv = -128; nb = bottom - 128; }
  if (nb >= 6400) { nb = 6400; nv = 0; }
  let earned = 0;
  for (let i = 0; i < 3; i++) {
    const height = 32 - Math.max(0, Math.abs(obstacle[i] - speed + 16 - 110) - 12) * 2;
    if (height > 0 && Math.trunc(nb / 16) >= 400 - height) throw Error('Runner collision at frame ' + frames);
    const scored = !passed[i] && obstacle[i] - speed + 32 < 98;
    if (scored) earned++;
    if (obstacle[i] < -32) { obstacle[i] += 900 - speed; passed[i] = false; }
    else obstacle[i] -= speed;
    if (scored) passed[i] = true;
  }
  bottom = nb; velocity = nv; metric += earned; score += earned * 10;
  if (metric >= 30) score += 100;
}
if (metric !== 30 || score !== 400) throw Error('Runner did not finish');
function files(dir) { return fs.readdirSync(dir, {withFileTypes: true}).flatMap(e => e.isDirectory() ? files(path.join(dir, e.name)) : /\.s?v$/.test(e.name) ? [path.join(dir, e.name)] : []); }
const sources = [...files(path.join(root, 'Project.srcs/sources_1/new')), ...files(path.join(root, 'Project.sim'))];
const pairs = {module: 'endmodule', package: 'endpackage', begin: 'end', case: 'endcase', function: 'endfunction', task: 'endtask'};
for (const file of sources) {
  const clean = fs.readFileSync(file, 'utf8').replace(/\/\/[^\n]*|\/\*[\s\S]*?\*\/|"(?:\\.|[^"\\])*"/g, '');
  const stack = [];
  for (const token of clean.match(/\b(module|endmodule|package|endpackage|begin|end|case|endcase|function|endfunction|task|endtask)\b/g) || []) {
    if (pairs[token]) stack.push(pairs[token]);
    else if (stack.pop() !== token) throw Error(file + ': ' + token);
  }
  if (stack.length) throw Error(file + ': unclosed blocks');
  for (const [a,b] of [['(',')'], ['[',']'], ['{','}']]) {
    let depth = 0;
    for (const c of clean) { if (c === a) depth++; if (c === b) depth--; if (depth < 0) throw Error(file + ': delimiter'); }
    if (depth) throw Error(file + ': unclosed delimiter');
  }
}
console.log(`PASS 36 Morse mappings, runner model (${frames} frames, 400 points), and ${sources.length} HDL structural checks. RTL simulation is still required.`);
