#!/usr/bin/env python3
"""WasmEdge vs Docker benchmark — cold start, memory, compute."""

import json
import os
import platform
import re
import subprocess
import sys
import time
from pathlib import Path

RUNS = 5
RESULTS_DIR = Path("./results")
RESULTS_DIR.mkdir(exist_ok=True)

IS_MAC = platform.system() == "Darwin"

# ── ANSI colours ──────────────────────────────────────────────────────────────
G = "\033[0;32m"; B = "\033[0;34m"; Y = "\033[1;33m"
C = "\033[0;36m"; R = "\033[0;31m"; NC = "\033[0m"

def green(s):  return f"{G}{s}{NC}"
def blue(s):   return f"{B}{s}{NC}"
def yellow(s): return f"{Y}{s}{NC}"
def cyan(s):   return f"{C}{s}{NC}"

# ── Helpers ───────────────────────────────────────────────────────────────────

def measure_cold_start(cmd: list[str], color_fn=green) -> int:
    """Run cmd RUNS times, print each latency, return average ms."""
    total = 0
    for i in range(1, RUNS + 1):
        t0 = time.monotonic()
        subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        ms = int((time.monotonic() - t0) * 1000)
        total += ms
        print(f"    Run {i}: {ms}ms")
    avg = total // RUNS
    print(color_fn(f"  Avg: {avg}ms"))
    return avg


