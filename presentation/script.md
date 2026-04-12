# Presentation Script

> 每页预计 1–1.5 分钟，总时长约 12–15 分钟。

---

## Title Slide

Good morning everyone. Our group's topic is **Serverless Computing** — we reviewed six recent papers covering different aspects of this paradigm, from broad surveys to specific runtime optimizations. Today I'll walk you through our collective findings, and then zoom into my focus area: **WebAssembly-based lightweight runtimes**, specifically WasmEdge.

---

## Slide 1 — What is Serverless Computing?

Let's start with some context.

Cloud computing has evolved through several stages: from IaaS, where you manage virtual machines yourself, to PaaS, where the platform handles the OS, and now to **FaaS** — Function-as-a-Service — where you only write function code. The platform handles everything else: provisioning, scaling, and billing. You pay only for what you actually use, down to millisecond granularity.

On the right you can see the major platforms — AWS Lambda launched in 2014 and really kicked off this trend. Today we also have Azure Functions, Google Cloud Functions, Cloudflare Workers, and open-source options like OpenFaaS and Knative. Serverless has been adopted for real-time analytics, IoT event processing, AI inference, and lightweight microservices.

But is it perfect? Not at all. Let's look at the challenges.

---

## Slide 2 — Key Challenges in Serverless

This table summarizes the six main challenges we identified across all six papers in our group.

The most critical one is **cold start** — when a new function instance needs to be initialized, the delay can range from 0.3 seconds to as much as 7 seconds, depending on region, runtime language, and resource configuration. This comes from Tang's analysis of Huawei's production data.

Then there's **state management** — serverless functions are stateless by design, so any state has to go through external storage, which introduces the **data shipping bottleneck** — data transfer costs can actually dominate the compute time itself. This was highlighted in Yang's review of high-performance serverless for HPC and Big Data.

On the scheduling side, Yin's review showed that traditional static scheduling heuristics simply can't keep up with dynamic, heterogeneous cloud workloads. And Qi's work on the Gaia framework revealed that current platforms have no adaptive mechanism to switch between CPU and GPU for AI workloads.

Finally, the broader survey by Zhang pointed out ecosystem maturity issues — vendor lock-in, debugging complexity, and monitoring gaps.

The fundamental tension here is: we want **high abstraction and strong isolation**, but that comes at the cost of **performance and flexibility**.

---

## Slide 3 — Cold Start: A Production-Scale View

Let's dive deeper into the cold start problem with real production data.

This comes from a study analyzing **Huawei's YuanRong serverless platform** — 31 days of data, 1.85 billion user requests, and 11.9 million cold start events. This is not synthetic benchmarking — this is actual production behavior.

Cold start latency breaks down into four components: pod allocation, code deployment, dependency deployment, and scheduling overhead. The relative weight of each component varies drastically by region — in some regions pod allocation dominates, in others it's dependency deployment.

Some key insights: **Timer triggers** account for 60% of all functions but only 5% of running pods — they're a major cold start source because their keep-alive windows don't match invocation patterns. Larger CPU and memory configurations lead to 2 to 5 times longer cold starts. And remarkably, 20% of pods have a useful lifetime shorter than their own cold start time — meaning the system spends more time starting them than actually using them.

The proposed optimizations include predictive pre-warming and cross-region scheduling, but these add complexity. What if we could just make cold starts fundamentally faster?

---

## Slide 4 — Emerging Solutions Landscape

Our group identified three complementary directions for addressing serverless challenges.

First, **hardware acceleration**. The Gaia framework from Qi's review uses static code analysis at deploy time — it parses the AST to determine whether a function needs GPU — and then dynamically switches between CPU and GPU at runtime. For AI workloads like TinyLlama inference, this achieves up to 95% latency reduction. Importantly, it also avoids wasting GPU on functions that don't benefit from it.

Second, **intelligent scheduling**. The MiCo framework from Yin's review uses large language models to automatically generate scheduling policies. The LLM mines scenario-specific strategies and composes them dynamically based on runtime context. It achieves 96.9% average performance ratio, outperforming both traditional heuristics and reinforcement learning approaches. What's interesting is that the LLM independently re-discovers classic scheduling principles like tight-fit optimization.

