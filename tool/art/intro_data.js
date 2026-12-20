// 잼민이 인트로 HTML에서 글자 모양·색 같은 데이터(코드 아닌 값)만 꺼내 JSON으로 써요. usage: node intro_data.js INTRO_HTML OUT.json
const fs = require('fs'), vm = require('vm');
const s = fs.readFileSync(process.argv[2], 'utf8');
const out = {};
for (const name of ['PAL', 'BAYER4', 'SERIF_WICK', 'SERIF_SHIM', 'SERIF_JI', 'FONT5', 'KO_SMALL', 'FONT4', 'LIGHT_COORDS']) {
  const i = s.indexOf('const ' + name + ' = ');
  if (i < 0) throw new Error('miss ' + name);
  let j = i + ('const ' + name + ' = ').length;
  const open = s[j], close = open === '{' ? '}' : ']';
  let depth = 0, k = j;
  for (; k < s.length; k++) {
    if (s[k] === open) depth++;
    else if (s[k] === close) { depth--; if (depth === 0) break; }
  }
  const lit = s.slice(j, k + 1).replace(/\/\/[^\n]*/g, '');
  if (/[()=;]/.test(lit.replace(/'[^']*'|"[^"]*"/g, ''))) throw new Error('not a plain literal: ' + name);
  out[name] = vm.runInNewContext('(' + lit + ')', {});
}
fs.writeFileSync(process.argv[3], JSON.stringify(out));
console.log(Object.keys(out).map(k => k + ':' + (Array.isArray(out[k]) ? out[k].length : Object.keys(out[k]).length)).join(' '));
