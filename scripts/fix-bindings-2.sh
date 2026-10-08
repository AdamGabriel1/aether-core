#!/usr/bin/env bash
# Segunda rodada de correções: Rust (tipo) e TypeScript (koffi em vez de ffi-napi).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

echo "==> Fix 1: Rust (cast i32)"

python3 - <<'PY'
from pathlib import Path
p = Path("bindings/rust/aether/src/lib.rs")
src = p.read_text()

old = "        for i in 0..100 { assert_eq!(arr.get(i), Some(i)); }"
new = "        for i in 0i32..100 { assert_eq!(arr.get(i as usize), Some(i)); }"

if old in src:
    src = src.replace(old, new)
    p.write_text(src)
    print("    ✓ substituído")
else:
    # fallback: tenta encontrar a linha por padrão e trocar
    import re
    src2 = re.sub(
        r"for i in 0\.\.100 \{ assert_eq!\(arr\.get\(i\), Some\(i\)\); \}",
        new,
        src,
    )
    if src2 != src:
        p.write_text(src2)
        print("    ✓ substituído (regex)")
    else:
        print("    ! linha não encontrada — verifique manualmente")
PY

echo "==> Fix 2: TypeScript com koffi"

# 2a. package.json sem ffi-napi/ref-napi
cat > bindings/typescript/package.json <<'EOF'
{
  "name": "@aether/core",
  "version": "0.1.0",
  "description": "TypeScript bindings for libaether",
  "main": "dist/index.js",
  "types": "dist/index.d.ts",
  "scripts": {
    "build": "tsc",
    "test": "npm run build && node dist/test.js"
  },
  "dependencies": {
    "koffi": "^2.9.0"
  },
  "devDependencies": {
    "typescript": "^5.3.0",
    "@types/node": "^20.10.0"
  }
}
EOF

# 2b. limpa node_modules velhos e lockfile
rm -rf bindings/typescript/node_modules bindings/typescript/package-lock.json

# 2c. index.ts reescrito com koffi
cat > bindings/typescript/src/index.ts <<'EOF'
import koffi from 'koffi';
import * as path from 'path';
import * as fs from 'fs';

function findLibrary(): string {
  if (process.env.AETHER_LIB) return process.env.AETHER_LIB;
  const candidates = [
    path.join(__dirname, '..', '..', '..', 'build', 'libaether.so'),
    path.join(__dirname, '..', '..', '..', 'build', 'libaether.dylib'),
    path.join(__dirname, '..', '..', '..', 'build', 'aether.dll'),
  ];
  for (const c of candidates) if (fs.existsSync(c)) return c;
  return 'aether';
}

const lib = koffi.load(findLibrary());

// Tipos opacos
const AetherString = koffi.opaque('AetherString');
const AetherArray = koffi.opaque('AetherArray');
const AetherMap = koffi.opaque('AetherMap');

// Protótipos
const aether_version = lib.func('const char* aether_version()');

const aether_string_new = lib.func('AetherString* aether_string_new(const char* utf8)');
const aether_string_cstr = lib.func('const char* aether_string_cstr(AetherString* s)');
const aether_string_len = lib.func('size_t aether_string_len(AetherString* s)');
const aether_string_concat = lib.func('AetherString* aether_string_concat(AetherString* a, AetherString* b)');
const aether_string_equals = lib.func('int aether_string_equals(AetherString* a, AetherString* b)');
const aether_string_free = lib.func('void aether_string_free(AetherString* s)');

const aether_array_new = lib.func('AetherArray* aether_array_new(size_t elem_size)');
const aether_array_len = lib.func('size_t aether_array_len(AetherArray* arr)');
const aether_array_capacity = lib.func('size_t aether_array_capacity(AetherArray* arr)');
const aether_array_get = lib.func('void* aether_array_get(AetherArray* arr, size_t index)');
const aether_array_push = lib.func('int aether_array_push(AetherArray* arr, void* elem)');
const aether_array_free = lib.func('void aether_array_free(AetherArray* arr)');

