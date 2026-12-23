const fs = require('node:fs');
const vm = require('node:vm');
const assert = require('node:assert/strict');
const ts = require(process.env.ARKTS_TYPESCRIPT);
function load(source, globals = {}) {
  const target = { exports: {} };
  vm.runInNewContext(ts.transpileModule(source, {
    compilerOptions: { module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2020 }
  }).outputText, { exports: target.exports, Date, Math, Number, ...globals });
  return target.exports;
}
const validation = load(fs.readFileSync('entry/src/main/ets/common/OcrValidation.ets', 'utf8')).OcrValidation;
function testNumber(prefix) {
  const weights = [7, 9, 10, 5, 8, 4, 2, 1, 6, 3, 7, 9, 10, 5, 8, 4, 2];
  return prefix + '10X98765432'[[...prefix].reduce((sum, digit, i) => sum + Number(digit) * weights[i], 0) % 11];
}
// Synthetic fixtures, no user's identity data.
const idText = `姓名张测试性别男民族汉出生1990年1月1日住址测试地址公民身份号码${testNumber('11010519900101001')}`;
const identity = validation.identity(idText);
assert.equal(identity.name, '张测试');
assert.equal(validation.validId(identity.idNumber), true);
const notice = validation.notice('浙江树人学院\n录取通知书\n张测试 同学：\n专业：计算机科学');
assert.equal(notice.name, '张测试');
assert.equal(validation.check(notice, identity, '张测试'), '');
assert.match(validation.check({ ...notice, name: '李测试' }, identity, '张测试'), /两张材料姓名不一致/);
assert.match(validation.check(notice, identity, '其他人'), /账号姓名不一致/);
assert.match(validation.check({ ...notice, school: '' }, identity, '张测试'), /学校/);
assert.equal(validation.notice('录取通知书').name, '');
assert.equal(validation.validId(testNumber('11010519900231001')), false);
assert.equal(validation.validId(identity.idNumber.slice(0, 17) + (identity.idNumber[17] === '0' ? '1' : '0')), false);
assert.equal(validation.notice('浙江树人学院录取通知书姓名：张测试专业：计算机科学').name, '张测试');
assert.equal(validation.notice('浙江树人学院录取通知书张测试同学：经审核').name, '张测试');
assert.equal(validation.identity('姓名张测试住址测试地址身份证').idNumber, '');

const map = fs.readFileSync('entry/src/main/ets/pages/MapNavPage.ets', 'utf8');
const planner = map.slice(map.indexOf('  private planRoute(): void {'), map.indexOf('\n  build() {'));
let routes = 0;
const FakeQuery = class { setExtensions() {} };
const Harness = load(`export class Harness { ${planner} }`, {
  promptAction: { showToast() {} }, WalkRouteQuery: FakeQuery,
  FromAndTo: class {}, LatLonPoint: class {}
}).Harness;
function harness(current, nearby, latitude = 30.318) {
  const h = new Harness();
  Object.assign(h, {
    useCurrentLocation: current, currentLat: latitude, currentLon: 120.157,
    mapReady: true, routeSearch: { calculateWalkRouteAsyn() { routes++; } },
    canNavigate: () => nearby, requestCurrentLocation() {},
    placeByText: () => ({ latitude: 30.318, longitude: 120.157 }), startText: '北门', endText: '图书馆'
  });
  return h;
}
harness(false, false, 0).planRoute();
assert.equal(routes, 1, 'Manual preview must work outside campus with no GPS fix');
harness(true, false).planRoute();
assert.equal(routes, 1, 'Live navigation must be blocked outside campus');
harness(true, true).planRoute();
assert.equal(routes, 2, 'Live navigation must work near campus');
console.log('PASS: OCR mismatch, school, checksum, date, parsing, manual preview and live navigation boundary');

const memory = new Map();
const Store = load(fs.readFileSync('entry/src/main/ets/common/Store.ets', 'utf8'), {
  AppStorage: { get: k => memory.get(k), setOrCreate: (k, v) => memory.set(k, v) },
  require: () => ({ PackingEngine: { generate: () => [] }, ApiConfig: { LLM_API_KEY: '' } })
}).Store;
const first = { studentId: 'test-a', name: '甲' };
const second = { studentId: 'test-b', name: '乙' };
Store.registerAccount(first, 'test');
Store.registerAccount(second, 'test');
Store.saveStudent(first);
Store.saveFlow(['arrive', 'materials']);
Store.saveStr(Store.K_OCR_DATA, 'test-evidence-a');
Store.activateAccount(second);
assert.equal(memory.get(Store.K_FLOW), '[]');
assert.equal(memory.get(Store.K_OCR_DATA), '{}');
Store.saveFlow(['register']);
Store.activateAccount(first);
assert.equal(memory.get(Store.K_FLOW), '["arrive","materials"]');
assert.equal(memory.get(Store.K_OCR_DATA), 'test-evidence-a');
console.log('PASS: progress and OCR evidence remain separate across account switches');
