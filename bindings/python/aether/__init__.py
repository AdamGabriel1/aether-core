"""Python bindings for libaether."""
import ctypes
import os
import sys
from pathlib import Path


def _find_library():
    if "AETHER_LIB" in os.environ:
        return os.environ["AETHER_LIB"]

    candidates = []
    if sys.platform == "darwin":
        names = ["libaether.dylib"]
    elif sys.platform == "win32":
        names = ["aether.dll"]
    else:
        names = ["libaether.so"]

    # relativo ao pacote: ../../../build
    here = Path(__file__).resolve()
    for base in [here.parent, here.parent.parent, here.parent.parent.parent]:
        for name in names:
            candidates.append(base / "build" / name)
            candidates.append(base / name)

    for c in candidates:
        if c.exists():
            return str(c)

    return names[0]


_lib_path = _find_library()
_lib = ctypes.CDLL(_lib_path)


class AetherError(Exception):
    pass


# ============================================================
# Tipos opacos
# ============================================================

c_void_p = ctypes.c_void_p
c_char_p = ctypes.c_char_p
c_size_t = ctypes.c_size_t
c_int = ctypes.c_int


# ============================================================
# Protótipos
# ============================================================

_lib.aether_version.restype = c_char_p
_lib.aether_version.argtypes = []

_lib.aether_status_name.restype = c_char_p
_lib.aether_status_name.argtypes = [c_int]

# Memória
_lib.aether_alloc.restype = c_void_p
_lib.aether_alloc.argtypes = [c_size_t]

_lib.aether_free.restype = None
_lib.aether_free.argtypes = [c_void_p]

# Erros
_lib.aether_error_new.restype = c_void_p
_lib.aether_error_new.argtypes = [c_int, c_char_p]

_lib.aether_error_status.restype = c_int
_lib.aether_error_status.argtypes = [c_void_p]

_lib.aether_error_message.restype = c_char_p
_lib.aether_error_message.argtypes = [c_void_p]

_lib.aether_error_free.restype = None
_lib.aether_error_free.argtypes = [c_void_p]

# Strings
_lib.aether_string_new.restype = c_void_p
_lib.aether_string_new.argtypes = [c_char_p]

_lib.aether_string_from_bytes.restype = c_void_p
_lib.aether_string_from_bytes.argtypes = [ctypes.POINTER(ctypes.c_uint8), c_size_t]

_lib.aether_string_concat.restype = c_void_p
_lib.aether_string_concat.argtypes = [c_void_p, c_void_p]

_lib.aether_string_cstr.restype = c_char_p
_lib.aether_string_cstr.argtypes = [c_void_p]

_lib.aether_string_len.restype = c_size_t
_lib.aether_string_len.argtypes = [c_void_p]

_lib.aether_string_equals.restype = c_int
_lib.aether_string_equals.argtypes = [c_void_p, c_void_p]

_lib.aether_string_free.restype = None
_lib.aether_string_free.argtypes = [c_void_p]

# Arrays
_lib.aether_array_new.restype = c_void_p
_lib.aether_array_new.argtypes = [c_size_t]

_lib.aether_array_len.restype = c_size_t
_lib.aether_array_len.argtypes = [c_void_p]

_lib.aether_array_capacity.restype = c_size_t
_lib.aether_array_capacity.argtypes = [c_void_p]

_lib.aether_array_get.restype = c_void_p
_lib.aether_array_get.argtypes = [c_void_p, c_size_t]

_lib.aether_array_set.restype = c_int
_lib.aether_array_set.argtypes = [c_void_p, c_size_t, c_void_p]

_lib.aether_array_push.restype = c_int
_lib.aether_array_push.argtypes = [c_void_p, c_void_p]

_lib.aether_array_pop.restype = c_int
_lib.aether_array_pop.argtypes = [c_void_p, c_void_p]

_lib.aether_array_clear.restype = None
_lib.aether_array_clear.argtypes = [c_void_p]

_lib.aether_array_free.restype = None
_lib.aether_array_free.argtypes = [c_void_p]

# Mapas
_lib.aether_map_new.restype = c_void_p
_lib.aether_map_new.argtypes = []

_lib.aether_map_len.restype = c_size_t
_lib.aether_map_len.argtypes = [c_void_p]

_lib.aether_map_put.restype = c_int
_lib.aether_map_put.argtypes = [c_void_p, c_char_p, c_void_p]

_lib.aether_map_get.restype = c_void_p
_lib.aether_map_get.argtypes = [c_void_p, c_char_p]

_lib.aether_map_has.restype = c_int
_lib.aether_map_has.argtypes = [c_void_p, c_char_p]

_lib.aether_map_remove.restype = c_int
_lib.aether_map_remove.argtypes = [c_void_p, c_char_p]

_lib.aether_map_free.restype = None
_lib.aether_map_free.argtypes = [c_void_p]


