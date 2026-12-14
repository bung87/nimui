// Post-build patch for the JS target: std/hashes' string hash does x.slice() (a copy) and murmurHash over checked
// mulInt/addInt helpers plus a BigInt per tail byte. Every Table[string, _] lookup in the toolkit pays that.
// Replaces it with an FNV-1a loop over the byte array (string = array of byte values on this target).
// usage: node patch_js_hash.js file.js      (hash values only need to be consistent inside one run)
const fs = require('fs'); const f = process.argv[2]; let s = fs.readFileSync(f, 'utf8'); let n = 0;
const re = /function (murmurHash__pureZhashes_u\d+)\(x_p0\) \{/g; let m;
const fast = 'var h = 0x811c9dc5 | 0; for (var i = 0, l = x_p0.length; i < l; i++) { h ^= x_p0[i] & 255; h = Math.imul(h, 16777619); } h ^= h >>> 15; return h | 0;';
while ((m = re.exec(s))) {
  let i = m.index + m[0].length, depth = 1;
  while (depth > 0) { const c = s[i++]; if (c === '{') depth++; else if (c === '}') depth--; }
  s = s.slice(0, m.index) + 'function ' + m[1] + '(x_p0) { ' + fast + ' }' + s.slice(i); n++; re.lastIndex = m.index + 10;
}
s = s.replace(/x_p0\.slice\(0, \(?x_p0\)?\.length - 1 \+ 1\)/g, () => { n++; return 'x_p0'; });   // the copy made before hashing (any call site of this exact form)
fs.writeFileSync(f, s); console.log('patch_js_hash: ' + n + ' replacements');
