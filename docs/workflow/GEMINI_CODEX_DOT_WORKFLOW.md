# Gemini × Codex Dot（Astra Ultra 子代理群）双代理协同工作流

> **适用起点**：`GeminiSilent v1.0.9`（`origin/main` `9cb1b4b`）及后续全部里程碑。
> **核心原则**：**总控与质量把关由 Gemini（Antigravity）负责；工程实现、复杂骨骼数学、C#/GDScript 重构与批量自动化回归由 Codex Dot 派发 `gpt-6.3-astra ultra` / `gpt-6.2-astra ultra` 子代理群并行完成；GitHub 作为全量资料、规格与阶段产物的唯一备份源。**

---

## 一、角色分工矩阵（发挥各自最强项）

| 维度 | Gemini（Antigravity · 总控 / 美术 / 质检） | Codex Dot（纯调度层 · 不亲自干活） | Codex 子代理群（至少 `gpt-6.2-astra ultra`，首选 `gpt-6.3-astra ultra`，不限个数） |
| :--- | :--- | :--- | :--- |
| **定位** | 项目导演、进度判断、工单拆解、视觉创作、独立质检与对外发布把关 | **只做翻译、拆单、并发派发、回执汇总**，严禁本体直接改业务代码或做结论 | 实际干活的高阶主力工程兵团，按无写冲突文件边界并行推进 |
| **核心负责领域** | 1. 里程碑规划与进度判断<br>2. 编写结构化派工单 `WO-NNN`<br>3. 原画/卡面/图标/营火姿态等美术绘制（云端生图管线）<br>4. 独立复跑测试 + **逐帧目视审查 PNG/MP4**<br>5. 维护 `PROJECT_STATE.md` / GitHub 备份与经用户确认后的发版 | 1. 接收 Gemini 工单<br>2. 翻译为多路无冲突子代理指令<br>3. 强制所有子代理使用 `>= gpt-6.2-astra ultra`（首选 `gpt-6.3-astra ultra`）<br>4. 汇总模型/档位、改动清单与实测日志生成回执 | 1. **C# / .NET 9 Harmony 运行时工程**（`BaseLib` 软依赖、营火/地图 Hook、联机同步、反查 `sts2.dll`）<br>2. **Spine 4.2.43 程序化骨骼/曲线/IK 几何数学**（`tools/spine_builder/`）<br>3. **Godot 4.5.1 GDScript / Shader 重构与 60fps 自动化实录脚手架**<br>4. **全套单测与回归验证**（4 套 C# 测试 + Python 测试 + PCK 校验） |
| **禁区** | 不盲信子代理文字汇报，视觉产物必须亲自 `read_file` 目视审核 | **禁止亲自写业务代码/直接审大段源码/绕过子代理干活** | 禁止推送 `origin/main`、禁止发 GitHub Release、禁止上传 Steam 创意工坊、禁止写本地 Steam `mods/` |

---

## 二、Codex Dot 双端配置（Desktop UI + CLI Profile 一致锁定）

### 2.1 Codex Desktop 自定义指令（复制到 `Codex 设置 → 个性化 → 自定义指令 → Dot → 编辑`）

```text
就算是只有单项核查、代码修改、源码分析或测试任务，处理任何工作和任务时必须开启子代理完成全部实际工作，子代理数量不限（可按无文件冲突边界并发开启多路子代理）。所有子代理的模型与推理档位最低必须为 gpt-6.2-astra ultra，默认首选 gpt-6.3-astra ultra（严禁降级使用 low/medium/high 或低阶模型）。Dot 本体绝对不亲自写代码或直接分析执行，只负责将对话或总控工单翻译成清晰的子代理提示词、传递给子代理、以及汇总传递子代理的回答、修改文件清单与实测验证证据。在 GeminiSilent 项目中必须遵守 affects_gameplay=false、零版本硬锁、严禁剧透隐藏斩杀、严禁擅自推送 main/发版/写本地 Steam mods 目录，最终质量由总控 Gemini 审核签收。
```

### 2.2 本机 Codex CLI 配置（供 Gemini 通过 `tools/dispatch_dot.ps1` 直接控制）

- **全局底层兜底**（`~/.codex/config.toml`）：
  - `[features]` 开启 `multi_agent_v2 = true`
  - `[agents]` 锁定 `max_threads = 24`、`max_depth = 2`、`default_subagent_model = "gpt-6.3-astra"`、`default_subagent_reasoning_effort = "ultra"`、`job_max_runtime_seconds = 1800`
