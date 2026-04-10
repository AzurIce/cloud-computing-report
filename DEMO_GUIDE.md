# WasmEdge Serverless Demo - 课堂展示项目

云计算 Assignment 2 的完整演示方案，展示 WasmEdge 在 Serverless FaaS 场景下相比 Docker 的性能优势。

## 项目结构

```
serverless-wasm/
├── demo/                    # 可运行的性能对比 Demo
│   ├── src/main.rs         # Rust CLI 计算函数
│   ├── scripts/
│   │   ├── build-wasmedge.sh  # 构建 WASM + AOT
│   │   ├── build-docker.sh    # 构建 Docker 镜像
│   │   └── benchmark.sh       # 三列对比基准测试
│   ├── Cargo.toml
│   ├── Dockerfile
│   └── README.md
├── presentation/           # Typst 演示文稿
├── wasmedge/               # WasmEdge 源码（git submodule）
└── assets/                 # 作业要求和参考文献
```

## Demo 核心内容

### 三种运行时对比

同一份 Rust 代码：
- **WasmEdge Interpreter** — WASM 字节码解释执行
- **WasmEdge AOT** — `wasmedge compile` 编译为原生代码
- **Docker Native** — 编译为原生二进制，跑在容器里

### 预期结果

| 指标 | WE Interp | WE AOT | Docker |
|------|-----------|--------|--------|
| 冷启动 | ~34ms | ~19ms | ~300ms |
| 计算 (fib 42) | ~5μs | ~0.3μs | ~0.3μs |
| Sort 100K | 302ms | 1.6ms | 1.5ms |
| JSON 10K | 568ms | 7.2ms | 6ms |
| Artifact | ~100KB | ~120KB | ~100MB+ |

### 关键发现

1. **冷启动**：AOT WasmEdge 比 Docker 快 16x — FaaS 的核心优势
2. **计算**：AOT 关闭了 interpreter 的性能差距，接近 native
3. **Artifact**：WASM 比 Docker image 小 1000x

## 快速开始

```bash
nix develop  # 进入开发环境
cd demo
chmod +x scripts/*.sh

# 构建全部（WASM + AOT）
./scripts/build-wasmedge.sh

# 构建 Docker 镜像
./scripts/build-docker.sh

# 三列完整基准测试
./scripts/benchmark.sh all
```

### 手动测试

```bash
# 冷启动对比
time wasmedge --dir .:. demo.wasm health
time wasmedge --dir .:. demo_aot.wasm health
time docker run --rm wasmedge-demo:latest health

# 计算性能对比
echo '{"n":42}' | wasmedge --dir .:. demo.wasm compute
echo '{"n":42}' | wasmedge --dir .:. demo_aot.wasm compute
echo '{"n":42}' | docker run --rm -i wasmedge-demo compute

# 完整基准
wasmedge --dir .:. demo.wasm bench
wasmedge --dir .:. demo_aot.wasm bench
docker run --rm wasmedge-demo:latest bench

# Artifact 大小
ls -lh demo.wasm demo_aot.wasm
docker images wasmedge-demo:latest
```

## 为什么用 CLI 而不是 HTTP 服务器？

WASI 标准目前不支持原生 socket，warp 等 HTTP 框架无法编译为 WASM。
使用 CLI 函数更贴近真实 FaaS 场景——平台负责路由，函数只做计算。
这也让 cold start 测量更纯粹（不含 HTTP 监听时间）。

## 为什么 Interpreter 计算那么慢？

WASM interpreter 逐条解释执行指令，纯计算（fibonacci 循环）开销大。
而 AOT 编译（`wasmedge compile`）将 WASM 转为原生机器码，性能接近 native。
这正是 WasmEdge 的设计：开发时用 interpreter 方便调试，部署时用 AOT 获得接近 native 性能。