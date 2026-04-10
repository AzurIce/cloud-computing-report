#!/bin/bash

RESULTS_DIR="./results"
mkdir -p "$RESULTS_DIR"

GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
RED='\033[0;31m'
NC='\033[0m'

RUNS=5

log()  { echo -e "$1"; }
info() { echo -e "${CYAN}$1${NC}"; }
ok()   { echo -e "${GREEN}$1${NC}"; }
warn() { echo -e "${YELLOW}$1${NC}"; }

# Reliable millisecond timer using python3 (works on macOS and Linux)
now_ms() {
    python3 -c "import time; print(int(time.monotonic()*1000))"
}

# Measure peak RSS (KB) of a command using /usr/bin/time
# Returns 0 on failure
measure_mem_kb() {
    local output
    if [[ "$(uname)" == "Darwin" ]]; then
        # macOS: /usr/bin/time -l, peak RSS is in bytes
        output=$( { /usr/bin/time -l "$@" > /dev/null; } 2>&1 )
        echo "$output" | awk '/maximum resident set size/ { printf "%.0f", $1/1024; exit }'
    else
        # Linux: /usr/bin/time -v, Maximum resident set size in KB
        output=$( { /usr/bin/time -v "$@" > /dev/null; } 2>&1 )
        echo "$output" | awk '/Maximum resident set size/ { print $NF; exit }'
    fi
}

# Run a command N times, print each result, return average ms
measure_cold_start() {
    local label="$1"; shift
    local total=0
    for i in $(seq 1 $RUNS); do
        local t0 t1 ms
        t0=$(now_ms)
        "$@" > /dev/null 2>&1
        t1=$(now_ms)
        ms=$(( t1 - t0 ))
        total=$(( total + ms ))
        printf "    Run %d: %dms\n" "$i" "$ms"
    done
    echo $(( total / RUNS ))
}

# ── WasmEdge Interpreter ──────────────────────────────────────────────────────

test_wasmedge_interp() {
    info "\n[WasmEdge Interpreter] Cold Start (${RUNS} runs)"
    local avg
    avg=$(measure_cold_start "interp" wasmedge --dir .:. demo.wasm health)
    echo "$avg" > "$RESULTS_DIR/interp_startup_ms.txt"
    ok "  Avg: ${avg}ms"

    info "\n[WasmEdge Interpreter] Compute — fib(42)"
    echo '{"n":42}' | wasmedge --dir .:. demo.wasm compute | python3 -m json.tool

    info "\n[WasmEdge Interpreter] Benchmark"
    wasmedge --dir .:. demo.wasm bench 2>&1 | grep -v '^$'

    info "\n[WasmEdge Interpreter] Peak Memory"
    local mem
    mem=$(measure_mem_kb wasmedge --dir .:. demo.wasm health)
    echo "${mem:-0}" > "$RESULTS_DIR/interp_memory_kb.txt"
    ok "  Peak RSS: ${mem:-N/A} KB"

    info "\n[WasmEdge Interpreter] WASM Size"
    local size
    size=$(stat -f%z demo.wasm 2>/dev/null || stat -c%s demo.wasm 2>/dev/null)
    echo "$size" > "$RESULTS_DIR/interp_size_bytes.txt"
    ok "  WASM binary: $(( size / 1024 )) KB"
}

# ── WasmEdge AOT ─────────────────────────────────────────────────────────────

test_wasmedge_aot() {
    if [ ! -f demo_aot.wasm ]; then
        info "\n[WasmEdge AOT] Compiling AOT binary..."
        wasmedge compile demo.wasm demo_aot.wasm
    fi

    info "\n[WasmEdge AOT] Cold Start (${RUNS} runs)"
    local avg
    avg=$(measure_cold_start "aot" wasmedge --dir .:. demo_aot.wasm health)
    echo "$avg" > "$RESULTS_DIR/aot_startup_ms.txt"
    ok "  Avg: ${avg}ms"

    info "\n[WasmEdge AOT] Compute — fib(42)"
    echo '{"n":42}' | wasmedge --dir .:. demo_aot.wasm compute | python3 -m json.tool

    info "\n[WasmEdge AOT] Benchmark"
    wasmedge --dir .:. demo_aot.wasm bench 2>&1 | grep -v '^$'

    info "\n[WasmEdge AOT] Peak Memory"
    local mem
    mem=$(measure_mem_kb wasmedge --dir .:. demo_aot.wasm health)
    echo "${mem:-0}" > "$RESULTS_DIR/aot_memory_kb.txt"
    ok "  Peak RSS: ${mem:-N/A} KB"

    info "\n[WasmEdge AOT] AOT Size"
    local size
    size=$(stat -f%z demo_aot.wasm 2>/dev/null || stat -c%s demo_aot.wasm 2>/dev/null)
    echo "$size" > "$RESULTS_DIR/aot_size_bytes.txt"
    ok "  AOT binary: $(( size / 1024 )) KB"
}

# ── Docker Native ─────────────────────────────────────────────────────────────

