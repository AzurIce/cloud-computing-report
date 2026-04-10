use serde::{Deserialize, Serialize};
use std::io::{self, BufRead, Write};
use std::time::Instant;

#[derive(Serialize)]
struct HealthResponse {
    status: String,
    runtime: String,
}

#[derive(Serialize)]
struct ComputeResponse {
    runtime: String,
    n: u64,
    result: u64,
    compute_ns: u128,
}

#[derive(Serialize)]
struct SortResponse {
    runtime: String,
    n: usize,
    compute_ns: u128,
}

#[derive(Deserialize)]
struct ComputeRequest {
    n: u64,
}

fn fibonacci(n: u64) -> u64 {
    let mut a = 0u64;
    let mut b = 1u64;
    for _ in 0..n {
        let temp = a.wrapping_add(b);
        a = b;
        b = temp;
    }
    a
}

fn random_sort(n: usize) -> Vec<u64> {
    let mut data: Vec<u64> = (0..n as u64)
        .map(|i| (i * 1103515245 + 12345) % (1 << 31))
        .collect();
    data.sort();
    data
}

fn json_parse(n: usize) -> Vec<serde_json::Value> {
    let mut results = Vec::with_capacity(n);
    for i in 0..n {
        let s = format!(
            r#"{{"id":{},"name":"user_{}","active":true,"score":{}}}"#,
            i,
            i,
            i * 7 % 100
        );
        if let Ok(v) = serde_json::from_str::<serde_json::Value>(&s) {
            results.push(v);
        }
    }
    results
}

fn io_heavy(n: usize) -> String {
    let mut buf = Vec::with_capacity(n * 128);
    for i in 0..n {
        let line = format!(
            "log line {}: request_id={:08x} status=200 latency={}us\n",
            i,
            i * 0x9e3779b9,
            i % 5000
        );
        buf.extend_from_slice(line.as_bytes());
    }
    // measure the formatting/output work
    format!("processed {} lines, {} bytes", n, buf.len())
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let runtime = if cfg!(target_arch = "wasm32") {
        "WasmEdge"
    } else {
        "Native"
    };

    match args.get(1).map(|s| s.as_str()) {
        Some("health") => {
            println!(
                "{}",
                serde_json::to_string(&HealthResponse {
                    status: "ok".to_string(),
                    runtime: runtime.to_string(),
                })
                .unwrap()
            );
        }
        Some("compute") => {
            let stdin = io::stdin();
            let mut input = String::new();
            stdin.lock().read_line(&mut input).unwrap();
            let req: ComputeRequest = serde_json::from_str(input.trim()).unwrap();
            let t = Instant::now();
            let result = fibonacci(req.n);
            let elapsed = t.elapsed().as_nanos();
            println!(
                "{}",
                serde_json::to_string(&ComputeResponse {
                    runtime: runtime.to_string(),
                    n: req.n,
                    result,
                    compute_ns: elapsed,
                })
                .unwrap()
            );
        }
        Some("sort") => {
            let n: usize = args.get(2).and_then(|s| s.parse().ok()).unwrap_or(100000);
            let t = Instant::now();
            random_sort(n);
            let elapsed = t.elapsed().as_nanos();
            println!(
                "{}",
                serde_json::to_string(&SortResponse {
                    runtime: runtime.to_string(),
                    n,
                    compute_ns: elapsed,
                })
                .unwrap()
            );
        }
        Some("json") => {
            let n: usize = args.get(2).and_then(|s| s.parse().ok()).unwrap_or(10000);
            let t = Instant::now();
            let results = json_parse(n);
            let elapsed = t.elapsed().as_nanos();
            println!(
                "{}",
                serde_json::to_string(&serde_json::json!({
                    "runtime": runtime,
                    "parsed": results.len(),
                    "compute_ns": elapsed,
                }))
                .unwrap()
            );
        }
        Some("io") => {
            let n: usize = args.get(2).and_then(|s| s.parse().ok()).unwrap_or(10000);
            let t = Instant::now();
            let result = io_heavy(n);
            let elapsed = t.elapsed().as_nanos();
            println!(
                "{}",
                serde_json::to_string(&serde_json::json!({
                    "runtime": runtime,
                    "result": result,
                    "compute_ns": elapsed,
                }))
                .unwrap()
            );
        }
        Some("bench") => {
            eprintln!("=== Cold Start (no-op) ===");
            eprintln!("  Run: time demo health");
            eprintln!();

            eprintln!("=== Compute Benchmarks ===");
            let tasks: Vec<(&str, u64)> = vec![("fib(30)", 30), ("fib(35)", 35), ("fib(40)", 40)];
            for (label, n) in &tasks {
                let t = Instant::now();
                let r = fibonacci(*n);
                let ns = t.elapsed().as_nanos();
                eprintln!("  {} = {} in {}ns", label, r, ns);
            }

            eprintln!();
            eprintln!("=== Sort 100K integers ===");
            let t = Instant::now();
            random_sort(100_000);
            let ns = t.elapsed().as_nanos();
            eprintln!("  sort 100K in {}ns", ns);

            eprintln!();
            eprintln!("=== JSON parse 10K objects ===");
            let t = Instant::now();
            let results = json_parse(10_000);
            let ns = t.elapsed().as_nanos();
            eprintln!("  parsed {} objects in {}ns", results.len(), ns);

            eprintln!();
            eprintln!("=== IO simulate 10K lines ===");
            let t = Instant::now();
            let result = io_heavy(10_000);
            let ns = t.elapsed().as_nanos();
            eprintln!("  {} in {}ns", result, ns);

            let stdout = io::stdout();
            let mut out = stdout.lock();
            writeln!(out, "{}", runtime).unwrap();
        }
        _ => {
            eprintln!("Usage: demo <command>");
            eprintln!();
            eprintln!("Cold start test (no computation):");
            eprintln!("  health    - Print OK + runtime");
            eprintln!();
            eprintln!("Compute speed tests:");
            eprintln!("  compute   - Fibonacci (JSON from stdin: {{\"n\":42}})");
            eprintln!("  sort [N]  - Sort N random integers (default 100K)");
            eprintln!("  json [N]  - Parse N JSON objects (default 10K)");
            eprintln!("  io [N]    - Format N log lines (default 10K)");
            eprintln!("  bench     - Run all benchmarks");
            eprintln!();
            eprintln!("Cold start comparison:");
            eprintln!("  time wasmedge --dir .:. demo.wasm health");
            eprintln!("  time docker run --rm wasmedge-demo health");
            eprintln!();
            eprintln!("Compute comparison:");
            eprintln!("  echo '{{\"n\":42}}' | wasmedge --dir .:. demo.wasm compute");
            eprintln!("  echo '{{\"n\":42}}' | docker run --rm -i wasmedge-demo compute");
            eprintln!("  wasmedge --dir .:. demo.wasm sort 100000");
            eprintln!("  docker run --rm wasmedge-demo sort 100000");
        }
    }
}
