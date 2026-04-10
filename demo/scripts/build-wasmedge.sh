#!/bin/bash
set -e

echo "Building WasmEdge demo..."

if ! command -v rustc &> /dev/null; then
    echo "Error: rustc not found. Run: nix develop"
    exit 1
fi

echo "Compiling to WebAssembly..."
cargo build --target wasm32-wasip1 --release

cp target/wasm32-wasip1/release/wasmedge-http-demo.wasm demo.wasm

echo "WASM interpreter binary: demo.wasm"

if command -v wasmedge &> /dev/null; then
    echo ""
    echo "Compiling AOT version..."
    wasmedge compile demo.wasm demo_aot.wasm
    echo "WASM AOT binary: demo_aot.wasm"
else
    echo ""
    echo "Warning: wasmedge not found, skipping AOT compilation."
    echo "Install WasmEdge to enable this step."
fi

echo ""
echo "Run (Interpreter):"
echo "  wasmedge --dir .:. demo.wasm health"
echo "Run (AOT):"
echo "  wasmedge --dir .:. demo_aot.wasm health"
echo "Benchmark all:"
echo "  ./scripts/benchmark.sh all"