Third — and this is my focus — **lightweight runtimes**. WebAssembly, and specifically WasmEdge, offers opcode-level sandbox isolation with cold start under 1 millisecond, image sizes under 6 megabytes, and near-native AOT performance. This is the direction I'll explore in detail.

These three aren't competing — they're complementary. Smarter hardware, smarter scheduling, lighter runtimes.

---

## Slide 5 — Focus: Why WebAssembly for Serverless?

So why WebAssembly?

On the left, the cold start bottleneck. Docker containers take 500 milliseconds to 10 seconds for cold start. Even Firecracker microVMs, which AWS Lambda uses internally, still need about 125 milliseconds. The root cause is OS-level virtualization — you're loading guest OS libraries, container runtime layers, and heavy images every time.

What we actually need for FaaS is: fast isolation without OS overhead, tiny artifacts for instant deployment, and cross-platform portability.

WebAssembly provides exactly this. It uses **software-based fault isolation** at the opcode level — no guest OS needed. WASI provides capability-based security for system access. The bytecode format is portable — compile once, run anywhere. And execution is deterministic.

As Docker's own founder Solomon Hykes said: "If WASM+WASI existed in 2008, we wouldn't have needed Docker." That's a strong endorsement from the person who created the technology WebAssembly aims to complement.

---

## Slide 6 — WasmEdge: Architecture & Features

WasmEdge is a CNCF-hosted WebAssembly runtime, optimized for cloud-native and edge computing.

On the left is the runtime pipeline: a `.wasm` module is loaded, validated, and then executed. The key differentiator is the **LLVM-based AOT backend** — unlike other Wasm runtimes that use Cranelift, WasmEdge leverages LLVM's mature optimization pipeline for aggressive code optimization. Compiled artifacts are cached using BLAKE3 hashing, so subsequent invocations skip compilation entirely.

Compared to Docker, WasmEdge eliminates two entire layers — Guest OS libs and the container runtime. The Wasm module runs directly on the host OS through WASI system calls.

On the features side: it has a rich plugin ecosystem including WASI-NN for AI inference with TensorFlow, PyTorch, and llama.cpp. It supports multiple source languages — Rust, C, C++, Go, and even JavaScript.

---

## Slide 7 — Live Demo: Serverless Function

Now let me show you a concrete comparison. I wrote the same Rust function and ran it in three different ways.

First, WasmEdge in interpreter mode — about 53 milliseconds. Second, WasmEdge with AOT compilation — about 16 milliseconds. Third, a Docker container running the natively compiled binary — about 223 milliseconds.

So even in interpreter mode, WasmEdge is already 4 times faster than Docker for cold start. With AOT compilation, it's **14 times faster**. And remember — this 223 milliseconds for Docker is on macOS with Docker Desktop, which is already optimized. On Linux servers, Docker cold starts are often even longer.

Cold start is the FaaS bottleneck, and WasmEdge AOT essentially eliminates it.

---

## Slide 8 — Benchmark Results

Here's the full benchmark table.

For cold start, we've already seen the 14x improvement. For compute-intensive tasks — Fibonacci with 10 million iterations, sorting 100,000 elements — AOT WasmEdge performs at near-native speed. The 2.8 milliseconds for fib versus Docker's 3.9 milliseconds — that's essentially the same ballpark.

For JSON processing, Docker's native binary is slightly faster at 3.8 milliseconds versus AOT's 6.9 milliseconds — this is expected because JSON parsing involves many memory allocations where native code has an edge.

The interpreter mode is significantly slower for compute — 658 milliseconds for fib — which shows why AOT compilation is essential for production use.

Memory usage is about 24 megabytes for AOT versus 3 megabytes for Docker — but that 3 megabytes is only the application; it doesn't account for the Docker daemon overhead.

The most dramatic difference is artifact size: 289 kilobytes versus 107 megabytes — **370 times smaller**. This matters enormously for deployment speed and edge computing scenarios.

---

## Slide 9 — Validation: Long et al. (2021) vs. Our Demo

