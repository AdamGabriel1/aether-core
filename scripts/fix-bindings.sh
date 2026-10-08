#!/usr/bin/env bash
# Corrige os bindings Rust, Go, Lua e TypeScript do aether-core.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

echo "==> Fix 1: Rust"

mkdir -p bindings/rust/aether-sys/src bindings/rust/aether/src

cat > bindings/rust/Cargo.toml <<'EOF'
[workspace]
members = ["aether-sys", "aether"]
resolver = "2"
EOF

cat > bindings/rust/aether-sys/Cargo.toml <<'EOF'
[package]
name = "aether-sys"
version = "0.1.0"
edition = "2021"
description = "Raw FFI bindings to libaether"
license = "MIT OR Apache-2.0"

[lib]
name = "aether_sys"
path = "src/lib.rs"
EOF

cat > bindings/rust/aether-sys/build.rs <<'EOF'
use std::env;
use std::path::PathBuf;

fn main() {
    let lib_dir = env::var("AETHER_LIB")
        .ok()
        .and_then(|p| PathBuf::from(p).parent().map(|p| p.to_path_buf()))
        .unwrap_or_else(|| {
            let manifest = PathBuf::from(env::var("CARGO_MANIFEST_DIR").unwrap());
            manifest
                .parent().unwrap()
                .parent().unwrap()
                .parent().unwrap()
                .join("build")
        });
    println!("cargo:rustc-link-search=native={}", lib_dir.display());
    println!("cargo:rustc-link-lib=dylib=aether");
}
EOF

cat > bindings/rust/aether-sys/src/lib.rs <<'EOF'
//! Raw FFI bindings to `libaether`.
#![allow(non_camel_case_types)]
#![allow(non_snake_case)]

use std::os::raw::{c_char, c_int, c_void};

#[repr(C)] pub struct AetherContext { _private: [u8; 0] }
#[repr(C)] pub struct AetherString  { _private: [u8; 0] }
#[repr(C)] pub struct AetherArray   { _private: [u8; 0] }
#[repr(C)] pub struct AetherMap     { _private: [u8; 0] }
#[repr(C)] pub struct AetherError   { _private: [u8; 0] }

pub type AetherStatus = c_int;
pub const AETHER_OK: AetherStatus = 0;
pub const AETHER_ERR_NULL: AetherStatus = 1;
pub const AETHER_ERR_MEMORY: AetherStatus = 2;
pub const AETHER_ERR_INVALID: AetherStatus = 3;
pub const AETHER_ERR_NOT_FOUND: AetherStatus = 4;
pub const AETHER_ERR_IO: AetherStatus = 5;
pub const AETHER_ERR_INTERNAL: AetherStatus = 6;
pub const AETHER_ERR_UNSUPPORTED: AetherStatus = 7;

extern "C" {
    pub fn aether_version() -> *const c_char;
    pub fn aether_status_name(status: AetherStatus) -> *const c_char;

    pub fn aether_alloc(size: usize) -> *mut c_void;
    pub fn aether_realloc(ptr: *mut c_void, size: usize) -> *mut c_void;
    pub fn aether_free(ptr: *mut c_void);
    pub fn aether_memdup(src: *const c_void, size: usize) -> *mut c_void;

    pub fn aether_context_new() -> *mut AetherContext;
    pub fn aether_context_free(ctx: *mut AetherContext);

    pub fn aether_error_new(status: AetherStatus, message: *const c_char) -> *mut AetherError;
    pub fn aether_error_status(err: *const AetherError) -> AetherStatus;
    pub fn aether_error_message(err: *const AetherError) -> *const c_char;
    pub fn aether_error_free(err: *mut AetherError);

    pub fn aether_string_new(utf8: *const c_char) -> *mut AetherString;
    pub fn aether_string_from_bytes(data: *const u8, len: usize) -> *mut AetherString;
    pub fn aether_string_concat(a: *const AetherString, b: *const AetherString) -> *mut AetherString;
    pub fn aether_string_cstr(s: *const AetherString) -> *const c_char;
    pub fn aether_string_len(s: *const AetherString) -> usize;
    pub fn aether_string_equals(a: *const AetherString, b: *const AetherString) -> c_int;
    pub fn aether_string_free(s: *mut AetherString);

    pub fn aether_array_new(elem_size: usize) -> *mut AetherArray;
    pub fn aether_array_len(arr: *const AetherArray) -> usize;
    pub fn aether_array_capacity(arr: *const AetherArray) -> usize;
    pub fn aether_array_get(arr: *const AetherArray, index: usize) -> *mut c_void;
    pub fn aether_array_set(arr: *mut AetherArray, index: usize, elem: *const c_void) -> AetherStatus;
    pub fn aether_array_push(arr: *mut AetherArray, elem: *const c_void) -> AetherStatus;
    pub fn aether_array_pop(arr: *mut AetherArray, out: *mut c_void) -> AetherStatus;
    pub fn aether_array_clear(arr: *mut AetherArray);
    pub fn aether_array_free(arr: *mut AetherArray);

    pub fn aether_map_new() -> *mut AetherMap;
    pub fn aether_map_len(map: *const AetherMap) -> usize;
    pub fn aether_map_put(map: *mut AetherMap, key: *const c_char, value: *mut c_void) -> AetherStatus;
    pub fn aether_map_get(map: *const AetherMap, key: *const c_char) -> *mut c_void;
    pub fn aether_map_has(map: *const AetherMap, key: *const c_char) -> c_int;
    pub fn aether_map_remove(map: *mut AetherMap, key: *const c_char) -> AetherStatus;
    pub fn aether_map_free(map: *mut AetherMap);
}
EOF

