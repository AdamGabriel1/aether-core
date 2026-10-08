#!/usr/bin/env bash
# Corrige conflito de nomes no binding TypeScript (koffi opaque vs classe).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

FILE="bindings/typescript/src/index.ts"

echo "==> Fix TypeScript: renomear tipos opacos do koffi"

python3 - <<'PY'
from pathlib import Path
p = Path("bindings/typescript/src/index.ts")
src = p.read_text()

# 1. Renomear declarações dos tipos opacos
src = src.replace(
    "const AetherString = koffi.opaque('AetherString');",
    "const _AetherString = koffi.opaque('AetherString');",
)
src = src.replace(
    "const AetherArray = koffi.opaque('AetherArray');",
    "const _AetherArray = koffi.opaque('AetherArray');",
)
src = src.replace(
    "const AetherMap = koffi.opaque('AetherMap');",
    "const _AetherMap = koffi.opaque('AetherMap');",
)

# 2. Substituir usos nas assinaturas das funções FFI
src = src.replace("AetherString* aether_string_", "_AetherString* aether_string_")
src = src.replace("AetherArray* aether_array_", "_AetherArray* aether_array_")
src = src.replace("AetherMap* aether_map_", "_AetherMap* aether_map_")

# 3. Corrigir casos específicos que o replace acima pode ter deixado passar
src = src.replace("_AetherString* s", "_AetherString* s")
src = src.replace("_AetherString* a, _AetherString* b", "_AetherString* a, _AetherString* b")
src = src.replace("_AetherArray* arr, size_t index", "_AetherArray* arr, size_t index")
src = src.replace("_AetherMap* map, const char* key", "_AetherMap* map, const char* key")

p.write_text(src)
print("    ✓ index.ts atualizado")
PY

echo "==> Verificando"

grep -n "_AetherString\|_AetherArray\|_AetherMap\|class AetherMap" "$FILE" | head -30

echo
echo "==> Pronto. Rode:"
echo "  ./scripts/test-all.sh typescript"
