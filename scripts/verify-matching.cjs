// Run with the TypeScript compiler bundled with the local HarmonyOS SDK.
const fs = require('node:fs');
const vm = require('node:vm');
const assert = require('node:assert/strict');
const ts = require(process.env.ARKTS_TYPESCRIPT);
const state = new Map();
const accounts = [
  { student: { studentId: 'a', name: '甲', hometown: '杭州', major: '计算机' } },
  { student: { studentId: 'b', name: '乙', hometown: '绍兴', major: '美术' } },
  { student: { studentId: 'c', name: '丙', hometown: '宁波', major: '设计' } }
];
let active = accounts[0].student;
const store = {
  K_MATCHES: 'matches', K_DIRECT_MESSAGES: 'messages',
  student: () => active, accounts: () => accounts,
  ensureCurrentAccount: () => {}, saveStr: (k, v) => state.set(k, v)
};
const moduleState = { exports: {} };
const compiled = ts.transpileModule(fs.readFileSync('entry/src/main/ets/common/MatchService.ets', 'utf8'), {
  compilerOptions: { module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2020 }
}).outputText;
vm.runInNewContext(compiled, {
  exports: moduleState.exports,
  require: () => ({ Store: store }),
  AppStorage: { get: k => state.get(k) }, Date, Math: { random: () => 0, floor: Math.floor }, JSON, Error
});
const service = moduleState.exports.MatchService;
(async () => {
  await service.createRequest();
  await service.createRequest();
  assert.equal((await service.inbox()).length, 1);
  const candidate = (await service.inbox())[0];
  assert.equal(candidate.status, 'discovered');
  assert.equal(candidate.major, '美术');
  assert.equal(candidate.hometown, '绍兴');
  assert.throws(() => service.sendMessage(candidate.id, 'not friends'));
  active = accounts[1].student;
  assert.equal((await service.inbox()).length, 0);
  await assert.rejects(service.decide(candidate.id, true));
  active = accounts[0].student;
  service.requestFriend(candidate.id);
  assert.throws(() => service.requestFriend(candidate.id));
  await assert.rejects(service.decide(candidate.id, true));
  active = accounts[1].student;
  assert.equal((await service.inbox())[0].status, 'pending');
  await service.decide(candidate.id, true);
  await assert.rejects(service.decide(candidate.id, false));
  service.sendMessage(candidate.id, '你好');
  active = accounts[0].student;
  assert.equal(service.messages(candidate.id)[0].text, '你好');
  service.sendMessage(candidate.id, '你好呀');
  active = accounts[1].student;
  assert.equal(service.messages(candidate.id).length, 2);
  active = accounts[2].student;
  assert.equal(service.messages(candidate.id).length, 0);
  assert.throws(() => service.sendMessage(candidate.id, 'unauthorized'));
  console.log('PASS: discovery, profile, friend request, consent, account switching and chat access');
})().catch(e => { console.error(e); process.exitCode = 1; });