cat > bindings/rust/aether/Cargo.toml <<'EOF'
[package]
name = "aether"
version = "0.1.0"
edition = "2021"
description = "Safe Rust wrapper over libaether"
license = "MIT OR Apache-2.0"

[dependencies]
aether-sys = { path = "../aether-sys" }
EOF

cat > bindings/rust/aether/src/lib.rs <<'EOF'
//! Safe Rust wrapper over `libaether`.

use std::ffi::{CStr, CString};
use std::ptr::NonNull;

pub use aether_sys as sys;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Status {
    Ok, Null, Memory, Invalid, NotFound, Io, Internal, Unsupported, Unknown(i32),
}

impl Status {
    pub fn from_raw(code: i32) -> Self {
        match code {
            sys::AETHER_OK => Status::Ok,
            sys::AETHER_ERR_NULL => Status::Null,
            sys::AETHER_ERR_MEMORY => Status::Memory,
            sys::AETHER_ERR_INVALID => Status::Invalid,
            sys::AETHER_ERR_NOT_FOUND => Status::NotFound,
            sys::AETHER_ERR_IO => Status::Io,
            sys::AETHER_ERR_INTERNAL => Status::Internal,
            sys::AETHER_ERR_UNSUPPORTED => Status::Unsupported,
            other => Status::Unknown(other),
        }
    }
}

#[derive(Debug)]
pub struct Error { pub status: Status, pub message: String }

impl std::fmt::Display for Error {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        write!(f, "aether error ({:?}): {}", self.status, self.message)
    }
}
impl std::error::Error for Error {}

pub type Result<T> = std::result::Result<T, Error>;

fn check(status: i32) -> Result<()> {
    if status == sys::AETHER_OK { Ok(()) } else {
        Err(Error {
            status: Status::from_raw(status),
            message: unsafe {
                CStr::from_ptr(sys::aether_status_name(status)).to_string_lossy().into_owned()
            },
        })
    }
}

pub fn version() -> String {
    unsafe { CStr::from_ptr(sys::aether_version()).to_string_lossy().into_owned() }
}

pub struct AetherString { raw: NonNull<sys::AetherString> }

impl AetherString {
    pub fn new(s: &str) -> Result<Self> {
        let c = CString::new(s).map_err(|_| Error {
            status: Status::Invalid, message: "string contains NUL byte".into(),
        })?;
        let raw = unsafe { sys::aether_string_new(c.as_ptr()) };
        NonNull::new(raw).map(|raw| AetherString { raw }).ok_or_else(|| Error {
            status: Status::Memory, message: "aether_string_new returned NULL".into(),
        })
    }

    pub fn as_str(&self) -> &str {
        unsafe {
            let ptr = sys::aether_string_cstr(self.raw.as_ptr());
            CStr::from_ptr(ptr).to_str().unwrap_or("")
        }
    }

    pub fn len(&self) -> usize { unsafe { sys::aether_string_len(self.raw.as_ptr()) } }
    pub fn is_empty(&self) -> bool { self.len() == 0 }

    pub fn concat(&self, other: &AetherString) -> Result<AetherString> {
        let raw = unsafe { sys::aether_string_concat(self.raw.as_ptr(), other.raw.as_ptr()) };
        NonNull::new(raw).map(|raw| AetherString { raw }).ok_or_else(|| Error {
            status: Status::Memory, message: "aether_string_concat returned NULL".into(),
        })
    }

