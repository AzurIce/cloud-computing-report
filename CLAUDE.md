# Serverless WebAssembly — Cloud Computing Assignment 2

## 过题背景

本仓库用于完成云计算课程 **Assignment 2（60%）**。

- **截止时间**：2026 年 4 月 12 日 10:00（北京时间）邮件提交至 Renxi.Qiu@gmail.com
- **提交物**：
  1. 报告（≤10 页，不含附录），PDF/Word
  2. 演示 PPT（≤10 张幻灯片）
  3. 原型 Demo

## 我的分工：WasmEdge 项目评述

本人负责撰写 **Individual Review** 部分，评述对象为：

- **主要论文**：Long et al. (2021) "A Lightweight Design for Serverless Function as a Service"  
  - IEEE Software, Vol.38, No.1, pp.75–80  
  - DOI: 10.1109/MS.2020.3028991  
  - PDF: `assets/导出的条目/files/1159/Long 等 - 2021 - A Lightweight Design for Serverless Function as a Service.pdf`

- **开源项目**：WasmEdge/WasmEdge（GitHub 子模块位于 `wasmedge/`）  
  - 项目主页快照: `assets/导出的条目/files/1157/WasmEdge.html`

## 仓库结构

```
.
├── README.md                  # 作业要求原文
├── CLAUDE.md                  # 本文件
├── wasmedge/                  # WasmEdge 源码（git submodule）
└── assets/
    ├── Assignment BJTU 26.docx  # 作业要求原始文档
    ├── ijoart_template.doc      # 报告 Word 模板（最终提交用）
    └── 导出的条目/
        ├── 导出的条目.bib       # Zotero 导出的参考文献（BibTeX）
        └── files/
            ├── 1157/            # WasmEdge GitHub 页面快照（.html）
            └── 1159/            # Long et al. 2021 论文全文（.pdf）
```

## 写作要点（Individual Review，约 1–2 页）

评述需涵盖：
1. **Rationale**：为什么用 WebAssembly / WasmEdge 做 Serverless FaaS？解决什么问题？
2. **Methods & Tools**：WasmEdge 的架构设计、与 Docker/Firecracker 的对比基准测试
3. **Findings**：启动时间、内存占用、吞吐量等关键指标
4. **Conclusions**：轻量级高层运行时对 Serverless 的意义与局限

## 报告模板说明（assets/ijoart_template.doc）

模板来源：**IJOART**（International Journal of Advanced Research in Technology），由讲师 renxi 定制，共 6 页。

### ⚠️ 引用格式冲突说明

**冲突内容**：
- 作业要求文档（`README.md` / `assets/Assignment BJTU 26.docx`）第 16 段明确写道：  
  > "use the Harvard Referencing System"
  
- 但提供的 Word 模板（`assets/ijoart_template.doc`）实际使用 **IJOART 编号制**（`[1], [2]` 格式）

**解决方案**：
作业要求同时也说：
> "You should follow the referencing system **in the template** or use the Harvard Referencing System"

由于模板是讲师 renxi 本人最后保存（Last Saved By: renxi），且模板内有完整的编号制引用示例，**应以模板为准，使用 IJOART 编号制**。

### 关键格式规则（以模板为准）

| 项目 | 规范 |
|------|------|
| 引用格式 | 编号制，正文中用 `[1]`, `[2]`, `[3]` 等，**不用** Harvard 作者-年格式 |
| 多引用 | `[1], [2], [3]`，**不用** `[1]-[3]` 范围写法 |
| 字体/行距 | 使用模板内置样式，**不得**手动调整字号或行距 |
| 图表命名 | fig1.eps, fig2.ps … 格式（若有图） |
| 列表 | 正文内少于三项用行内格式；更长的列表改为显示列表 |
| 页面尺寸 | 8.5×11 英寸（Letter），**不要**改为 A4 |

## 参考文献格式（IJOART 编号制）

```
[1] J. Long, H.-Y. Tai, S.-T. Hsieh, and M. J. Yuan, "A Lightweight Design
    for Serverless Function as a Service," IEEE Software, vol. 38, no. 1,
    pp. 75–80, Jan. 2021. doi: 10.1109/MS.2020.3028991.

[2] WasmEdge/WasmEdge, "WasmEdge is a lightweight, high-performance, and
    extensible WebAssembly runtime," GitHub. [Online].
    Available: https://github.com/WasmEdge/WasmEdge. [Accessed: 9-Apr-2026].
```
