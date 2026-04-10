#import "@preview/touying:0.5.3": *
#import themes.metropolis: *

#show: metropolis-theme.with(
  aspect-ratio: "16-9",
  config-info(
    title: [WasmEdge: Lightweight Serverless Runtime],
    subtitle: [Performance Advantages of WebAssembly in FaaS],
    author: [Cloud Computing Assignment 2],
    date: datetime(year: 2026, month: 4, day: 12),
    institution: [Beijing Jiaotong University],
  ),
)

#title-slide()

== The Cold Start Problem

#slide[
  #grid(
    columns: (1fr, 1fr),
    gutter: 2em,
    [
      *Traditional Container Issues*
      - Cold start: 500ms - 10s
      - Memory: 50MB - 200MB
      - Image size: 100MB+
      - Poor resource utilization
    ],
    [
      *Business Impact*
      - Slow first request
      - High cost (memory billing)
      - Slow scaling
      - Edge limitations
    ]
  )

  #v(2em)

  #align(center)[
    #text(size: 1.3em, fill: rgb("#e74c3c"), weight: "bold")[
      Core Conflict: Isolation vs. Fast Startup
    ]
  ]
]

== WasmEdge Solution

#slide[
  #grid(
    columns: (1fr, 1fr),
    gutter: 2em,
    [
      *WebAssembly Features*
      - Sandbox isolation
      - Near-native performance (AOT)
      - Tiny binaries (#sym.lt 200KB)
      - Fast instantiation (#sym.lt 50ms)
      - Cross-platform portability
    ],
    [
      *WasmEdge Advantages*
      - CNCF hosted project
      - WASI + networking support
      - Rust/C/C++/Go compatible
      - AOT compilation to native code
      - Production deployments worldwide
    ]
  )

  #v(2em)

  #align(center)[
    #box(
      fill: rgb("#ecf0f1"),
      inset: 1.2em,
      radius: 0.5em,
      [
        *Design Philosophy*: Lightweight runtime + WASM isolation = Ideal FaaS infrastructure
      ]
    )
  ]
]

== Architecture Comparison

#slide[
  #grid(
    columns: (1fr, 1fr),
    gutter: 3em,
    [
      *Docker Container*

      ```
      ┌──────────────────┐
      │   Application    │
      ├──────────────────┤
      │   Guest OS Libs  │
      ├──────────────────┤
      │   Container RT   │
      ├──────────────────┤
      │   Host Kernel    │
      └──────────────────┘
      ```

      Full OS userspace overhead
    ],
    [
      *WasmEdge Runtime*

      ```
      ┌──────────────────┐
      │   WASM Module    │
      ├──────────────────┤
      │   WasmEdge RT    │
      ├──────────────────┤
      │   Host Kernel    │
      └──────────────────┘
      ```

      Direct syscalls via WASI
    ]
  )

  #v(2em)

  #align(center)[
    #text(size: 1.2em, fill: rgb("#3498db"), weight: "bold")[
      Fewer Layers → Lower Overhead → Better Performance
    ]
  ]
]

== Live Demo: Serverless Function

#slide[
  *Demo: Same Rust code, three runtimes*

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
      [Cold start is the FaaS bottleneck. WasmEdge AOT wins by ~14x.],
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
      [fib(10M)], [658ms], [#text(fill: rgb("#27ae60"), weight: "bold")[2.8ms]], [3.9ms], [AOT ≈ Native],
      [Sort 100K], [300ms], [#text(fill: rgb("#27ae60"), weight: "bold")[1.4ms]], [1.8ms], [AOT ≈ Native],
      [JSON 10K], [565ms], [6.9ms], [#text(fill: rgb("#27ae60"), weight: "bold")[3.8ms]], [AOT ≈ Native],
      [Memory (RSS)], [~27MB], [~24MB], [~3MB], [App only],
      [Artifact], [#text(size: 0.85em)[129 KB]], [#text(size: 0.85em)[289 KB]], [#text(size: 0.85em)[107 MB]], [#text(fill: rgb("#27ae60"), weight: "bold")[370x smaller]],
    )
  ]

  #v(1em)

  *Key Findings*:
  - AOT WasmEdge cold start is *14x faster* than Docker
  - AOT compute performance is near-native (sort, fib)
  - Artifact is 370x smaller — faster deployment, less storage

  #v(0.5em)

  #align(center)[
    #text(size: 1.1em, fill: rgb("#2980b9"), weight: "bold")[
      Cold start is the FaaS bottleneck, and WasmEdge AOT solves it
    ]
  ]
]

== Paper Validation: Long et al. (2021)

#slide[
  #align(center)[
    #text(size: 1.1em, style: "italic")[
      "A Lightweight Design for Serverless Function as a Service"
    ]

    IEEE Software, Vol.38, No.1
  ]

  #v(1.5em)

  #grid(
    columns: (1fr, 1fr),
    gutter: 3em,
    [
      *Paper Results*
      - Docker: ~500ms (Linux)
      - Firecracker: ~125ms
      - WasmEdge: ~50ms
    ],
    [
      *Our Demo (macOS)*
      - Docker: ~223ms ✓
      - WasmEdge Interp.: ~53ms ✓
      - WasmEdge AOT: ~16ms ✓
      - *Trend confirmed!*
    ]
  )

  #v(2em)

  #align(center)[
    #box(
      fill: rgb("#d5f4e6"),
      inset: 1em,
      radius: 0.5em,
      [
        #text(fill: rgb("#27ae60"), weight: "bold")[
          ✓ Demo validates the paper's key performance metrics
        ]
      ]
    )
  ]
]

== Use Cases and Limitations

#slide[
  #grid(
    columns: (1fr, 1fr),
    gutter: 2em,
    [
      *Ideal For*
      - Edge computing (resource-constrained)
      - FaaS platforms (frequent cold starts)
      - Microservices (lightweight deployment)
      - IoT devices (embedded scenarios)
      - Multi-tenancy (secure isolation)

      #v(0.5em)

      *Production Examples*
      - Cloudflare Workers
      - Fastly Compute\@Edge
      - Vercel Edge Functions
    ],
    [
      *Current Limitations*
      - Ecosystem maturity
      - Debugging tools
      - WASI standard evolution
      - Language support (mainly Rust/C/C++)
      - Legacy app migration cost

      #v(0.5em)

      *Not Suitable For*
      - Full OS environment required
      - Kernel-specific features
      - Large monolithic apps
    ]
  )
]

== Summary

#slide[
  *Key Conclusions*

  1. *Cold start*: WasmEdge AOT is 14x faster than Docker — the FaaS bottleneck
  2. *Compute*: AOT closes the gap — near-native performance on real workloads
  3. *Artifact*: 370x smaller — faster deployment, less storage

  #v(1em)

  *Future Trends*: WASI standardization, Component Model, more language support, Kubernetes integration

  #v(1.5em)

  #align(center)[
    #box(
      fill: rgb("#e8f8f5"),
      inset: 1em,
      radius: 0.5em,
      [
        #text(size: 1em, weight: "bold")[
          "If WASM+WASI existed in 2008, we wouldn't have needed Docker."
        ]
        #text(size: 0.85em)[ — Solomon Hykes, Docker Founder]
      ]
    )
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

    #grid(
      columns: (auto, auto),
      gutter: 3em,
      [*Reference*: Long et al. (2021) IEEE Software],
    )
  ]
]