# ============================================================
# API Python
# ============================================================

def version() -> str:
    return _lib.aether_version().decode("utf-8")


class AetherString:
    __slots__ = ("_ptr",)

    def __init__(self, value):
        if isinstance(value, AetherString):
            value = value.as_str()
        if isinstance(value, str):
            self._ptr = _lib.aether_string_new(value.encode("utf-8"))
        elif isinstance(value, bytes):
            buf = (ctypes.c_uint8 * len(value)).from_buffer_copy(value)
            self._ptr = _lib.aether_string_from_bytes(buf, len(value))
        else:
            raise TypeError(f"unsupported type: {type(value)}")
        if not self._ptr:
            raise AetherError("aether_string_new returned NULL")

    @classmethod
    def _from_ptr(cls, ptr):
        obj = cls.__new__(cls)
        obj._ptr = ptr
        return obj

    def as_str(self) -> str:
        raw = _lib.aether_string_cstr(self._ptr)
        if raw is None:
            return ""
        return raw.decode("utf-8")

    def __len__(self):
        return _lib.aether_string_len(self._ptr)

    def __str__(self):
        return self.as_str()

    def __repr__(self):
        return f"AetherString({self.as_str()!r})"

    def __eq__(self, other):
        if isinstance(other, AetherString):
            return bool(_lib.aether_string_equals(self._ptr, other._ptr))
        return NotImplemented

    def __add__(self, other):
        if not isinstance(other, AetherString):
            other = AetherString(other)
        ptr = _lib.aether_string_concat(self._ptr, other._ptr)
        if not ptr:
            raise AetherError("aether_string_concat returned NULL")
        return AetherString._from_ptr(ptr)

    def __del__(self):
        if getattr(self, "_ptr", None):
            _lib.aether_string_free(self._ptr)
            self._ptr = None


class AetherArray:
    """Array genérico. `elem_size` em bytes."""

    __slots__ = ("_ptr", "_elem_size", "_ctype")

    def __init__(self, ctype):
        self._ctype = ctype
        self._elem_size = ctypes.sizeof(ctype)
        self._ptr = _lib.aether_array_new(self._elem_size)
        if not self._ptr:
            raise AetherError("aether_array_new returned NULL")

    def __len__(self):
        return _lib.aether_array_len(self._ptr)

    def capacity(self):
        return _lib.aether_array_capacity(self._ptr)

    def push(self, value):
        v = self._ctype(value)
        status = _lib.aether_array_push(self._ptr, ctypes.byref(v))
        if status != 0:
            raise AetherError(f"aether_array_push failed: {status}")

    def get(self, index):
        ptr = _lib.aether_array_get(self._ptr, index)
        if not ptr:
            raise IndexError(index)
        return self._ctype.from_address(ptr).value

    def set(self, index, value):
        v = self._ctype(value)
        status = _lib.aether_array_set(self._ptr, index, ctypes.byref(v))
        if status != 0:
            raise AetherError(f"aether_array_set failed: {status}")

    def pop(self):
        v = self._ctype()
        status = _lib.aether_array_pop(self._ptr, ctypes.byref(v))
        if status != 0:
            raise IndexError("pop from empty array")
        return v.value

    def clear(self):
        _lib.aether_array_clear(self._ptr)

    def __del__(self):
        if getattr(self, "_ptr", None):
            _lib.aether_array_free(self._ptr)
            self._ptr = None


class AetherMap:
    __slots__ = ("_ptr", "_keepalive")

    def __init__(self):
        self._ptr = _lib.aether_map_new()
        self._keepalive = {}
        if not self._ptr:
            raise AetherError("aether_map_new returned NULL")

    def __len__(self):
        return _lib.aether_map_len(self._ptr)

    def put(self, key: str, value):
        # mantém referência viva para o ponteiro não virar dangling
        self._keepalive[key] = value
        ptr = ctypes.cast(ctypes.pointer(ctypes.py_object(value)), c_void_p)
        status = _lib.aether_map_put(self._ptr, key.encode("utf-8"), ptr)
        if status != 0:
            raise AetherError(f"aether_map_put failed: {status}")

    def get(self, key: str):
        return self._keepalive.get(key)

    def has(self, key: str) -> bool:
        return bool(_lib.aether_map_has(self._ptr, key.encode("utf-8")))

    def remove(self, key: str):
        status = _lib.aether_map_remove(self._ptr, key.encode("utf-8"))
        if status != 0:
            raise KeyError(key)
        self._keepalive.pop(key, None)

    def __contains__(self, key):
        return self.has(key)

    def __del__(self):
        if getattr(self, "_ptr", None):
            _lib.aether_map_free(self._ptr)
            self._ptr = None


__all__ = [
    "version",
    "AetherError",
    "AetherString",
    "AetherArray",
    "AetherMap",
]