Let me validate our results against the original paper by Long et al.

Their experiments ran on Linux, on AWS and Azure instances. They measured Docker cold start at about 500 milliseconds, Firecracker at 125 milliseconds, and SSVM — which is the old name for WasmEdge — at under 1 millisecond. That's a 500x improvement.

Our demo ran on macOS, which is a different environment. Docker cold start was 223 milliseconds — faster than the paper's 500 milliseconds, probably because macOS Docker Desktop has improved. WasmEdge interpreter was 53 milliseconds, and AOT was 16 milliseconds.

Our absolute numbers differ because of platform differences, but the **relative trend is completely consistent** — WasmEdge is dramatically faster than Docker for cold start, and AOT mode provides further significant improvement. The paper's core finding is validated.

---

## Slide 10 — Future: Toward a Holistic Serverless Ecosystem

Looking ahead, we see several converging trends in the serverless space.

WASI standardization and the Component Model will enable better interoperability between Wasm modules. Hybrid architectures — combining serverless for elastic tasks with persistent clusters for stateful workloads — are increasingly seen as the practical solution. Hardware-aware runtimes that can dynamically leverage GPUs and FPGAs, AI-driven scheduling like MiCo, and stateful serverless systems for near-data computing are all active research directions.

WasmEdge is well-positioned in this landscape — it's already used in production by Cloudflare Workers, Fastly Compute@Edge, and Vercel Edge Functions. It integrates with Kubernetes through containerd shims, and supports AI inference through WASI-NN.

But it's important to be honest: WebAssembly is **not a universal replacement** for containers. If you need a full OS environment, kernel-specific features, or you're running large monolithic applications — containers are still the right choice. The table on the right shows this clearly.

The future is not "Wasm replaces Docker" — it's lightweight runtimes plus smart scheduling plus hybrid deployment, working together.

---

## Slide 11 — Summary

To summarize our group's findings:

**First**, cold start is THE performance bottleneck in serverless — confirmed by production data from 1.85 billion requests showing 0.3 to 7 second variance.

**Second**, there are multiple active solution fronts — hardware acceleration with Gaia, LLM-based scheduling with MiCo, and lightweight runtimes with WasmEdge. These are complementary, not competing.

**Third**, WasmEdge AOT delivers 14x faster cold start than Docker, near-native compute performance, and 370x smaller artifacts.

**Fourth**, serverless is a complementary paradigm, not a universal replacement. Hybrid architectures are the practical future.

The references for all six papers are listed at the bottom.

---

## Slide 12 — Thank You

Thank you for listening. I'm happy to take any questions.

---

## Possible Q&A

> **Q: Why is WasmEdge's memory usage higher than Docker's native binary?**
>
> The 24MB RSS includes the WasmEdge runtime itself — the VM, the AOT compiled code, and WASI implementation. Docker's 3MB is just the bare Rust binary. But Docker also has the daemon running in the background consuming hundreds of megabytes — we're not counting that. In a real FaaS scenario, WasmEdge's total footprint is much smaller.

> **Q: What about security — is Wasm sandbox as secure as container isolation?**
>
> WebAssembly provides software-based fault isolation at the opcode level, plus WASI's capability-based security model. It's a different isolation model from containers (OS-level namespace/cgroup) or VMs (hardware-level). For most FaaS use cases, Wasm isolation is sufficient. For high-security multi-tenant scenarios, you can combine Wasm with lightweight VMs for defense-in-depth.

> **Q: Can WasmEdge handle real-world web applications, not just benchmarks?**
>
> Yes — Cloudflare Workers serves billions of requests daily using V8 isolates (a similar Wasm approach). WasmEdge specifically supports HTTP networking, database access via plugins, and AI inference. However, complex applications requiring full OS features or specific native libraries are still better served by containers.

> **Q: How does WasmEdge compare to Firecracker?**
>
> Firecracker (used by AWS Lambda) provides VM-level isolation with ~125ms cold start. WasmEdge provides software-level isolation with <1ms cold start. Firecracker gives stronger hardware-based isolation; WasmEdge gives faster startup. In practice, they target different points on the isolation-performance tradeoff curve.
