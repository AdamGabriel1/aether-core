import { version, AetherStringHandle, IntArray, AetherMap } from './index';

function assert(cond: boolean, msg: string) {
  if (!cond) throw new Error(msg);
}

assert(version() === '0.1.0', `version: ${version()}`);

const s = new AetherStringHandle('hello');
assert(s.toString() === 'hello', 'string');
assert(s.length() === 5, 'len');

const t = new AetherStringHandle(' world');
const u = s.concat(t);
assert(u.toString() === 'hello world', 'concat');

const arr = new IntArray();
for (let i = 0; i < 100; i++) arr.push(i);
assert(arr.length() === 100, `array len: ${arr.length()}`);
for (let i = 0; i < 100; i++) assert(arr.get(i) === i, `array[${i}]`);

const m = new AetherMap();
m.put('one', 1);
m.put('two', 2);
assert(m.length() === 2, 'map len');
assert(m.get('one') === 1, 'map get');
assert(m.has('one'), 'map has');
assert(!m.has('three'), 'map not has');

console.log('All TypeScript tests passed');
