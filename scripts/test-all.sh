#!/usr/bin/env bash
#
# test-all.sh — Builda aether-core e roda todos os testes dos bindings.
#
# Uso:
#   ./scripts/test-all.sh              # roda tudo
#   ./scripts/test-all.sh --no-build   # pula o build do core
#   ./scripts/test-all.sh rust python  # roda apenas bindings específicos
#
# Bindings disponíveis:
#   c rust python go ruby lua csharp java typescript
#
# Saída:
#   0  se todos os testes passarem (ou forem pulados por falta de toolchain)
#   1  se algum teste falhar

set -uo pipefail

# ============================================================
# Configuração
# ============================================================

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_DIR="$ROOT_DIR/build"
BINDINGS_DIR="$ROOT_DIR/bindings"

# Cores (desabilitadas se não for TTY)
if [ -t 1 ]; then
    C_RESET="\033[0m"
    C_BOLD="\033[1m"
    C_DIM="\033[2m"
    C_RED="\033[31m"
    C_GREEN="\033[32m"
    C_YELLOW="\033[33m"
    C_BLUE="\033[34m"
    C_CYAN="\033[36m"
else
    C_RESET=""
    C_BOLD=""
    C_DIM=""
    C_RED=""
    C_GREEN=""
    C_YELLOW=""
    C_BLUE=""
    C_CYAN=""
fi

# ============================================================
# Estado global
# ============================================================

declare -a RESULTS_NAME=()
declare -a RESULTS_STATUS=()
declare -a RESULTS_TIME=()

PASSED=0
FAILED=0
SKIPPED=0
BUILD_FAILED=0

# ============================================================
# Helpers
# ============================================================

section() {
    printf "\n${C_BOLD}${C_BLUE}==> %s${C_RESET}\n" "$*"
}

info() {
    printf "${C_DIM}    %s${C_RESET}\n" "$*"
}

ok() {
    printf "${C_GREEN}    ✓ %s${C_RESET}\n" "$*"
}

warn() {
    printf "${C_YELLOW}    ! %s${C_RESET}\n" "$*"
}

err() {
    printf "${C_RED}    ✗ %s${C_RESET}\n" "$*"
}

have() {
    command -v "$1" >/dev/null 2>&1
}

record() {
    # record <name> <status> <seconds>
    RESULTS_NAME+=("$1")
    RESULTS_STATUS+=("$2")
    RESULTS_TIME+=("$3")
    case "$2" in
        PASS) PASSED=$((PASSED + 1)) ;;
        FAIL) FAILED=$((FAILED + 1)) ;;
        SKIP) SKIPPED=$((SKIPPED + 1)) ;;
    esac
}

# Executa um comando, mede tempo, captura falha, e registra resultado.
# run_test <name> <dir> <cmd...>
run_test() {
    local name="$1"
    local dir="$2"
    shift 2

    if [ ! -d "$dir" ]; then
        warn "$name: diretório $dir não existe, pulando"
        record "$name" SKIP "0.00"
        return
    fi

    printf "    ${C_DIM}$ %s${C_RESET}\n" "$*"

    local start
    start=$(date +%s.%N)

    local log
    log="$(mktemp)"

    if ( cd "$dir" && "$@" ) >"$log" 2>&1; then
        local elapsed
        elapsed=$(awk "BEGIN { printf \"%.2f\", $(date +%s.%N) - $start }")
        ok "$name passou (${elapsed}s)"
        record "$name" PASS "$elapsed"
    else
        local elapsed
        elapsed=$(awk "BEGIN { printf \"%.2f\", $(date +%s.%N) - $start }")
        err "$name falhou (${elapsed}s)"
        echo
        printf "${C_DIM}"
        sed 's/^/        /' "$log"
        printf "${C_RESET}"
        echo
        record "$name" FAIL "$elapsed"
    fi

    rm -f "$log"
}

# ============================================================
# Parse de argumentos
# ============================================================

DO_BUILD=1
declare -a SELECTED=()

while [ $# -gt 0 ]; do
    case "$1" in
        --no-build)
            DO_BUILD=0
            shift
            ;;
        -h|--help)
            grep '^#' "$0" | sed 's/^# \?//'
            exit 0
            ;;
        *)
            SELECTED+=("$1")
            shift
            ;;
    esac
done

