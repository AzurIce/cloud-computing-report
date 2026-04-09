// Individual Review: WasmEdge — A Lightweight WebAssembly Runtime for Serverless FaaS
// Author: [你的姓名]

#set page(paper: "us-letter", columns: 2, margin: (x: 0.75in, y: 0.75in))
#set text(size: 10pt)
#set par(justify: true)
#show heading.where(level: 1): set text(size: 14pt)
#show heading.where(level: 2): set text(size: 11pt)
#show figure: set text(size: 9pt)

= Review: WasmEdge — A Lightweight WebAssembly Runtime for Cloud-Native and Edge Computing

#text(style: "italic")[Reviewed project: WasmEdge/WasmEdge @wasmedge. \
Key reference paper: Long et al., "A Lightweight Design for Serverless Function as a Service," IEEE Software, 2021 @long2021.]

== Introduction

WasmEdge is an open-source, high-performance WebAssembly (Wasm) runtime optimised for cloud-native and edge computing. Originally developed by Second State Inc. as SSVM (Second State Virtual Machine), it was renamed and accepted into the CNCF as a sandbox project in April 2021 --- the first official WebAssembly runtime in CNCF @wasmedge. It addresses a central problem in serverless computing: existing Function-as-a-Service (FaaS) platforms built on containers or microVMs suffer from slow cold starts, large footprints, and coarse-grained billing, undermining the "pay-as-you-use" promise @jonas2019. WasmEdge proposes to use WebAssembly's opcode-level sandbox as the isolation unit, removing the OS layer entirely. This review examines its design rationale, architecture, and performance claims, drawing on the benchmarks of Long et al. @long2021 which provide the most systematic published evaluation.

== Design Rationale

Traditional FaaS relies on system-level virtualisation. Docker containers incur hundreds of milliseconds of cold-start latency; AWS Lambda's Firecracker microVM @agache2020 is faster but still ships a minimal Linux kernel; Google's gVisor trades roughly 2× in performance for container security @long2021. WasmEdge builds on three properties of WebAssembly: (1) *opcode-level sandboxing* via software-based fault isolation, eliminating OS-level isolation; (2) *near-native performance* through ahead-of-time compilation of typed bytecode to machine code; and (3) a *portable system interface* provided by the WASI standard @w3c2019, granting controlled access to files, sockets, and clocks via a capability-based model. Together, these yield a runtime that is sandboxed like a VM, fast like a native binary, and as lightweight as a shared library.

== Architecture and Implementation

The WasmEdge source code reveals a modular architecture built around a classic Loader→Validator→Executor pipeline, augmented with an optional LLVM-based AOT/JIT compilation stage @wasmedge. The *loader* parses `.wasm` binaries into an AST (supporting both core Wasm and the newer Component Model); the *validator* checks the AST against the spec; the *executor* either interprets instructions or dispatches them to native code.

The most distinctive component is the *LLVM-based AOT compiler*. Unlike Wasmtime and Wasmer, which primarily use Cranelift, WasmEdge translates Wasm functions into LLVM IR and leverages LLVM's mature optimisation passes (O0--O3, Os, Oz) to produce high-quality native code, cached via BLAKE3 hashing. A notable design detail is the *universal Wasm binary* format: AOT-compiled native code is embedded as a custom section within a standard `.wasm` file, so the same file remains compatible with other runtimes while enabling native-speed execution on WasmEdge.

The runtime is extended through a *plugin system* of 15 shared-library plugins --- including WASI-NN with eight AI backends (llama.cpp, TensorFlow, PyTorch, Stable Diffusion, Whisper), FFmpeg, eBPF, image processing, and OCR --- reflecting a strategic focus on edge AI inference alongside traditional FaaS. Cross-platform support covers Linux (x86_64, aarch64, s390x, RISC-V), macOS, Windows, Android, and OpenHarmony.

== Performance: Evidence from Long et al. (2021)

