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
