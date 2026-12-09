# aether-core

Núcleo do ecossistema Aether. Implementa a C ABI compartilhada (`libaether`) e a
primeira camada da biblioteca padrão (`std.core`).

## O que contém

- Memória: `aether_alloc`, `aether_realloc`, `aether_free`, `aether_memdup`
- Contexto: `aether_context_new`, `aether_context_free`
- Erros: `aether_error_new`, `aether_error_status`, `aether_error_message`
- Strings: UTF-8, length-aware, concat, equals
- Arrays: dinâmicos, homogêneos por `elem_size`
- Mapas: string → `void*`, com resize automático
- Versão: `aether_version`

## Build

```bash
cmake -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build
```

Gera:

- Linux: `build/libaether.so`
- macOS: `build/libaether.dylib`
- Windows: `build/aether.dll`

## Testes

```bash
cd build
ctest --output-on-failure
```

## Uso

### C

```c
#include "aether.h"

int main(void) {
    AetherString* s = aether_string_new("hello");
    AetherString* t = aether_string_new(" world");
    AetherString* u = aether_string_concat(s, t);
    printf("%s\n", aether_string_cstr(u));
    aether_string_free(s);
    aether_string_free(t);
    aether_string_free(u);
    return 0;
}
```

### Python

```python
import ctypes
lib = ctypes.CDLL("libaether.so")
lib.aether_string_new.restype = ctypes.c_void_p
lib.aether_string_new.argtypes = [ctypes.c_char_p]
lib.aether_string_cstr.restype = ctypes.c_char_p
lib.aether_string_cstr.argtypes = [ctypes.c_void_p]
lib.aether_string_free.argtypes = [ctypes.c_void_p]

s = lib.aether_string_new(b"hello")
print(lib.aether_string_cstr(s).decode())
lib.aether_string_free(s)
```

### Rust

```rust
use std::ffi::{CStr, CString};
use std::os::raw::c_char;

#[repr(C)]
pub struct AetherString { _private: [u8; 0] }

extern "C" {
    fn aether_string_new(utf8: *const c_char) -> *mut AetherString;
    fn aether_string_cstr(s: *const AetherString) -> *const c_char;
    fn aether_string_free(s: *mut AetherString);
}
```

### Go

```go
/*
#cgo LDFLAGS: -laether
#include "aether.h"
*/
import "C"
```

## Regras da ABI

1. Tipos opacos — o chamador nunca vê a struct interna.
2. Strings são UTF-8, terminadas em `\0`, com `len` separado.
3. Ownership: quem cria, libera.
4. Sem exceções — erros são valores (`AetherStatus`, `AetherError`).
5. Sem generics — `void*` + `elem_size`.
6. ABI só congela após 2+ consumidores reais.
7. Versionamento via `AETHER_VERSION_*`.

## Status

v0.1.0 — fundação inicial. Próximos módulos:
- `std.io`
- `std.fs`
- `std.collections` (list, set, deque)
- `std.json`
- `std.regex` (módulo separado, em Go, consumindo esta ABI)