The most systematic published performance data on WasmEdge comes from Long et al. @long2021, who benchmarked SSVM (WasmEdge's former name) against Docker and three other Wasm runtimes (V8, Lucet, WAVM) on AWS and Azure. Six benchmarks were used: _nop_ (cold start), _cat-sync_ (file I/O), and four computational tests from the Computer Language Benchmarks Game @gouy2020 (_nbody_, _fannkuch-redux_, _Mandelbrot_, _binary-tree_), each repeated 50 times.

The results strongly favour WasmEdge. For cold start, SSVM launches in under 1 ms --- over *500× faster* than Docker's ~500 ms. For file I/O, Docker takes 50--150× longer than SSVM. @tab1 summarises the computational benchmarks on AWS, where WasmEdge is 10--50% faster than Docker and, critically, where the fragile Lucet runtime crashed on two of four tests. On footprint, the Docker Ubuntu 18.04 image is 188 MB while SSVM is under 6 MB --- roughly a 30× reduction @long2021.

#figure(
  table(
    columns: 5,
    align: (left, right, right, right, right),
    table.header(
      [], [*Bin-tree*], [*Fannkuch*], [*Mandel.*], [*nbody*],
    ),
    [Docker], [16.9±0.9], [26.1±0.1], [16.2±0.9], [4.1±0.05],
    [Lucet],  [Failed],    [56.6±0.1], [Failed],    [4.67±0.03],
    [SSVM],   [12.2±0.1], [32.8±0.2], [12.7±0.1], [3.75±0.03],
    [V8],     [17.4±0.1], [30.0±0.2], [10.5±0.04], [3.38±0.02],
    [WAVM],   [13.4±0.1], [29.4±0.1], [11.8±0.07], [3.74±0.02],
  ),
  caption: [Computational benchmarks on AWS (seconds, lower is better). Source: @long2021.],
) <tab1>

These numbers should be read with caution. The paper uses only synthetic CPU-bound benchmarks --- no network I/O, database access, or concurrent invocations, all of which dominate real FaaS workloads. It omits Firecracker (the actual runtime behind AWS Lambda), and the authors are affiliated with Second State, creating a potential conflict of interest. Nevertheless, independent follow-ups corroborate the core findings: Kjorveziroski and Filiposka @kjorveziroski2023 compared WasmEdge, Wasmer, and Wasmtime against containerd in 2023, with Wasm runtimes winning 10 of 13 benchmarks; Shillaker and Pietzuch @shillaker2020 demonstrated 2× speedup and 10× memory reduction for ML workloads in their Faasm system. The cold-start and footprint advantages appear real, even if the steady-state compute gap is narrower than the original paper suggests.

== Ecosystem and Evolution

Since 2021, WasmEdge has evolved from a focused Wasm VM into a feature-rich cloud-native runtime with over 10,000 GitHub stars and 2,100 contributors @wasmedge. Recent releases have added the Wasm 3.0 exception-handling proposal (default in v0.16.0), the Memory64 proposal (v0.17.0-alpha.1), garbage collection support, and experimental Component Model integration.

Production adoption is significant. Docker Desktop ships WasmEdge as its default Wasm runtime, enabling `docker run --runtime=io.containerd.wasmedge.v1`. Kubernetes integrations via KubeEdge and OpenYurt deploy Wasm microservices at the edge; blockchain projects (Polkadot, Oasis) use it for smart contracts; and the LlamaEdge framework runs LLMs on top of WasmEdge for edge inference. The wider Wasm-serverless ecosystem has matured in parallel: Cloudflare Workers handles millions of Wasm functions, Fastly Compute achieves sub-50 μs cold starts, and Akamai's December 2025 acquisition of Fermyon signals that Wasm-based serverless has moved from research to mainstream production @cncf2023.

== Discussion and Conclusions

WasmEdge represents a credible realisation of the lightweight-runtime vision for serverless. Its LLVM-based AOT compiler delivers near-native compute performance, its footprint is an order of magnitude smaller than traditional containers, and its cold-start latency is dramatically lower. The evidence from Long et al. @long2021, reinforced by later independent studies, supports these claims.

Significant caveats remain. The advantages narrow for compute-heavy, long-running workloads where cold-start cost is amortised. Orchestration, debugging, and developer familiarity still lag the container ecosystem. The WASI standard, essential for real-world serverless I/O, is transitioning from Preview 1 to Preview 2 with the Component Model, so production deployments must contend with an evolving substrate.

The realistic conclusion is that WasmEdge is best understood as *complementary* to containers rather than a wholesale replacement. For latency-sensitive, high-density, or edge-constrained scenarios --- edge inference, CDN logic, multi-tenant SaaS, embedded functions --- the Wasm-module-as-isolation-unit paradigm offers clear, measurable advantages. For long-running general-purpose services, containers remain competitive. WasmEdge's trajectory since 2021, from research-stage runtime to CNCF project powering Docker Desktop and edge AI workloads, is strong evidence that the lightweight design philosophy articulated by Long et al. has moved from academic proposal into practical reality.

#bibliography("refs.yml", style: "ieee")
