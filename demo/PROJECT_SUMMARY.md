# WasmEdge Demo 项目完成总结

## 已完成内容

### 1. 可运行的性能对比 Demo
**位置**: `demo/` 目录

**核心功能**:
- Rust CLI 计算函数（斐波那契数列）
- 提供 3 个子命令：
  - `health` - 健康检查（返回运行时信息和启动时间）
  - `compute` - 计算任务（从 stdin 读取 JSON）
  - `bench` - 自动基准测试（fibonacci 35/40/45）

**双版本对比**:
- WasmEdge 版本：编译为 `.wasm` 文件（~100KB）
- Docker 版本：标准容器镜像（~100MB+）

**自动化测试**:
- `benchmark.sh` 脚本自动测量：
  - 启动时间（5 次平均）
  - 内存占用
  - 二进制/镜像大小
- 结果保存为 JSON 格式

### 2. 技术方案说明

原 demo 使用 warp HTTP 框架，`socket2` 等 crate 不支持 `wasm32-wasip1` 目标无法编译。
改为 CLI 模式：WASM 模块只做计算，通过 stdin/stdout 和命令行参数通信。
这更符合真实 FaaS 场景（runtime 加载并执行函数），且对比效果更直观。

### 3. 展示流程

**演示 1：启动速度对比**
```bash
time wasmedge --dir .:. demo.wasm health       # ~50ms
time docker run --rm wasmedge-demo:latest health # ~500ms+
```

**演示 2：二进制大小对比**
```bash
ls -lh demo.wasm               # ~100KB
docker images wasmedge-demo     # ~100MB+
```

**演示 3：计算基准测试**
```bash
wasmedge --dir .:. demo.wasm bench
docker run --rm wasmedge-demo:latest bench
```

**演示 4：完整基准测试**
```bash
./scripts/benchmark.sh all
cat results/benchmark.json
```

## 预期性能对比

| 指标 | WasmEdge | Docker | 提升 |
|------|----------|--------|------|
| 启动时间 | ~50ms | ~500ms | **10x** |
| 内存占用 | ~5MB | ~50MB | **10x** |
| 二进制大小 | ~100KB | ~100MB | **1000x** |

## 技术细节

- **语言**: Rust 2021 edition
- **编译目标**: wasm32-wasip1
- **优化**: LTO + strip + opt-level="z"
- **WASM 二进制**: ~111KB
- **Docker 基础镜像**: debian:bookworm-slim