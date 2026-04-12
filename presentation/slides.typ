#import "@preview/touying:0.5.3": *
#import themes.metropolis: *

#show: metropolis-theme.with(
  aspect-ratio: "16-9",
  config-info(
    title: [Serverless Computing:\ Challenges, Opportunities, and\ Cutting-Edge Applications],
    // subtitle: [Performance Advantages of WebAssembly in FaaS],
    author: [Cloud Computing Assignment 2 --- Group 9],
    date: datetime(year: 2026, month: 4, day: 12),
    institution: [Beijing Jiaotong University],
  ),
)

#title-slide()

// ============================================================
// Part 1: Serverless 全景
// ============================================================

== What is Serverless Computing?

#slide[
  #grid(
    columns: (1fr, 1fr),
    gutter: 2em,
    [
      *Cloud Evolution*
      - IaaS #sym.arrow PaaS #sym.arrow *FaaS*
      - From managing machines to writing functions
      - Event-driven, auto-scaling, pay-per-use

      #v(1em)

      *Core Promise*
      - Zero infrastructure management
      - Sub-second billing granularity
      - Infinite elasticity (in theory)
    ],
    [
      *Key Platforms*
      - AWS Lambda (2014)
      - Azure Functions
      - Google Cloud Functions
      - Cloudflare Workers
      - Open-source: OpenFaaS, Knative

      #v(1em)

      *Adoption*: real-time analytics, IoT, AI inference, microservices
    ]
  )
]

// ============================================================
// Part 2: 核心挑战（综合多篇论文）
// ============================================================

== Key Challenges in Serverless

#slide[
  #table(
    columns: (auto, 1fr, auto),
    align: (center, left, center),
    stroke: 0.5pt + rgb("#bdc3c7"),
    [*Challenge*], [*Description*], [*Source*],
    [Cold Start], [Function init delay: 0.3s -- 7s depending on region, runtime, config], [Tang \[4\]],
    [State Management], [Stateless design forces external storage; repeated data shipping], [Yang \[3\]],
    [Data Locality], ["Data Shipping" bottleneck: data transfer cost dominates compute], [Yang \[3\]],
    [Resource Scheduling], [Static heuristics fail under dynamic, heterogeneous workloads], [Yin \[6\]],
    [Hardware Utilization], [No adaptive CPU/GPU switching for AI workloads], [Qi \[2\]],
    [Ecosystem Maturity], [Vendor lock-in, debugging complexity, monitoring gaps], [Zhang \[1\]],
  )

  #v(1em)

  #align(center)[
    #text(size: 1.2em, fill: rgb("#e74c3c"), weight: "bold")[
      The core tension: Abstraction & Isolation vs. Performance & Flexibility
    ]
  ]
]

// ============================================================
// Part 3: 冷启动 — 生产环境深度剖析
// ============================================================

== Cold Start: A Production-Scale View

#slide[
  *Huawei YuanRong* --- 31 days, 1.85B requests, 11.9M cold starts #text(size: 0.85em)[\[4\]]

  #v(0.3em)

  #grid(
    columns: (1fr, 1fr),
    gutter: 2em,
    [
      *Cold Start Components*
      + Pod allocation
      + Code deployment
      + Dependency deployment
      + Scheduling overhead

      Regional latency: *0.3s -- 7s*
    ],
    [
      *Key Insights*
      - Timer triggers: 60% of functions, only 5% of pods
      - Larger configs #sym.arrow 2--5#sym.times longer cold starts
      - 20% of pods: useful time #sym.lt cold start time
      - Cross-region peaks enable load balancing

      *Optimization*: predictive pre-warming, region-aware scheduling
    ]
  )
]

// ============================================================
// Part 4: 新兴解决方案概览
// ============================================================

== Emerging Solutions Landscape

#slide[
  #grid(
    columns: (1fr, 1fr, 1fr),
    gutter: 1.5em,
    [
      *Hardware Acceleration*
      #text(size: 0.85em)[Gaia Framework \[2\]]

      - AST analysis at deploy time
      - Dynamic CPU#sym.arrow.l.r GPU switching
      - 95% latency reduction for AI
      - Avoids wasteful GPU usage
    ],
    [
      *Intelligent Scheduling*
      #text(size: 0.85em)[MiCo Framework \[6\]]

      - LLM-generated policies
      - Policy mining + composition
      - 96.9% performance ratio
      - Re-discovers scheduling principles
    ],
    [
      *Lightweight Runtimes*
      #text(size: 0.85em)[WebAssembly / WasmEdge \[5\]]

      - Opcode-level sandbox isolation
      - Cold start #sym.lt 1ms (vs 500ms)
      - Image #sym.lt 6MB (vs 188MB)
      - Near-native AOT performance
    ],
  )

  #v(0.8em)

  #align(center)[
    #box(
      fill: rgb("#e8f8f5"),
      inset: 0.8em,
      radius: 0.5em,
      [Three complementary directions: *smarter hardware*, *smarter scheduling*, *lighter runtimes*]
    )
  ]
]