should_run() {
    [ ${#SELECTED[@]} -eq 0 ] && return 0
    for s in "${SELECTED[@]}"; do
        [ "$s" = "$1" ] && return 0
    done
    return 1
}

# ============================================================
# Banner
# ============================================================

printf "${C_BOLD}${C_CYAN}"
printf "╔══════════════════════════════════════════════════╗\n"
printf "║        Aether — Executando todos os testes       ║\n"
printf "╚══════════════════════════════════════════════════╝\n"
printf "${C_RESET}"

info "root:     $ROOT_DIR"
info "build:    $BUILD_DIR"
info "bindings: $BINDINGS_DIR"

# ============================================================
# 1. Build do core (C)
# ============================================================

if [ "$DO_BUILD" = "1" ]; then
    section "Build do aether-core (C)"

    if ! have cmake; then
        err "cmake não encontrado. Instale cmake e tente novamente."
        exit 1
    fi

    mkdir -p "$BUILD_DIR"

    if cmake -S "$ROOT_DIR" -B "$BUILD_DIR" -DCMAKE_BUILD_TYPE=Release >/dev/null 2>&1 \
        && cmake --build "$BUILD_DIR" -j >/dev/null 2>&1; then
        ok "libaether construída em $BUILD_DIR"
    else
        err "build do core falhou"
        cmake -S "$ROOT_DIR" -B "$BUILD_DIR" -DCMAKE_BUILD_TYPE=Release
        cmake --build "$BUILD_DIR" -j
        exit 1
    fi
else
    section "Build do aether-core (pulado por --no-build)"
fi

# Localiza a biblioteca compartilhada
AETHER_LIB_PATH=""
for candidate in \
    "$BUILD_DIR/libaether.so" \
    "$BUILD_DIR/libaether.dylib" \
    "$BUILD_DIR/aether.dll"; do
    if [ -f "$candidate" ]; then
        AETHER_LIB_PATH="$candidate"
        break
    fi
done

if [ -z "$AETHER_LIB_PATH" ]; then
    err "libaether não encontrada em $BUILD_DIR"
    exit 1
fi

export AETHER_LIB="$AETHER_LIB_PATH"
info "AETHER_LIB=$AETHER_LIB"

# Detecta diretório para LD_LIBRARY_PATH / DYLD_LIBRARY_PATH
AETHER_LIB_DIR="$(dirname "$AETHER_LIB_PATH")"
export LD_LIBRARY_PATH="$AETHER_LIB_DIR:${LD_LIBRARY_PATH:-}"
export DYLD_LIBRARY_PATH="$AETHER_LIB_DIR:${DYLD_LIBRARY_PATH:-}"

# ============================================================
# 2. C — testes nativos
# ============================================================

if should_run c; then
    section "C — testes nativos (ctest)"
    run_test "C (ctest)" "$BUILD_DIR" ctest --output-on-failure
fi

# ============================================================
# 3. Rust
# ============================================================

if should_run rust; then
    section "Rust"
    if have cargo; then
        run_test "Rust (cargo test)" "$BINDINGS_DIR/rust" cargo test --quiet
    else
        warn "cargo não encontrado, pulando Rust"
        record "Rust" SKIP "0.00"
    fi
fi

# ============================================================
# 4. Python
# ============================================================

if should_run python; then
    section "Python"
    if have python3; then
        run_test "Python (unittest)" "$BINDINGS_DIR/python" \
            python3 -m unittest discover tests -v
    elif have python; then
        run_test "Python (unittest)" "$BINDINGS_DIR/python" \
            python -m unittest discover tests -v
    else
        warn "python não encontrado, pulando Python"
        record "Python" SKIP "0.00"
    fi
fi

# ============================================================
# 5. Go
# ============================================================

if should_run go; then
    section "Go"
    if have go; then
        run_test "Go (go test)" "$BINDINGS_DIR/go" \
            env CGO_LDFLAGS="-L$AETHER_LIB_DIR -laether" \
            go test ./...
    else
        warn "go não encontrado, pulando Go"
        record "Go" SKIP "0.00"
    fi
fi

# ============================================================
# 6. Ruby
# ============================================================

if should_run ruby; then
    section "Ruby"
    if have ruby; then
        run_test "Ruby (aether_test.rb)" "$BINDINGS_DIR/ruby" \
            ruby aether_test.rb
    else
        warn "ruby não encontrado, pulando Ruby"
        record "Ruby" SKIP "0.00"
    fi
fi

# ============================================================
# 7. Lua
# ============================================================

if should_run lua; then
    section "Lua"
    if have luajit; then
        run_test "Lua (luajit)" "$BINDINGS_DIR/lua" \
            luajit aether_test.lua
    elif have lua; then
        warn "luajit não encontrado, tentando lua (precisa de FFI, pode falhar)"
        run_test "Lua (lua)" "$BINDINGS_DIR/lua" \
            lua aether_test.lua
    else
        warn "lua/luajit não encontrado, pulando Lua"
        record "Lua" SKIP "0.00"
    fi
fi

# ============================================================
# 8. C#
# ============================================================

if should_run csharp; then
    section "C#"
    if have dotnet; then
        if [ -d "$BINDINGS_DIR/csharp" ] && [ -f "$BINDINGS_DIR/csharp/Aether.cs" ]; then
            # Cria projeto temporário de teste se não existir
            if [ ! -f "$BINDINGS_DIR/csharp/test/test.csproj" ]; then
                mkdir -p "$BINDINGS_DIR/csharp/test"
                ( cd "$BINDINGS_DIR/csharp/test" && \
                  dotnet new console --force >/dev/null 2>&1 && \
                  cp ../Aether.cs . && \
                  cat > Program.cs <<'CS'
using System;
using Aether;

class Program {
    static void Main() {
        if (Aether.Aether.Version() != "0.1.0") throw new Exception("version");
        using var s = new Aether.AetherString("hello");
        if (s.ToString() != "hello") throw new Exception("string");
        if (s.Length != 5) throw new Exception("len");
        using var arr = new Aether.IntArray();
        for (int i = 0; i < 100; i++) arr.Push(i);
        if (arr.Length != 100) throw new Exception("array len");
        for (int i = 0; i < 100; i++) if (arr.Get(i) != i) throw new Exception("array get");
        using var m = new Aether.AetherMap();
        m.Put("one", 1);
        m.Put("two", 2);
        if (m.Length != 2) throw new Exception("map len");
        if (!m.Has("one")) throw new Exception("map has");
        Console.WriteLine("All C# tests passed");
    }
}
CS
                ) >/dev/null 2>&1
            fi
            run_test "C# (dotnet run)" "$BINDINGS_DIR/csharp/test" \
                dotnet run --nologo -v quiet
        else
            warn "bindings/csharp/Aether.cs não encontrado, pulando C#"
            record "C#" SKIP "0.00"
        fi
    else
        warn "dotnet não encontrado, pulando C#"
        record "C#" SKIP "0.00"
    fi
fi

# ============================================================
# 9. Java
# ============================================================

if should_run java; then
    section "Java"
    if have mvn && have java; then
        run_test "Java (mvn test)" "$BINDINGS_DIR/java" \
            mvn -q -B test
    else
        warn "mvn/java não encontrado, pulando Java"
        record "Java" SKIP "0.00"
    fi
fi

# ============================================================
# 10. TypeScript / Node
# ============================================================

if should_run typescript; then
    section "TypeScript / Node"
    if have npm && have node; then
        # Instala dependências se ainda não existirem
        if [ ! -d "$BINDINGS_DIR/typescript/node_modules" ]; then
            info "instalando dependências npm (primeira vez)"
            ( cd "$BINDINGS_DIR/typescript" && npm install --silent >/dev/null 2>&1 ) \
                || warn "npm install falhou"
        fi
        run_test "TypeScript (npm test)" "$BINDINGS_DIR/typescript" \
            npm test --silent
    else
        warn "npm/node não encontrado, pulando TypeScript"
        record "TypeScript" SKIP "0.00"
    fi
fi

# ============================================================
# Resumo final
# ============================================================

printf "\n${C_BOLD}${C_CYAN}"
printf "╔══════════════════════════════════════════════════╗\n"
printf "║                   Resumo                         ║\n"
printf "╚══════════════════════════════════════════════════╝\n"
printf "${C_RESET}\n"

printf "${C_BOLD}%-14s %-8s %s${C_RESET}\n" "BINDING" "STATUS" "TEMPO"
printf "${C_DIM}%-14s %-8s %s${C_RESET}\n" "-------" "------" "-----"

for i in "${!RESULTS_NAME[@]}"; do
    name="${RESULTS_NAME[$i]}"
    status="${RESULTS_STATUS[$i]}"
    time="${RESULTS_TIME[$i]}"

    case "$status" in
        PASS) color="$C_GREEN";  symbol="✓" ;;
        FAIL) color="$C_RED";    symbol="✗" ;;
        SKIP) color="$C_YELLOW"; symbol="!" ;;
        *)    color="$C_RESET";  symbol="?" ;;
    esac

    printf "%-14s ${color}%-8s${C_RESET} %ss\n" "$name" "$status $symbol" "$time"
done

echo
printf "${C_BOLD}Total:${C_RESET} "
printf "${C_GREEN}%d passou${C_RESET}, " "$PASSED"
printf "${C_RED}%d falhou${C_RESET}, " "$FAILED"
printf "${C_YELLOW}%d pulado${C_RESET}\n" "$SKIPPED"

echo

if [ "$FAILED" -gt 0 ]; then
    printf "${C_RED}${C_BOLD}Alguns testes falharam.${C_RESET}\n"
    exit 1
fi

if [ "$PASSED" -eq 0 ] && [ "$SKIPPED" -gt 0 ]; then
    printf "${C_YELLOW}${C_BOLD}Nenhum teste foi executado (faltam toolchains).${C_RESET}\n"
    exit 0
fi

printf "${C_GREEN}${C_BOLD}Todos os testes passaram.${C_RESET}\n"
exit 0
