# WasmEdge Serverless Function Demo

课堂展示用的 WasmEdge 性能对比 demo，展示 WebAssembly 在 Serverless 场景下相比传统容器的优势。

## Demo 内容

CLI 函数模拟 Serverless FaaS 场景，三种运行时对比：

- `health` — 冷启动测试（几乎零逻辑，纯测启动开销）
- `compute` — 计算速度测试（从 stdin 读 JSON，计算 fibonacci）
- `sort [N]` — 排序 N 个随机整数（默认 100K）
- `json [N]` — 解析 N 个 JSON 对象（默认 10K）
- `io [N]` — 格式化 N 行日志（默认 10K）
- `bench` — 运行全部基准测试

**对比维度**：
1. **冷启动时间** — Interpreter / AOT / Docker 三列对比
2. **计算性能** — 纯 CPU（fib）vs 混合负载（sort/json/io）
3. **Artifact 大小** — WASM ~100KB vs Docker Image ~100MB

## 快速开始

### 前置要求

```bash
# 进入 Nix 开发环境（包含 Rust + WasmEdge）
nix develop
```

### 构建和运行

```bash
cd demo
chmod +x scripts/*.sh

# 构建 WASM (Interpreter + AOT)
./scripts/build-wasmedge.sh

# 冷启动测试
time wasmedge --dir .:. demo.wasm health         # Interpreter ~34ms
time wasmedge --dir .:. demo_aot.wasm health     # AOT ~19ms
time docker run --rm wasmedge-demo:latest health  # Docker ~300ms

# 计算速度测试
echo '{"n":42}' | wasmedge --dir .:. demo.wasm compute       # Interp ~5μs
echo '{"n":42}' | wasmedge --dir .:. demo_aot.wasm compute   # AOT ~0.3μs
echo '{"n":42}' | docker run --rm -i wasmedge-demo compute    # Native ~0.3μs

# 完整基准测试
wasmedge --dir .:. demo.wasm bench       # Interpreter
wasmedge --dir .:. demo_aot.wasm bench   # AOT
docker run --rm wasmedge-demo:latest bench

# Docker 对比版
./scripts/build-docker.sh
```

### 自动化基准测试

```bash
./scripts/benchmark.sh all     # 三列完整对比
./scripts/benchmark.sh interp  # 只测 Interpreter
./scripts/benchmark.sh aot     # 只测 AOT
./scripts/benchmark.sh docker  # 只测 Docker

cat results/benchmark.json
```

## 预期结果

| 指标 | WE Interp | WE AOT | Docker |
|------|-----------|--------|--------|
| 冷启动 | ~34ms | ~19ms | ~300ms |
| 计算 (fib 42) | ~5μs | ~0.3μs | ~0.3μs |
| Sort 100K | 302ms | 1.6ms | 1.5ms |
| JSON 10K | 568ms | 7.2ms | 6ms |
| Artifact | ~100KB | ~120KB | ~100MB+ |

**关键发现**：
- AOT WasmEdge 冷启动比 Docker 快 16x（FaaS 核心优势）
- AOT 编译后计算性能接近 native（sort/json 等混合负载差距 <10%）
- Interpreter 模式纯 CPU 计算有明显开销，但 AOT 可消除

## 展示流程

### 第一部分：背景介绍（2分钟）
- Serverless 的冷启动问题
- 传统容器（Docker）的局限性
- WebAssembly 的优势

### 第二部分：架构对比（2分钟）
- Docker 架构：OS → Container Runtime → App
- WasmEdge 架构：OS → Wasm Runtime → App
- AOT 编译如何缩小与 native 的差距

### 第三部分：实时演示（4分钟）

**演示 1：冷启动对比**
```bash
time wasmedge --dir .:. demo.wasm health         # ~34ms
time wasmedge --dir .:. demo_aot.wasm health     # ~19ms
time docker run --rm wasmedge-demo health        # ~300ms
```

**演示 2：计算性能对比**
```bash
wasmedge --dir .:. demo.wasm bench              # Interpreter
wasmedge --dir .:. demo_aot.wasm bench           # AOT
docker run --rm wasmedge-demo bench              # Native
```

**演示 3：Artifact 大小**
```bash
ls -lh demo.wasm demo_aot.wasm                  # ~100KB, ~120KB
docker images wasmedge-demo:latest               # ~100MB+
```

### 第四部分：总结（2分钟）
- AOT 冷启动快 16x，计算接近 native
- Artifact 小 1000x — 更快部署，更少存储
- 适用场景与局限

## 项目结构

```
demo/
├── src/
│   └── main.rs              # Rust CLI 函数源码
├── scripts/
│   ├── build-wasmedge.sh    # 构建 WASM + AOT
│   ├── build-docker.sh      # 构建 Docker 镜像
│   └── benchmark.sh         # 三列基准测试脚本
├── results/
│   └── benchmark.json        # 测试结果
├── Cargo.toml               # Rust 项目配置
├── Dockerfile               # Docker 镜像定义
└── README.md                # 本文件
```

## 故障排查

**`wasmedge: command not found`**
```bash
nix develop
```

**`wasm32-wasip1 target not found`**
```bash
# 已包含在 nix develop 的 rust-overlay 中，无需手动添加
```

**`wasmedge compile` 不可用**
```bash
# 确保安装了 wasmedge AOT 工具
# nix develop 中已包含
```

## 参考资料

- WasmEdge 官方文档: https://wasmedge.org/docs/
- WasmEdge AOT 编译: https://wasmedge.org/docs/start/build-and-run/aot
- Long et al. (2021) "A Lightweight Design for Serverless Function as a Service"

## 课程信息

- **课程**：云计算 Assignment 2
- **截止时间**：2026-04-12 10:00
- **展示时长**：10 分钟
- **PPT 限制**：10 张幻灯片