// ============================================================
// Part 5: 聚焦 WasmEdge
// ============================================================

== Focus: Why WebAssembly for Serverless?

#slide[
  #grid(
    columns: (1fr, 1fr),
    gutter: 2em,
    [
      *The Cold Start Bottleneck*
      - Traditional: Docker (500ms--10s), Firecracker (~125ms)
      - Root cause: OS-level virtualization overhead
      - Guest OS libs, container runtime layers
      - Heavy images slow deployment & scaling

      #v(1em)

      *What We Need*
      - Fast isolation without OS overhead
      - Tiny artifacts for instant deployment
      - Cross-platform portability
    ],
    [
      *WebAssembly's Answer*
      - Software-based fault isolation (no guest OS)
      - Capability-based security via WASI
      - Bytecode format: compile once, run anywhere
      - Deterministic execution model

      #v(1em)

      #box(
        fill: rgb("#ecf0f1"),
        inset: 1em,
        radius: 0.5em,
        [
          #text(size: 0.9em)[
            _"If WASM+WASI existed in 2008, we wouldn't have needed Docker."_\
            --- Solomon Hykes, Docker Founder
          ]
        ]
      )
    ]
  )
]

== WasmEdge: Architecture & Features

#slide[
  #grid(
    columns: (1fr, 1fr),
    gutter: 2em,
    [
      *Runtime Pipeline*
      ```
      ┌─────────────────────────┐
      │   .wasm Module          │
      ├──────────┬──────────────┤
      │  Loader  → Validator    │
      ├──────────┴──────────────┤
      │  Executor (Interp/AOT)  │
      ├─────────────────────────┤
      │  LLVM AOT Backend       │
      ├─────────────────────────┤
      │  Host OS (via WASI)     │
      └─────────────────────────┘
      ```

      Fewer layers than Docker: no Guest OS, no Container RT
    ],
    [
      *Key Features*
      - CNCF hosted project (2021)
      - LLVM-based AOT/JIT (not Cranelift)
      - BLAKE3 cache for compiled artifacts
      - Plugin ecosystem:
        - WASI-NN (TensorFlow, PyTorch, llama.cpp)
        - FFmpeg, eBPF extensions
      - Rust / C / C++ / Go / JS support
    ]
  )
]

// ============================================================
// Part 6: Demo & Benchmark
// ============================================================

== Live Demo: Serverless Function

#slide[
  *Same Rust code, three runtimes*

  #v(0.3em)

  #grid(
    columns: (1fr, 1fr, 1fr),
    gutter: 1em,
    [
      *WasmEdge (Interp.)*
      ```bash
      time wasmedge \
        demo.wasm health
      # ~53ms
      ```
    ],
    [
      *WasmEdge (AOT)*
      ```bash
      time wasmedge \
        demo_aot.wasm health
      # ~16ms
      ```
    ],
    [
      *Docker (Native)*
      ```bash
      time docker run --rm \
        wasmedge-demo health
      # ~223ms
      ```
    ]
  )

  #v(0.8em)

  #align(center)[
    #box(
      fill: rgb("#d5f4e6"),
      inset: 0.8em,
      radius: 0.5em,
      [Cold start is the FaaS bottleneck. WasmEdge AOT: *~14x faster* than Docker.],
    )
  ]
]

== Benchmark Results