- **专属调度 Profile**（`~/.codex/dot-astra.config.toml` + `~/.codex/dot-astra-instructions.md`）：
  - 通过 `codex exec -p dot-astra` 调起，Dot 本体使用 `gpt-6.3-astra (medium)` 做高速精准翻译与派单，所拉起子代理默认全部继承 `gpt-6.3-astra ultra` 且被指令硬约束不低于 `gpt-6.2-astra ultra`。

---

## 三、标准交接路线与 GitHub 备份闭环

```text
[Gemini 总控]
  │ 1. 编写工单 work/dispatch/orders/WO-NNN.md（范围 / 独占文件 / 禁区 / 验收命令）
  ▼
[tools/dispatch_dot.ps1 -OrderFile ... -Worktree C:\Users\13531\.codex\worktrees\gs-b06-next\GeminiSilent]
  │ 2. 调用 codex exec -p dot-astra（在隔离分支 wip/b06-next 运行，绝不碰 main）
  ▼
[Codex Dot 纯调度层]
  │ 3. 并发派发多路 gpt-6.3-astra ultra / gpt-6.2-astra ultra 子代理（不限个数）
  ▼
[回执与遥测]
  │ 4. 输出 work/dispatch/receipts/WO-NNN-receipt.md + work/dispatch/logs/WO-NNN.jsonl
  ▼
[Gemini 独立质检与进度判断]
  │ 5. 校验子代理模型遥测(>= 6.2-astra ultra) + 审 git diff + 独立重跑全套测试 + 亲自目视审核 PNG/MP4
  │    - 不合格：发返工工单 WO-NNN-r2 退回 Dot
  │    - 合格：更新文档与阶段验收记录，立即推送备份至 GitHub wip/* 分支
  ▼
[用户最终签收后]
  │ 6. 仅由 Gemini 执行合入 origin/main、打 Tag、GitHub Release 与 Steam 创意工坊增量推送
```

### 隔离 Worktree 与分支约定
- **当前开发隔离目录**：`C:\Users\13531\.codex\worktrees\gs-b06-next\GeminiSilent`
- **开发分支**：`wip/b06-next`（从 `origin/main` `v1.0.9` `9cb1b4b` 干净切出）
- **GitHub 备份规则**：
  - 每个工单验收通过后，立即 `git commit` 并推送至 `origin/wip/b06-next`（确保资料、设计规范、代码与测试结果实时云端备份，不丢进度）；
  - `work/` 下的大体积临时日志与渲染缓存保持 `.gitignore` 隔离；所有**持久技术规范、决策记录、工作流文档、代码与轻量化验证报告**提交进 Git 仓库并推送备份；
  - 未经用户显式签收，绝不向 `origin/main` 合并或向 Steam 创意工坊推送。

---

## 四、`v1.0.9` 之后的近期工程排期

1. **`WO-001`（首期双线并行起手包 — 验证 Dot + Astra Ultra 多代理链路）**：
   - **`WO-001A`（运行时防呆热修）**：重构 `ModEntry.cs` 与 `GeminiSilentConfig.cs` 实现 `BaseLib` 软依赖优雅降级——当玩家未订阅或排查冲突时误关 `BaseLib`，模组仍以默认配置完整加载全部 Harmony 外观与演出（仅跳过 BaseLib 设置面板注册并记录清晰提示），彻底根治今日 Steam 评论区反馈的「显示加载成功却不生效」痛点，并补齐自动化回归测试。
   - **`WO-001B`（下一批主线前期调研）**：并行反查 `sts2.dll` 中地图路线角标（`NMapNode` / `MapMarker`）与营火休息界面（`NRestSiteRoom` / `NRestSiteCharacter` / 休息・锻炼・添火・回忆等互动触发机制），产出精确技术与美术交接规范 `docs/b06-map-campfire-tech-spec.md`。
2. **`WO-002`（跨代理接力：Gemini 绘图 → Codex Dot 动画/Hook 实装 → Gemini 目视验收）**：
   - Gemini 按 `WO-001B` 精确规格制作高对比度地图路线角标与营火互动（锻炼/添火）美术部件；
   - Codex Dot 派发 Astra Ultra 子代理完成 Godot 4.5.1 营火互动演出脚本、C# 无侵入 Hook、多人营火镜像回归与 60fps 实录；
   - Gemini 逐帧目视验收并备份 GitHub，待用户签收后发版。
3. **`WO-003`（中期工程质量与动作深化）**：
   - 拆分 `hakimi_cinema_auras.gd` 工程债、深化 `card_backflip` 等高关注动作、推进下一波水彩卡面与高抓取率特效迭代。