    pub fn equals(&self, other: &AetherString) -> bool {
        unsafe { sys::aether_string_equals(self.raw.as_ptr(), other.raw.as_ptr()) != 0 }
    }
}

impl Drop for AetherString {
    fn drop(&mut self) { unsafe { sys::aether_string_free(self.raw.as_ptr()) } }
}

impl std::fmt::Debug for AetherString {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        write!(f, "AetherString({:?})", self.as_str())
    }
}

pub struct AetherArray<T: Copy> {
    raw: NonNull<sys::AetherArray>,
    _marker: std::marker::PhantomData<T>,
}

impl<T: Copy> AetherArray<T> {
    pub fn new() -> Result<Self> {
        let raw = unsafe { sys::aether_array_new(std::mem::size_of::<T>()) };
        NonNull::new(raw).map(|raw| AetherArray { raw, _marker: std::marker::PhantomData })
            .ok_or_else(|| Error { status: Status::Memory, message: "array_new NULL".into() })
    }
    pub fn len(&self) -> usize { unsafe { sys::aether_array_len(self.raw.as_ptr()) } }
    pub fn is_empty(&self) -> bool { self.len() == 0 }
    pub fn capacity(&self) -> usize { unsafe { sys::aether_array_capacity(self.raw.as_ptr()) } }
    pub fn push(&mut self, value: T) -> Result<()> {
        check(unsafe { sys::aether_array_push(self.raw.as_ptr(), &value as *const T as *const _) })
    }
    pub fn get(&self, index: usize) -> Option<T> {
        let ptr = unsafe { sys::aether_array_get(self.raw.as_ptr(), index) };
        if ptr.is_null() { None } else { Some(unsafe { *(ptr as *const T) }) }
    }
    pub fn set(&mut self, index: usize, value: T) -> Result<()> {
        check(unsafe { sys::aether_array_set(self.raw.as_ptr(), index, &value as *const T as *const _) })
    }
    pub fn pop(&mut self) -> Option<T> {
        let mut out: T = unsafe { std::mem::zeroed() };
        let status = unsafe { sys::aether_array_pop(self.raw.as_ptr(), &mut out as *mut T as *mut _) };
        if status == sys::AETHER_OK { Some(out) } else { None }
    }
    pub fn clear(&mut self) { unsafe { sys::aether_array_clear(self.raw.as_ptr()) } }
}

impl<T: Copy> Drop for AetherArray<T> {
    fn drop(&mut self) { unsafe { sys::aether_array_free(self.raw.as_ptr()) } }
}

pub struct AetherMap { raw: NonNull<sys::AetherMap> }

impl AetherMap {
    pub fn new() -> Result<Self> {
        let raw = unsafe { sys::aether_map_new() };
        NonNull::new(raw).map(|raw| AetherMap { raw })
            .ok_or_else(|| Error { status: Status::Memory, message: "map_new NULL".into() })
    }
    pub fn len(&self) -> usize { unsafe { sys::aether_map_len(self.raw.as_ptr()) } }
    pub fn is_empty(&self) -> bool { self.len() == 0 }
    pub fn put(&mut self, key: &str, value: *mut std::ffi::c_void) -> Result<()> {
        let c = CString::new(key).map_err(|_| Error {
            status: Status::Invalid, message: "key contains NUL byte".into(),
        })?;
        check(unsafe { sys::aether_map_put(self.raw.as_ptr(), c.as_ptr(), value) })
    }
    pub fn get(&self, key: &str) -> *mut std::ffi::c_void {
        let c = match CString::new(key) { Ok(c) => c, Err(_) => return std::ptr::null_mut() };
        unsafe { sys::aether_map_get(self.raw.as_ptr(), c.as_ptr()) }
    }
    pub fn has(&self, key: &str) -> bool {
        let c = match CString::new(key) { Ok(c) => c, Err(_) => return false };
        unsafe { sys::aether_map_has(self.raw.as_ptr(), c.as_ptr()) != 0 }
    }
    pub fn remove(&mut self, key: &str) -> Result<()> {
        let c = CString::new(key).map_err(|_| Error {
            status: Status::Invalid, message: "key contains NUL byte".into(),
        })?;
        check(unsafe { sys::aether_map_remove(self.raw.as_ptr(), c.as_ptr()) })
    }
}