const aether_map_new = lib.func('AetherMap* aether_map_new()');
const aether_map_len = lib.func('size_t aether_map_len(AetherMap* map)');
const aether_map_put = lib.func('int aether_map_put(AetherMap* map, const char* key, void* value)');
const aether_map_get = lib.func('void* aether_map_get(AetherMap* map, const char* key)');
const aether_map_has = lib.func('int aether_map_has(AetherMap* map, const char* key)');
const aether_map_remove = lib.func('int aether_map_remove(AetherMap* map, const char* key)');
const aether_map_free = lib.func('void aether_map_free(AetherMap* map)');

// ============================================================
// API pública
// ============================================================

export function version(): string {
  return aether_version();
}

export class AetherStringHandle {
  private ptr: unknown;

  constructor(value: string) {
    this.ptr = aether_string_new(value);
    if (!this.ptr) throw new Error('aether_string_new returned NULL');
  }

  toString(): string {
    return aether_string_cstr(this.ptr);
  }

  length(): number {
    return Number(aether_string_len(this.ptr));
  }

  concat(other: AetherStringHandle): AetherStringHandle {
    const p = aether_string_concat(this.ptr, other.ptr);
    if (!p) throw new Error('aether_string_concat returned NULL');
    const s = Object.create(AetherStringHandle.prototype);
    (s as any).ptr = p;
    return s as AetherStringHandle;
  }

  equals(other: AetherStringHandle): boolean {
    return aether_string_equals(this.ptr, other.ptr) !== 0;
  }

  free(): void {
    aether_string_free(this.ptr);
    this.ptr = null;
  }
}

export class IntArray {
  private ptr: unknown;

  constructor() {
    this.ptr = aether_array_new(4);
    if (!this.ptr) throw new Error('aether_array_new returned NULL');
  }

  length(): number { return Number(aether_array_len(this.ptr)); }
  capacity(): number { return Number(aether_array_capacity(this.ptr)); }

  push(v: number): void {
    const buf = Buffer.alloc(4);
    buf.writeInt32LE(v, 0);
    const status = aether_array_push(this.ptr, buf);
    if (status !== 0) throw new Error('aether_array_push failed');
  }

  get(i: number): number {
    const p = aether_array_get(this.ptr, i);
    if (!p) throw new RangeError('index out of range');
    // koffi devolve um pointer; decodifica 4 bytes como int32 little-endian
    return koffi.decode(p, 'int32');
  }

  free(): void {
    aether_array_free(this.ptr);
    this.ptr = null;
  }
}

export class AetherMap {
  private ptr: unknown;
  private keep = new Map<string, unknown>();

  constructor() {
    this.ptr = aether_map_new();
    if (!this.ptr) throw new Error('aether_map_new returned NULL');
  }

  length(): number { return Number(aether_map_len(this.ptr)); }

  put(key: string, value: unknown): void {
    this.keep.set(key, value);
    const status = aether_map_put(this.ptr, key, null);
    if (status !== 0) throw new Error('aether_map_put failed');
  }

  get(key: string): unknown {
    return this.keep.get(key);
  }

  has(key: string): boolean {
    return aether_map_has(this.ptr, key) !== 0;
  }

  remove(key: string): boolean {
    const ok = aether_map_remove(this.ptr, key) === 0;
    this.keep.delete(key);
    return ok;
  }

  free(): void {
    aether_map_free(this.ptr);
    this.ptr = null;
  }
}
EOF

# 2d. test.ts atualizado
cat > bindings/typescript/src/test.ts <<'EOF'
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
EOF

echo "    ✓ TypeScript ok"

echo
echo "==> Pronto."
echo
echo "Próximos passos:"
echo "  cd bindings/rust && cargo test"
echo "  cd bindings/typescript && npm install && npm test"
echo "  ./scripts/test-all.sh"
