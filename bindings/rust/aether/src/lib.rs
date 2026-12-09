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
        for i in 0i32..100 { assert_eq!(arr.get(i as usize), Some(i)); }
    }

    #[test] fn test_map() {
        let mut m = AetherMap::new().unwrap();
        let a: i32 = 1;
        m.put("one", &a as *const i32 as *mut _).unwrap();
        assert_eq!(m.len(), 1);
        assert!(m.has("one"));
    }
}