impl Drop for AetherMap {
    fn drop(&mut self) { unsafe { sys::aether_map_free(self.raw.as_ptr()) } }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test] fn test_version() { assert_eq!(version(), "0.1.0"); }

    #[test] fn test_string() {
        let s = AetherString::new("hello").unwrap();
        assert_eq!(s.as_str(), "hello");
        assert_eq!(s.len(), 5);
        let t = AetherString::new(" world").unwrap();
        let u = s.concat(&t).unwrap();
        assert_eq!(u.as_str(), "hello world");
    }

    #[test] fn test_array() {
        let mut arr: AetherArray<i32> = AetherArray::new().unwrap();
        for i in 0..100 { arr.push(i).unwrap(); }
        assert_eq!(arr.len(), 100);
        for i in 0..100 { assert_eq!(arr.get(i), Some(i)); }
    }

    #[test] fn test_map() {
        let mut m = AetherMap::new().unwrap();
        let a: i32 = 1;
        m.put("one", &a as *const i32 as *mut _).unwrap();
        assert_eq!(m.len(), 1);
        assert!(m.has("one"));
    }
}
EOF

echo "    ✓ Rust ok"

echo "==> Fix 2: Go CFLAGS"

AETHER_GO="bindings/go/aether/aether.go"

# substitui apenas o bloco de comentário cgo
python3 - <<'PY'
import re
from pathlib import Path
p = Path("bindings/go/aether/aether.go")
src = p.read_text()

new_cgo = '''/*
#cgo CFLAGS: -I${SRCDIR}/../../../include
#cgo LDFLAGS: -L${SRCDIR}/../../../build -laether
#cgo linux LDFLAGS: -Wl,-rpath,${SRCDIR}/../../../build
#cgo darwin LDFLAGS: -Wl,-rpath,${SRCDIR}/../../../build

#include <stdlib.h>
#include "aether.h"
*/'''

src = re.sub(r'/\*\n#cgo.*?\*/', new_cgo, src, count=1, flags=re.DOTALL)
p.write_text(src)
print("    ✓ Go ok")
PY

echo "==> Fix 3: Lua (LuaJIT __len)"

cat > bindings/lua/aether.lua <<'EOF'
-- Bindings Lua (LuaJIT FFI) para libaether.

local ffi = require("ffi")

ffi.cdef[[
    const char* aether_version(void);

    typedef struct AetherString AetherString;
    AetherString* aether_string_new(const char* utf8);
    AetherString* aether_string_concat(const AetherString* a, const AetherString* b);
    const char*   aether_string_cstr(const AetherString* s);
    size_t        aether_string_len(const AetherString* s);
    int           aether_string_equals(const AetherString* a, const AetherString* b);
    void          aether_string_free(AetherString* s);

    typedef struct AetherArray AetherArray;
    AetherArray* aether_array_new(size_t elem_size);
    size_t       aether_array_len(const AetherArray* arr);
    size_t       aether_array_capacity(const AetherArray* arr);
    void*        aether_array_get(const AetherArray* arr, size_t index);
    int          aether_array_push(AetherArray* arr, const void* elem);
    void         aether_array_free(AetherArray* arr);

    typedef struct AetherMap AetherMap;
    AetherMap* aether_map_new(void);
    size_t     aether_map_len(const AetherMap* map);
    int        aether_map_put(AetherMap* map, const char* key, void* value);
    void*      aether_map_get(const AetherMap* map, const char* key);
    int        aether_map_has(const AetherMap* map, const char* key);
    int        aether_map_remove(AetherMap* map, const char* key);
    void       aether_map_free(AetherMap* map);
]]

local function find_lib()
    if os.getenv("AETHER_LIB") then return os.getenv("AETHER_LIB") end
    local candidates = {
        "./build/libaether.so", "../../build/libaether.so", "../../../build/libaether.so",
        "./build/libaether.dylib", "../../build/libaether.dylib", "../../../build/libaether.dylib",
        "./build/aether.dll", "../../build/aether.dll", "../../../build/aether.dll",
    }
    for _, p in ipairs(candidates) do
        local f = io.open(p, "r")
        if f then f:close() return p end
    end
    return "libaether.so"
end

local lib = ffi.load(find_lib())

local Aether = {}

function Aether.version()
    return ffi.string(lib.aether_version())
end

-- String
local String_mt = {}
String_mt.__index = String_mt

function String_mt.__tostring(self)
    return ffi.string(lib.aether_string_cstr(self.ptr))
end

function String_mt:len()
    return tonumber(lib.aether_string_len(self.ptr))
end

function String_mt.__eq(a, b)
    return lib.aether_string_equals(a.ptr, b.ptr) ~= 0