#slide[
  #align(center)[
    #table(
      columns: (auto, auto, auto, auto, auto),
      align: center,
      stroke: 0.5pt + rgb("#bdc3c7"),
      [*Metric*], [*WE Interp.*], [*WE AOT*], [*Docker*], [*Best vs Docker*],
      [Cold Start], [~53ms], [#text(fill: rgb("#27ae60"), weight: "bold")[~16ms]], [~223ms], [#text(fill: rgb("#27ae60"), weight: "bold")[14x faster]],
      [fib(10M)], [658ms], [#text(fill: rgb("#27ae60"), weight: "bold")[2.8ms]], [3.9ms], [AOT #sym.approx Native],
      [Sort 100K], [300ms], [#text(fill: rgb("#27ae60"), weight: "bold")[1.4ms]], [1.8ms], [AOT #sym.approx Native],
      [JSON 10K], [565ms], [6.9ms], [#text(fill: rgb("#27ae60"), weight: "bold")[3.8ms]], [AOT #sym.approx Native],
      [Memory (RSS)], [~27MB], [~24MB], [~3MB], [App only],
      [Artifact], [#text(size: 0.85em)[129 KB]], [#text(size: 0.85em)[289 KB]], [#text(size: 0.85em)[107 MB]], [#text(fill: rgb("#27ae60"), weight: "bold")[370x smaller]],
    )
  ]

  #v(1em)

  *Key Findings*:
  - AOT WasmEdge cold start is *14x faster* than Docker
  - AOT compute performance is near-native (sort, fib)
  - Artifact is 370x smaller --- faster deployment, less storage
]

// ============================================================
// Part 7: 论文验证 + 对比
// ============================================================

== Validation: Long et al. (2021) vs. Our Demo

#slide[
  #grid(
    columns: (1fr, 1fr),
    gutter: 3em,
    [
      *Paper Results* #text(size: 0.85em)[(Linux, AWS/Azure)]
      #v(0.5em)

      #table(
        columns: (auto, auto),
        align: (left, center),
        stroke: 0.5pt + rgb("#bdc3c7"),
        [*Runtime*], [*Cold Start*],
        [Docker], [~500ms],
        [Firecracker], [~125ms],
        [SSVM (WasmEdge)], [#sym.lt 1ms],
      )

      #v(0.5em)

      Image size: Docker 188MB vs. SSVM #sym.lt 6MB

      SSVM achieves *500#sym.times* faster cold start
    ],
    [
      *Our Demo Results* #text(size: 0.85em)[(macOS)]
      #v(0.5em)

      #table(
        columns: (auto, auto),
        align: (left, center),
        stroke: 0.5pt + rgb("#bdc3c7"),
        [*Runtime*], [*Cold Start*],
        [Docker], [~223ms],
        [WasmEdge Interp.], [~53ms],
        [WasmEdge AOT], [~16ms],
      )

      #v(0.5em)

      Artifact: Docker 107MB vs. Wasm 289KB

      *Trend confirmed!*
    ]
  )

  #v(1em)

  #align(center)[
    #box(
      fill: rgb("#d5f4e6"),
      inset: 0.8em,
      radius: 0.5em,
      [
        #text(fill: rgb("#27ae60"), weight: "bold")[
          #sym.checkmark Demo validates the paper's key finding: Wasm dramatically reduces cold start
        ]
      ]
    )
  ]
]

// ============================================================
// Part 8: 未来展望 + 总结
// ============================================================

== Future: Toward a Holistic Serverless Ecosystem

#slide[
  #grid(
    columns: (1fr, 1fr),
    gutter: 2em,
    [
      *Converging Trends*
      - *WASI standardization* & Component Model
      - *Hybrid architectures*: serverless + clusters
      - *Hardware-aware* runtimes (GPU, FPGA)
      - *AI-driven scheduling* (LLM policies)
      - *Stateful serverless* (near-data computing)

      #v(0.5em)

      *WasmEdge's Position*: Edge (Cloudflare, Fastly, Vercel), K8s integration, AI inference (WASI-NN)
    ],
    [
      *Not a Replacement, but Complementary*

      #table(
        columns: (auto, auto),
        align: (left, left),
        stroke: 0.5pt + rgb("#bdc3c7"),
        [*Best for Wasm*], [*Needs Containers*],
        [Edge / CDN logic], [Full OS required],
        [FaaS (cold starts)], [Kernel features],
        [Microservices], [Monolithic apps],
        [IoT / embedded], [Legacy migration],
      )

      #v(0.5em)

      #text(size: 0.9em, style: "italic")[
        Future = light runtimes + smart scheduling + hybrid deployment
      ]
    ]
  )
]

== Summary

#slide[
  *Group Findings*

  + *Cold start is THE bottleneck* --- production data (1.85B requests) confirms 0.3s--7s variance
  + *Multiple solution fronts*: hardware accel. (Gaia), LLM scheduling (MiCo), lightweight runtimes (WasmEdge)
  + *WasmEdge AOT*: 14x faster cold start, near-native compute, 370x smaller artifacts
  + *Serverless is complementary* --- hybrid architectures are the future

  #v(0.8em)

  #align(center)[
    #text(size: 0.7em)[
      *References*:
      \[1\] Shafiei et al. ACM Comp. Surveys 2022 ·
      \[2\] Reisecker et al. BDCAT 2025 ·
      \[3\] Besozzi et al. IEEE Access 2025 ·
      \[4\] Joosen et al. EuroSys 2025 ·
      \[5\] Long et al. IEEE Software 2021 ·
      \[6\] Wu et al. IMC 2025
    ]
  ]
]

== Thank You

#slide[
  #align(center)[
    #v(3em)

    #text(size: 2.5em, weight: "bold")[
      Thank You!
    ]

    #v(1.5em)

    #text(size: 1.2em)[
      Questions?
    ]

    #v(2em)

    #text(size: 0.9em)[
      Demo source: #link("https://github.com/AzurIce/cloud-computing-report")[github.com/AzurIce/cloud-computing-report]
    ]
  ]
]