def run_compute(cmd_prefix: list[str]) -> dict:
    """Run fib/sort/json benchmarks, return ns values."""
    results = {}

    r = subprocess.run(cmd_prefix + ["compute"], input=b'{"n":42}',
                       stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    try:
        raw = r.stdout.strip() or r.stderr.strip()
        d = json.loads(raw)
        results["fib42_ns"] = d.get("compute_ns", None)
        if results["fib42_ns"] is None:
            print(f"    [debug] compute JSON has no compute_ns: {d}")
    except Exception:
        print(f"    [debug] compute stdout: {r.stdout!r}")
        print(f"    [debug] compute stderr: {r.stderr!r}")
        results["fib42_ns"] = None

    # Use large N so computation time exceeds WASI clock resolution in AOT mode
    r = subprocess.run(cmd_prefix + ["compute"], input=b'{"n":10000000}',
                       stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    try:
        raw = r.stdout.strip() or r.stderr.strip()
        d = json.loads(raw)
        results["fib10m_ns"] = d.get("compute_ns", None)
    except Exception:
        results["fib10m_ns"] = None

    r = subprocess.run(cmd_prefix + ["sort", "100000"],
                       stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    try:
        raw = r.stdout.strip() or r.stderr.strip()
        d = json.loads(raw)
        results["sort100k_ns"] = d.get("compute_ns", None)
    except Exception:
        results["sort100k_ns"] = None

    r = subprocess.run(cmd_prefix + ["json", "10000"],
                       stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    try:
        raw = r.stdout.strip() or r.stderr.strip()
        d = json.loads(raw)
        results["json10k_ns"] = d.get("compute_ns", None)
    except Exception:
        results["json10k_ns"] = None

    return results


def fmt_ns(ns) -> str:
    if ns is None:
        return "N/A"
    ns = int(ns)
    if ns == 0:
        return "<1ns"
    if ns < 1_000:
        return f"{ns}ns"
    if ns < 1_000_000:
        return f"{ns/1000:.1f}µs"
    return f"{ns/1_000_000:.1f}ms"

def measure_peak_mem_kb(cmd: list[str]) -> int:
    """Return peak RSS in KB using /usr/bin/time."""
    time_cmd = ["/usr/bin/time"]
    if IS_MAC:
        time_cmd += ["-l"]
    else:
        time_cmd += ["-v"]
    result = subprocess.run(
        time_cmd + cmd,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.PIPE,
        text=True,
    )
    stderr = result.stderr
    if IS_MAC:
        # "NNNN  maximum resident set size" (bytes on macOS)
        m = re.search(r"(\d+)\s+maximum resident set size", stderr)
        return int(m.group(1)) // 1024 if m else 0
    else:
        # "Maximum resident set size (kbytes): NNNN"
        m = re.search(r"Maximum resident set size \(kbytes\):\s*(\d+)", stderr)
        return int(m.group(1)) if m else 0

def file_size_kb(path: str) -> tuple[int, int]:
    """Return (bytes, kb)."""
    b = Path(path).stat().st_size
    return b, b // 1024

def docker_available() -> bool:
    r = subprocess.run(["docker", "info"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    return r.returncode == 0

# ── Test suites ───────────────────────────────────────────────────────────────

def test_interp() -> dict:
    prefix = ["wasmedge", "--dir", ".:.", "demo.wasm"]

    print(cyan("\n[WasmEdge Interpreter] Cold Start"))
    avg = measure_cold_start(prefix + ["health"], green)

    print(cyan("\n[WasmEdge Interpreter] Compute"))
    compute = run_compute(prefix)
    print(f"    fib(42):      {fmt_ns(compute['fib42_ns'])}")
    print(f"    fib(10M):    {fmt_ns(compute['fib10m_ns'])}")
    print(f"    sort 100K:    {fmt_ns(compute['sort100k_ns'])}")
    print(f"    json 10K:     {fmt_ns(compute['json10k_ns'])}")

    print(cyan("\n[WasmEdge Interpreter] Peak Memory"))
    mem_kb = measure_peak_mem_kb(prefix + ["health"])
    print(green(f"  Peak RSS: {mem_kb} KB"))

    print(cyan("\n[WasmEdge Interpreter] WASM Size"))
    size_b, size_kb = file_size_kb("demo.wasm")
    print(green(f"  {size_b} bytes ({size_kb} KB)"))

    return {"cold_start_avg_ms": avg, "peak_memory_kb": mem_kb,
            "size_bytes": size_b, "size_kb": size_kb, **compute}

def test_aot() -> dict:
    if not Path("demo_aot.wasm").exists():
        print(cyan("\n[WasmEdge AOT] Compiling AOT binary..."))
        subprocess.run(["wasmedge","compile","demo.wasm","demo_aot.wasm"], check=True)

    prefix = ["wasmedge", "--dir", ".:.", "demo_aot.wasm"]

    print(cyan("\n[WasmEdge AOT] Cold Start"))
    avg = measure_cold_start(prefix + ["health"], blue)

    print(cyan("\n[WasmEdge AOT] Compute"))
    compute = run_compute(prefix)
    print(f"    fib(42):      {fmt_ns(compute['fib42_ns'])}")
    print(f"    fib(10M):    {fmt_ns(compute['fib10m_ns'])}")
    print(f"    sort 100K:    {fmt_ns(compute['sort100k_ns'])}")
    print(f"    json 10K:     {fmt_ns(compute['json10k_ns'])}")

    print(cyan("\n[WasmEdge AOT] Peak Memory"))
    mem_kb = measure_peak_mem_kb(prefix + ["health"])
    print(blue(f"  Peak RSS: {mem_kb} KB"))

    print(cyan("\n[WasmEdge AOT] AOT Size"))
    size_b, size_kb = file_size_kb("demo_aot.wasm")
    print(blue(f"  {size_b} bytes ({size_kb} KB)"))

    return {"cold_start_avg_ms": avg, "peak_memory_kb": mem_kb,
            "size_bytes": size_b, "size_kb": size_kb, **compute}

def test_docker() -> dict:
    if not docker_available():
        print(yellow("\n[Docker] Not available, skipping."))
        return {"cold_start_avg_ms": "N/A", "peak_memory": "N/A", "image_size": "N/A",
                "fib42_ns": 0, "sort100k_ns": 0, "json10k_ns": 0}

    prefix = ["docker", "run", "--rm", "wasmedge-demo:latest"]

    print(cyan("\n[Docker Native] Cold Start"))
    avg = measure_cold_start(prefix + ["health"], yellow)

    print(cyan("\n[Docker Native] Compute"))
    compute = run_compute(["docker", "run", "--rm", "-i", "wasmedge-demo:latest"])
    print(f"    fib(42):      {fmt_ns(compute['fib42_ns'])}")
    print(f"    fib(10M):    {fmt_ns(compute['fib10m_ns'])}")
    print(f"    sort 100K:    {fmt_ns(compute['sort100k_ns'])}")
    print(f"    json 10K:     {fmt_ns(compute['json10k_ns'])}")

    print(cyan("\n[Docker Native] Peak Memory"))
    mem_str = "N/A"
    mem_kb_docker = 0
    # Run a heavy task so the container stays alive long enough to sample
    # docker stats reports cgroup memory — includes the full container overhead
    cid_r = subprocess.run(
        ["docker", "run", "-d", "wasmedge-demo:latest", "sort", "50000000"],
        capture_output=True, text=True,
    )
    cid = cid_r.stdout.strip()
    if cid:
        time.sleep(0.5)
        stats_r = subprocess.run(
            ["docker", "stats", "--no-stream", "--format", "{{.MemUsage}}", cid],
            capture_output=True, text=True,
        )
        mem_str = stats_r.stdout.strip() or "N/A"
        # Also parse KB for the summary table
        m = re.match(r"([\d.]+)\s*(\w+)", mem_str)
        if m:
            val, unit = float(m.group(1)), m.group(2).upper()
            factors = {"B": 1/1024, "KIB": 1, "KB": 1, "MIB": 1024, "MB": 1024, "GIB": 1024*1024}
            mem_kb_docker = int(val * factors.get(unit, 1))
        subprocess.run(["docker", "stop", cid], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        subprocess.run(["docker", "rm",   cid], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print(yellow(f"  Memory: {mem_str}"))

    print(cyan("\n[Docker Native] Image Size"))
    img_r = subprocess.run(
        ["docker", "images", "wasmedge-demo:latest", "--format", "{{.Size}}"],
        capture_output=True, text=True,
    )
    img_size = img_r.stdout.strip() or "N/A"
    print(yellow(f"  Image: {img_size}"))

    return {"cold_start_avg_ms": avg, "peak_memory": mem_str, "peak_memory_kb": mem_kb_docker, "image_size": img_size, **compute}

# ── Summary table ─────────────────────────────────────────────────────────────

def print_summary(interp: dict, aot: dict, docker: dict):
    W = 22
    def col(v): return str(v).ljust(W)
    sep = "─" * W

    print()
    print(cyan("═" * (W * 3 + 14)))
    print(cyan("  Benchmark Summary"))
    print(cyan("═" * (W * 3 + 14)))
    print()
    print(f"  {'Metric':<{W}}  {col('WasmEdge Interp')}  {col('WasmEdge AOT')}  {col('Docker Native')}")
    print(f"  {sep}  {sep}  {sep}  {sep}")

    def row(label, a, b, c):
        print(f"  {label:<{W}}  {col(a)}  {col(b)}  {col(c)}")

    dk_start = docker['cold_start_avg_ms']
    row("Cold Start (avg 5x)",
        f"{interp['cold_start_avg_ms']}ms",
        f"{aot['cold_start_avg_ms']}ms",
        f"{dk_start}ms" if dk_start != "N/A" else "N/A")
    row("Peak Memory",
        f"{interp['peak_memory_kb']} KB",
        f"{aot['peak_memory_kb']} KB",
        f"{docker['peak_memory_kb']} KB" if docker.get('peak_memory_kb') else docker.get('peak_memory', 'N/A'))
    row("Artifact Size",
        f"{interp['size_kb']} KB",
        f"{aot['size_kb']} KB",
        docker.get('image_size', 'N/A'))

    print(f"  {sep}  {sep}  {sep}  {sep}")

    row("fib(42)",
        fmt_ns(interp.get('fib42_ns')),
        fmt_ns(aot.get('fib42_ns')),
        fmt_ns(docker.get('fib42_ns')))
    row("fib(10M)",
        fmt_ns(interp.get('fib10m_ns')),
        fmt_ns(aot.get('fib10m_ns')),
        fmt_ns(docker.get('fib10m_ns')))
    row("sort 100K ints",
        fmt_ns(interp.get('sort100k_ns')),
        fmt_ns(aot.get('sort100k_ns')),
        fmt_ns(docker.get('sort100k_ns')))
    row("json parse 10K",
        fmt_ns(interp.get('json10k_ns')),
        fmt_ns(aot.get('json10k_ns')),
        fmt_ns(docker.get('json10k_ns')))
    print()

    result = {"wasmedge_interpreter": interp, "wasmedge_aot": aot, "docker_native": docker}
    out = RESULTS_DIR / "benchmark.json"
    out.write_text(json.dumps(result, indent=2))
    print(green(f"  Results saved to {out}"))

# ── Entry point ───────────────────────────────────────────────────────────────

USAGE = """\
Usage: python3 benchmark.py {interp|aot|docker|all}

  interp  — WasmEdge interpreter
  aot     — WasmEdge AOT
  docker  — Docker native
  all     — All three + summary table
"""

def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "interp":
        test_interp()
    elif cmd == "aot":
        test_aot()
    elif cmd == "docker":
        test_docker()
    elif cmd == "all":
        interp = test_interp()
        aot    = test_aot()
        docker = test_docker()
        print_summary(interp, aot, docker)
    else:
        print(USAGE); sys.exit(1)

if __name__ == "__main__":
    main()