end

function String_mt.__gc(self)
    if self.ptr ~= nil then
        lib.aether_string_free(self.ptr)
        self.ptr = nil
    end
end

function Aether.string(value)
    local ptr = lib.aether_string_new(value)
    if ptr == nil then error("aether_string_new returned NULL") end
    return setmetatable({ ptr = ptr }, String_mt)
end

function Aether.concat(a, b)
    local ptr = lib.aether_string_concat(a.ptr, b.ptr)
    if ptr == nil then error("aether_string_concat returned NULL") end
    return setmetatable({ ptr = ptr }, String_mt)
end

-- IntArray (int32)
local IntArray_mt = {}
IntArray_mt.__index = IntArray_mt

function IntArray_mt:len()
    return tonumber(lib.aether_array_len(self.ptr))
end

function IntArray_mt.__gc(self)
    if self.ptr ~= nil then
        lib.aether_array_free(self.ptr)
        self.ptr = nil
    end
end

function Aether.int_array()
    local ptr = lib.aether_array_new(4)
    if ptr == nil then error("aether_array_new returned NULL") end
    return setmetatable({ ptr = ptr }, IntArray_mt)
end

function IntArray_mt:push(v)
    local buf = ffi.new("int32_t[1]", v)
    local status = lib.aether_array_push(self.ptr, buf)
    if status ~= 0 then error("push failed") end
end

function IntArray_mt:get(i)
    local p = lib.aether_array_get(self.ptr, i)
    if p == nil then return nil end
    return ffi.cast("int32_t*", p)[0]
end

-- Map
local Map_mt = {}
Map_mt.__index = Map_mt

function Map_mt:len()
    return tonumber(lib.aether_map_len(self.ptr))
end

function Map_mt.__gc(self)
    if self.ptr ~= nil then
        lib.aether_map_free(self.ptr)
        self.ptr = nil
    end
end

function Aether.map()
    local ptr = lib.aether_map_new()
    if ptr == nil then error("aether_map_new returned NULL") end
    return setmetatable({ ptr = ptr, keep = {} }, Map_mt)
end

function Map_mt:put(key, value)
    self.keep[key] = value
    lib.aether_map_put(self.ptr, key, nil)
end

function Map_mt:get(key)
    return self.keep[key]
end

function Map_mt:has(key)
    return lib.aether_map_has(self.ptr, key) ~= 0
end

function Map_mt:remove(key)
    local status = lib.aether_map_remove(self.ptr, key)
    self.keep[key] = nil
    return status == 0
end

return Aether
EOF

cat > bindings/lua/aether_test.lua <<'EOF'
local Aether = require("aether")

assert(Aether.version() == "0.1.0", "version: " .. Aether.version())

local s = Aether.string("hello")
assert(tostring(s) == "hello", "tostring")
assert(s:len() == 5, "len: " .. tostring(s:len()))

local t = Aether.string(" world")
local u = Aether.concat(s, t)
assert(tostring(u) == "hello world", "concat")

local arr = Aether.int_array()
for i = 0, 99 do arr:push(i) end
assert(arr:len() == 100, "array len")
for i = 0, 99 do
    assert(arr:get(i) == i, "index " .. i)
end

local m = Aether.map()
m:put("one", 1)
m:put("two", 2)
assert(m:len() == 2, "map len")
assert(m:get("one") == 1, "map get")
assert(m:has("one"))
assert(not m:has("three"))

print("All Lua tests passed")
EOF

echo "    ✓ Lua ok"

echo "==> Fix 4: TypeScript"

# 4a. mudar test para rodar build antes
python3 - <<'PY'
import json
from pathlib import Path
p = Path("bindings/typescript/package.json")
data = json.loads(p.read_text())
data["scripts"]["test"] = "npm run build && node dist/test.js"
p.write_text(json.dumps(data, indent=2) + "\n")
print("    ✓ package.json ok")
PY

# 4b. garantir que o index.ts existe
if [ ! -f bindings/typescript/src/index.ts ]; then
    echo "    ! bindings/typescript/src/index.ts não existe, crie-o antes de rodar"
fi

echo
echo "==> Pronto."
echo
echo "Próximos passos:"
echo "  cd bindings/rust && cargo test"
echo "  cd bindings/go && go test ./..."
echo "  cd bindings/lua && luajit aether_test.lua"
echo "  cd bindings/typescript && npm install && npm test"
echo
echo "Ou rode tudo de novo:"
echo "  ./scripts/test-all.sh"
