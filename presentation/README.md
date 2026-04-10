# WasmEdge Demo 演示文稿

使用 Typst + Touying 创建的课堂展示 PPT。

## 编译

```bash
nix develop  # 进入开发环境（含 typst）
cd presentation
typst compile slides.typ
```

## 幻灯片结构（共 10 张）

1. **标题页** - 课程信息
2. **背景** - Serverless 冷启动问题
3. **解决方案** - WasmEdge 技术特性（含 AOT）
4. **架构对比** - Docker vs WasmEdge
5. **Demo 演示** - 三种运行时对比（Interp / AOT / Docker）
6. **性能结果** - 三列基准测试数据表格
7. **论文验证** - Long et al. (2021) 对比
8. **场景分析** - 适用场景与局限
9. **总结展望** - 关键结论与未来趋势
10. **Q&A** - 问答环节

## 演示时间分配（总计 10 分钟）

- 背景介绍：1.5 分钟
- 技术方案：1.5 分钟
- 架构对比：1 分钟
- **实时 Demo**：4 分钟（核心）
- 结果分析：1 分钟
- 总结：1 分钟

## 演示准备清单

### 提前准备
- [ ] 构建 demo.wasm（`./scripts/build-wasmedge.sh`，会同时生成 demo_aot.wasm）
- [ ] 构建 Docker 镜像（`./scripts/build-docker.sh`）
- [ ] 运行完整基准测试（`./scripts/benchmark.sh all`）

### 现场演示脚本

**冷启动对比（核心！）**
```bash
time wasmedge --dir .:. demo.wasm health       # ~34ms
time wasmedge --dir .:. demo_aot.wasm health    # ~19ms
time docker run --rm wasmedge-demo:latest health # ~300ms
```

**计算性能对比**
```bash
echo '{"n":42}' | wasmedge --dir .:. demo.wasm compute       # ~5μs (Interp)
echo '{"n":42}' | wasmedge --dir .:. demo_aot.wasm compute   # ~0.3μs (AOT)
echo '{"n":42}' | docker run --rm -i wasmedge-demo compute    # ~0.3μs (Native)
```

**完整基准**
```bash
wasmedge --dir .:. demo.wasm bench       # Interpreter
wasmedge --dir .:. demo_aot.wasm bench   # AOT
docker run --rm wasmedge-demo bench      # Docker
```

**Artifact 大小**
```bash
ls -lh demo.wasm demo_aot.wasm           # ~100KB, ~120KB
docker images wasmedge-demo:latest        # ~100MB+
```

## 核心数据

| 指标 | WE Interp | WE AOT | Docker |
|------|-----------|--------|--------|
| 冷启动 | ~34ms | ~19ms | ~300ms |
| fib(42) | ~5μs | ~0.3μs | ~0.3μs |
| Sort 100K | 302ms | 1.6ms | 1.5ms |
| Artifact | ~100KB | ~120KB | ~100MB+ |

**关键发现**：
- AOT 编译后，计算性能接近 native
- 冷启动差距是 FaaS 的核心优势（16x）
- Artifact 小 1000x

## 参考资料

- WasmEdge 官方文档: https://wasmedge.org/docs/
- WasmEdge AOT 编译: https://wasmedge.org/docs/start/build-and-run/aot
- Long et al. (2021) 论文: IEEE Software Vol.38 No.1