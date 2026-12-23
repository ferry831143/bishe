const fs = require('node:fs');
const vm = require('node:vm');
const assert = require('node:assert/strict');
const ts = require(process.env.ARKTS_TYPESCRIPT);
const exported = {};
vm.runInNewContext(ts.transpileModule(fs.readFileSync('entry/src/main/ets/common/DesktopCards.ets', 'utf8'), {
  compilerOptions: { module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2020 }
}).outputText, { exports: exported, require: () => ({}) });
const service = exported.DesktopCards;
const student = JSON.stringify({ trainNo: 'TEST-1', station: '测试站', arriveTime: '明天 12:00', idNumber: 'PRIVATE_ID' });
const pack = JSON.stringify([{ name: '证件', checked: false }, { name: '雨伞', checked: true }]);
const data = name => service.data(name, true, student, pack, '["register","info"]', 'none');
assert.equal(data('PackingCard').headline, '还差 1 件');
assert.equal(data('PackingCard').detail, '证件');
assert.equal(data('TripCard').headline, 'TEST-1');
assert.equal(data('ProgressCard').headline, '2 / 8 项已完成');
assert.equal(data('DocumentCard').headline, '待核对材料');
assert.equal(JSON.stringify(data('DocumentCard')).includes('PRIVATE_ID'), false);
for (const card of JSON.parse(fs.readFileSync('entry/src/main/resources/base/profile/form_config.json', 'utf8')).forms) {
  assert.equal(card.supportDimensions.includes(card.defaultDimension), true);
  assert.equal(fs.existsSync('entry/src/main/' + card.src), true);
  assert.equal(service.data(card.name, false, student, pack, '[]', 'passed').headline, '请先登录');
  assert.equal(service.data(card.name, false, student, pack, '[]', 'passed').detail.includes('TEST-1'), false);
}
console.log('PASS: all four card configurations, real progress, packing state, routes and logout privacy');

const memory = new Map();
const routes = [];
const navigationExports = {};
vm.runInNewContext(ts.transpileModule(fs.readFileSync('entry/src/main/ets/common/CardNavigation.ets', 'utf8'), {
  compilerOptions: { module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2020 }
}).outputText, {
  exports: navigationExports,
  require: () => ({ router: { pushUrl: async options => { routes.push(options.url); } } }),
  AppStorage: { get: key => memory.get(key), setOrCreate: (key, value) => memory.set(key, value) }
});
(async () => {
  const navigation = navigationExports.CardNavigation;
  navigation.receive({ parameters: { params: JSON.stringify({ cardRoute: 'pages/PackingListPage' }) } });
  await navigation.openPending();
  assert.equal(routes.length, 0, 'Logged-out card launches must wait for login');
  memory.set('loggedIn', true);
  await navigation.openPending();
  assert.equal(routes[0], 'pages/PackingListPage');
  assert.equal(memory.get('pendingCardRoute'), '');
  navigation.receive({ parameters: { params: JSON.stringify({ cardRoute: 'pages/UnknownPage' }) } });
  await navigation.openPending();
  assert.equal(routes.length, 1);
  console.log('PASS: system card params decoding, login gate, deep links and allowed destinations');
})().catch(e => { console.error(e); process.exitCode = 1; });
