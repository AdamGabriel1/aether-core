# Bindings — aether-core

Bindings oficiais para a C ABI do Aether (`libaether`).

Cada binding é independente e consome a biblioteca compartilhada.

| Linguagem  | Diretório      | Mecanismo   | Teste                  |
| ---------- | -------------- | ----------- | ---------------------- |
| Rust       | `rust/`        | extern "C"  | `cargo test`           |
| Python     | `python/`      | ctypes      | `python -m unittest`   |
| Go         | `go/`          | cgo         | `go test`              |
| Ruby       | `ruby/`        | Fiddle      | `ruby aether_test.rb`  |
| Lua        | `lua/`         | LuaJIT FFI  | `luajit aether_test.lua` |
| C#         | `csharp/`      | P/Invoke    | `dotnet test`          |
| Java       | `java/`        | JNA         | `mvn test`             |
| TypeScript | `typescript/`  | ffi-napi    | `npm test`             |

## Convenções

- Todos expõem a mesma API conceitual: `string_new`, `string_cstr`, `string_free`, `array_new`, `array_push`, `array_get`, `map_new`, `map_put`, `map_get`, etc.
- Nomes em snake_case para casar com a ABI C.
- Ownership explícito: `*_free` sempre existe.
- Erros: as linguagens com exceções convertem `AetherStatus` em exceção; linguagens sem exceções retornam tuplas ou erros.

## Localizar a biblioteca

Todos os bindings procuram `libaether.so` (Linux), `libaether.dylib` (macOS) ou
`aether.dll` (Windows) em:

1. `AETHER_LIB` (variável de ambiente)
2. caminhos padrão do sistema
3. diretório relativo ao binding (`../../build/libaether.so`)
