const fs = require('node:fs');
const assert = require('node:assert/strict');
const source = fs.readFileSync('entry/src/main/ets/pages/AiButlerPage.ets', 'utf8');
const match = source.match(/\}, \(m: ChatMsg, idx: number\) => (.+)\)/);
assert.ok(match, 'Message list must have an explicit key');
const key = new Function('m', 'idx', `return ${match[1]}`);
// Model ForEach caching immutable message objects by their declared key.
const cache = new Map();
function render(text) {
  const m = { role: 'ai', text };
  const id = key(m, 0);
  if (!cache.has(id)) cache.set(id, m.text);
  return cache.get(id);
}
const prefix = '张总，你的报到流程如下：';
assert.equal(render(prefix), prefix);
const full = prefix + '\n1.录入资料\n2.准备证件\n3.完成行李清单\n4.到达学校\n5.办理报到\n6.领取材料\n7.宿舍入住';
assert.equal(render(full), full, 'Same first 12 characters must not freeze the reply');
assert.notEqual(key({ role: 'ai', text: prefix }, 0), key({ role: 'ai', text: full }, 0));
assert.match(source, /\.flexShrink\(0\)/);
console.log('PASS: same-prefix streaming updates render all seven lines, with non-shrinking bubbles');