test_docker() {
    if ! docker info > /dev/null 2>&1; then
        warn "\n[Docker] Docker not available, skipping."
        echo "N/A" > "$RESULTS_DIR/docker_startup_ms.txt"
        echo "N/A" > "$RESULTS_DIR/docker_memory.txt"
        echo "N/A" > "$RESULTS_DIR/docker_size.txt"
        return
    fi

    info "\n[Docker Native] Cold Start (${RUNS} runs)"
    local avg
    avg=$(measure_cold_start "docker" docker run --rm wasmedge-demo:latest health)
    echo "$avg" > "$RESULTS_DIR/docker_startup_ms.txt"
    ok "  Avg: ${avg}ms"

    info "\n[Docker Native] Compute — fib(42)"
    echo '{"n":42}' | docker run --rm -i wasmedge-demo:latest compute | python3 -m json.tool

    info "\n[Docker Native] Benchmark"
    docker run --rm wasmedge-demo:latest bench 2>&1 | grep -v '^$'

    info "\n[Docker Native] Peak Memory"
    # Run with a sleep so the container stays alive long enough for stats
    local cid
    cid=$(docker run -d wasmedge-demo:latest sh -c 'sleep 3' 2>/dev/null)
    if [ -n "$cid" ]; then
        sleep 1
        local mem
        mem=$(docker stats --no-stream --format "{{.MemUsage}}" "$cid" 2>/dev/null || echo "N/A")
        docker stop "$cid" > /dev/null 2>&1
        docker rm "$cid" > /dev/null 2>&1
        echo "$mem" > "$RESULTS_DIR/docker_memory.txt"
        ok "  Memory: ${mem}"
    else
        echo "N/A" > "$RESULTS_DIR/docker_memory.txt"
        warn "  Could not start container for memory measurement"
    fi

    info "\n[Docker Native] Image Size"
    local docker_size
    docker_size=$(docker images wasmedge-demo:latest --format "{{.Size}}" 2>/dev/null || echo "N/A")
    echo "$docker_size" > "$RESULTS_DIR/docker_size.txt"
    ok "  Image: ${docker_size}"
}

# ── Summary ───────────────────────────────────────────────────────────────────

generate_report() {
    local interp_start aot_start dk_start
    local interp_mem aot_mem dk_mem
    local interp_size aot_size dk_size

    interp_start=$(cat "$RESULTS_DIR/interp_startup_ms.txt" 2>/dev/null || echo "?")
    aot_start=$(cat    "$RESULTS_DIR/aot_startup_ms.txt"    2>/dev/null || echo "?")
    dk_start=$(cat     "$RESULTS_DIR/docker_startup_ms.txt" 2>/dev/null || echo "?")

    interp_mem=$(cat "$RESULTS_DIR/interp_memory_kb.txt" 2>/dev/null || echo "?")
    aot_mem=$(cat    "$RESULTS_DIR/aot_memory_kb.txt"    2>/dev/null || echo "?")
    dk_mem=$(cat     "$RESULTS_DIR/docker_memory.txt"    2>/dev/null || echo "?")

    local raw_interp_size raw_aot_size
    raw_interp_size=$(cat "$RESULTS_DIR/interp_size_bytes.txt" 2>/dev/null || echo "0")
    raw_aot_size=$(cat    "$RESULTS_DIR/aot_size_bytes.txt"    2>/dev/null || echo "0")
    dk_size=$(cat         "$RESULTS_DIR/docker_size.txt"       2>/dev/null || echo "?")

    interp_size="${raw_interp_size} B ($(( raw_interp_size / 1024 )) KB)"
    aot_size="${raw_aot_size} B ($(( raw_aot_size / 1024 )) KB)"

    echo ""
    echo -e "${CYAN}══════════════════════════════════════════════════════════${NC}"
    echo -e "${CYAN}  Benchmark Summary                                        ${NC}"
    echo -e "${CYAN}══════════════════════════════════════════════════════════${NC}"
    echo ""
    printf "  %-22s  %-18s  %-18s  %-18s\n" "Metric" "WasmEdge Interp" "WasmEdge AOT" "Docker Native"
    printf "  %-22s  %-18s  %-18s  %-18s\n" "──────────────────────" "──────────────────" "──────────────────" "──────────────────"
    printf "  %-22s  %-18s  %-18s  %-18s\n" "Cold Start (avg ${RUNS}x)" "${interp_start}ms" "${aot_start}ms" "${dk_start}ms"
    printf "  %-22s  %-18s  %-18s  %-18s\n" "Peak Memory" "${interp_mem} KB" "${aot_mem} KB" "${dk_mem}"
    printf "  %-22s  %-18s  %-18s  %-18s\n" "Artifact Size" "$(( raw_interp_size / 1024 )) KB" "$(( raw_aot_size / 1024 )) KB" "${dk_size}"
    echo ""

    # Save JSON
    cat > "$RESULTS_DIR/benchmark.json" <<EOF
{
  "wasmedge_interpreter": {
    "cold_start_avg_ms": ${interp_start},
    "peak_memory_kb": ${interp_mem},
    "wasm_size_bytes": ${raw_interp_size}
  },
  "wasmedge_aot": {
    "cold_start_avg_ms": ${aot_start},
    "peak_memory_kb": ${aot_mem},
    "wasm_size_bytes": ${raw_aot_size}
  },
  "docker_native": {
    "cold_start_avg_ms": "${dk_start}",
    "memory_usage": "${dk_mem}",
    "image_size": "${dk_size}"
  }
}
EOF
    ok "  Results saved to $RESULTS_DIR/benchmark.json"
}

# ── Entry point ───────────────────────────────────────────────────────────────

main() {
    case "${1:-}" in
        interp) test_wasmedge_interp ;;
        aot)    test_wasmedge_aot ;;
        docker) test_docker ;;
        all)
            test_wasmedge_interp
            test_wasmedge_aot
            test_docker
            generate_report
            ;;
        report) generate_report ;;
        *)
            echo "Usage: $0 {interp|aot|docker|all|report}"
            echo ""
            echo "  interp  — WasmEdge interpreter only"
            echo "  aot     — WasmEdge AOT only"
            echo "  docker  — Docker native only"
            echo "  all     — Run all three + print summary table"
            echo "  report  — Re-print summary from saved results"
            exit 1
            ;;
    esac
}

main "$@"
