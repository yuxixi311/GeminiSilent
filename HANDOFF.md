# Handoff: GeminiSilent Teamwork 1 封版交接 → `mode 制作的 teamwork 2`

**Project root:** `E:\WorkSpace\GeminiSilent`  
**Checkpointed:** `2026-12-10 00:58 +08:00`  
**Git state:** branch `main` (pre-sync HEAD `767f9185a3ead86a4eec8a077e1bd9df7b1ef432`, synced immediately in Teamwork 1 Milestone Commit — verify live commit via `git log -n 3` & `git status`; `git ls-files work/` == `0`; note `.gitignore` intentionally ignores generated `godot/GeminiSilent/gemini_silent/skeleton/hakimi.{png,atlas,spine-json}`, `work/`, `staging/`, and `.godot/`).

## Objective and acceptance criteria

- **Teamwork 1（已完成并正式封版）**：为 *Slay the Spire 2*（`v0.114.0`, Godot `4.5.1` + .NET 9 + Spine `4.2.43` + `BaseLib v3.4.9`）的静默猎手完成「哈基米 / Gemini猫娘」视觉与战斗演出核心垂直切片：Gate #1 + Phase 1 v2 首批 10 张满血卡面 + Gate #2A 战斗母版 + Gate #2B+ 75 件纯净原画双系统解剖拆件 + Gate #2C v3 旗舰骨架（110 骨/96 槽/16 零翻转网格/26 枚 Page-2 原生炫彩特效/17 套灵动反差派动画/4 重幻彩分身/5 组炫彩粒子）+ 4-Pack Steam 1:1 部署 + 终极审核层 Gate B R65 `✅ APPROVE` + 用户正式 **「确认封版」**。
- **Teamwork 2（待用户确认后启动）**：以 **Macro Multi-Subagent Teamwork Coordinator（多子代理宏观调控模式）** 承接全部已封版资产与治理宪法，在获得用户明确确认选定模块优先级后，按三层独立治理架构推进后续模块（模块 A 剩余 108 张卡面分批制图 / 模块 B 118+ 全卡动作路由与 SFX / 模块 C 遗物·能量·选人·Cut-in·处决大招 / 模块 D 文本精修·实机回归·Steam 创意工坊发布）。
- **接手首要门禁**：新对话 `mode 制作的 teamwork 2` 必须先读取文档并核对 Git 状态，向用户汇报已对账的 Teamwork 1 封版基线、确认已吸收全部 14 大类踩坑与监管要求、提出 Teamwork 2 多子代理协作方案与候选工作模块，**然后停止并等待用户明确确认后，方可修改任何文件或启动生产**。

## Current state

**Implemented（已验证、已封版）**

- **Gate #1 & Phase 1 v2 首批 10 张核心卡面**：`godot/GeminiSilentCards/gemini_silent/cards/`（10× `1000×760` HD + 10× `500×380` Atlas，无损 WebP `VP8L`，0 Mipmap，Type 1–4 构图 + 深星夜底局部流派高光），已打入 `GeminiSilentCards.pck`。
- **Gate #2A 战斗母版（`D-006`）**：`work/previews/gate2a_combat_master/hakimi_combat_3q_right_master.png`（`2304×2304`, SHA `ba0e9d6582db8471`）与 `_4k.png`（SHA `13e70b327456f88a`），Git 预览 `docs/approved-previews/combat_master_3q_preview.jpg`（SHA `4506877614899f54`）。
- **Gate #2B+ & D-008 75 件纯净原画双系统拆件与双页图集**：
  - `godot/GeminiSilent/gemini_silent/skeleton/hakimi.png`（`4096×2048`, SHA `108444f05dca543e`，`.gitignore` 忽略，源件锁定在 `work/gate2b_parts/`）
  - `godot/GeminiSilent/gemini_silent/skeleton/hakimi_normal.png`（`4096×2048`, SHA `cc6774d3bab8c1df`，19/19 面部纯平 `(128,128,255)`，已入 Git）
  - `godot/GeminiSilent/gemini_silent/skeleton/hakimi_vfx.png`（`2048×2048`, SHA `e7fff513df67fd80`，26/26 原生 Page-2 精灵含 `7.7:1` 针尖冰晶飞刀，已入 Git）
  - `work/gate2b_parts/atlas/hakimi_parts_atlas.webp`（SHA `5b54a73f5173f62a`，真无损 `VP8L` `max_diff=0`）
- **Gate #2C v3 旗舰战斗骨架、着色器、演出脚本与 C# 补丁（`D-008`）**：
  - `tools/spine_builder/build_hakimi_spine.py` + `tools/spine_builder/hakimi_animations.py`：生成 Spine `4.2.43`（`110` 骨骼 / `96` 槽 / `16` 零翻转网格 / 100% 保体积球铰双膝 / 深埋零切裂双耳 / `arm_r_upper ∈ [-28°, +30°]` / `17` 套灵动反差派动画）。
  - `godot/GeminiSilent/gemini_silent/scripts/hakimi_director.gd`：`is_instance_valid` 铁律护栏、4 重实时半透明幻彩分身、5 组 `CPUParticles2D`、Steam Deck 3 档画质、R51-D5 眼动限幅。
  - `godot/GeminiSilent/gemini_silent/shaders/hakimi_rim_light.gdshader`（Page-2 `< 3000.0` 法线旁路 + `rim_prismatic_overdrive`）、`hakimi_ghost_holo.gdshader`（`cel_tone >= 0.72` + 宽阶梯错位）、`hakimi_card_frame.gdshader`（无 `COLOR` 双乘 Bug）。
  - `src/GeminiSilent.Mod/`：`ModEntry.cs`、`CardPortraitPatch.cs`、`CreatureVisualsPatch.cs`、`CardActionPatch.cs`、`LocalizationPatch.cs`（`.NET 9 Release` `GeminiSilent.dll` SHA `119a2243dcaae8cf`, `"affects_gameplay": false`）。
- **4-Pack 构建部署与终极展示产物**：
  - `staging/` vs `D:\SteamLibrary\steamapps\common\Slay the Spire 2\mods\`：**9/9 文件 SHA-256 1:1 匹配**（`GeminiSilent.pck` `df7a9201d7486faa` `11.93 MB`）。
  - 60fps 旗舰演示片 `work/previews/gate2c_spine/hakimi_gate2c_60fps_showcase.mp4`（SHA `e83977e316814ee5`, `1440×860 @ 60fps`, `37.033s`, CPU `0.16ms/f` / GPU `0.11ms/f`）、审验大盘 `gate2c_01_official_7anims_keyframes.jpg`（`ef6ddf92077418a7`）与 `gate2c_02_10cards_rimlight_and_rig_audit.jpg`（`cd041fd6d9cbb542`）、升级桌面审阅器 `work/previews/launch_hakimi_reviewer.bat`。
- **治理与交接文档**：`docs/teamwork2-optimization-and-governance-plan.md`（14 大类踩坑经验 + 三层治理宪法 + Teamwork 2 调度蓝图）、`AGENTS.md`（新增 §4）、`DECISIONS.md`（`D-008` 封版）、`PROJECT_STATE.md`、`HANDOFF.md`。

**In progress / unfinished（留待 Teamwork 2 经用户确认后开展）**

- `GeminiSilentCards` 剩余 **108 张** 静默卡面尚未开始生产（受用户硬门禁约束：未经用户确认不得启动批产）。
- `GeminiSilent` 剩余 108+ 卡牌的数据驱动动作原型路由与自制/CC0 战斗 SFX 尚未接入。
- `GeminiSilentIcons`（静默专属遗物图标+描边、能量图标、选人立绘、悬停 Cut-in、处决大招 `.ogv`/`.wav`）目前仅为骨架。
- `GeminiSilentText` 仅完成角色名「哈基米」与核心基础项，完整选人台词/时间线/事件二创文案待扩展。
- Steam Deck 实机真机压测与 Steam 创意工坊正式发布说明/预览包装待 Teamwork 2 后期完成。

**Known issues and uncertainties**

- **Git 忽略的本地骨架生成件**：`.gitignore` lines 20–22 故意忽略 `godot/GeminiSilent/gemini_silent/skeleton/hakimi.{png,atlas,spine-json}`，而本机 `E:\WorkSpace\GeminiSilent` 已完整保留封版原件及 `work/gate2b_parts/` 源资产；若未来在另一台机器克隆仓库，需同步 `work/gate2b_parts/` 后重跑 `build_hakimi_spine.py`（不可从空目录直接打包）。
- **云端 Gemini API 偶发 `503`**：高并发时段调用 `gemini-3-pro-image` 可能返回 503；调用脚本需保留指数退避重试，且**严禁打印或日志输出 `GEMINI_API_KEY`**。
- **尚未由用户在游戏内长时间实战压测**：Gate #2C v3 已通过 Godot `4.5.1` 无头全栈冒烟与 60fps 真实 GPU 录片，仍建议提醒用户在 *Slay the Spire 2* 实机体验 1–2 局确认手感后反馈微调需求。

## Key files

| Path | Role | Current relevance |
| --- | --- | --- |
| `AGENTS.md` | 项目工程与三层治理宪法（含新增 §4） | **Teamwork 2 必读第一文件**；不可违反的硬红线 |
| `docs/teamwork2-optimization-and-governance-plan.md` | Teamwork 1 14 大类踩坑经验 + 治理细则 + Teamwork 2 调度蓝图 | **Teamwork 2 必读核心方案**；所有子代理 prompt 须继承 |
| `DECISIONS.md` | 持久化架构与资产指纹台账（`D-001 ~ D-008`, `P-001 ~ P-003`） | 核查所有已封版 SHA-256、视觉真理与退役管线 |
| `PROJECT_STATE.md` | 项目当前总状态快照 | 对齐阶段里程碑与后续工作流 |
| `docs/color-and-style-spec.md` | 配色、HSV 与 §5 头身比/解剖/0.5s 语义红线 | **§§2–4 受保护严禁擅改** |
| `docs/card-and-action-design-guide.md` | 118 张卡面 Type 1–4 构图与动作设计指南 | 模块 A / B 导演层核心参考 |
| `tools/spine_builder/build_hakimi_spine.py` & `hakimi_animations.py` | Spine `4.2.43` 110 骨/16 网格/17 动画生成器 | 已封版基线；扩展新动作时严守球铰膝/零翻转/刃尖 `+X` 断言 |
| `godot/GeminiSilent/gemini_silent/scripts/hakimi_director.gd` | 演出导演脚本（4 分身/5 粒子/Steam Deck 三档） | 模块 B 扩展 118 卡路由与状态联动的核心脚本 |
| `src/GeminiSilent.Mod/Patches/*.cs` | Harmony 零侵入补丁（卡面/骨骼/动作/本地化） | 模块 B/C/D 新增 Hook 须遵守联机隔离与 BaseLib 开关 |
| `tools/build_and_deploy.ps1`、`tools/art_qc.py`、`tools/verify_pck.py` | 4-Pack 一键构建部署与自动化质检门禁 | **`art_qc.py` 与 `verify_pck.py` 受保护严禁篡改** |
| `work/qa/audit_gate_b_r65.md` | Gate #2C v3 终极审核层 Gate B R65 通过报告 | Teamwork 1 封版终审完整法证证据（仅本地 `work/`） |

## Constraints and important implementation details

- **三层独立治理 + 双门禁 + 低成本快审门**：导演（Layer 1）→ 终极审核层（Layer 3 `ultimate_auditor`，**严禁降级模型**，Gate A 前置审 + Gate B 6 区零盲区全扫）→ 制作（Layer 2）；先出低成本 1K 小样/裸动作速览经用户确认，再投高成本精绘/全特效。
- **Coordinator 必须亲自 `read_file` 过目视觉成品**，严禁盲转子代理文字结果；单资产连续 3 次 `REJECT` 必须暂停并向用户上报方案。
- **唯一主力美术管线**：云端官方 Gemini API（`gemini-3-pro-image` 主力 + `gemini-nano-banana-2.1` 快草稿）+ 纯 Lanczos 2× 超采样（`0%` RealESRGAN）；**本地 SDXL 主生图与 `v2` LoRA 已永久退役**。
- **面部与骨骼铁律**：`0` 枚代码/PIL 手绘嘴型（严守纯净原画双系统面部架构）；严禁开启 `include_shoulder` 与宽带 50/50 膝部 LBS；全动画强制 `arm_r_upper ∈ [-28°, +30°]`、`0` 翻转网格三角形、攻击/施毒刃尖 `+X` 外指、真实重心力学与 STS2 机制精准对齐。
- **零玩法侵入与合规**：`"affects_gameplay": false`；免费非商业同人署名 **ZipZipPipe（胖次狐）**，声明非 Google/Mega Crit 官方，0 抄袭 `ClaudeFool`；Godot 4 `is_instance_valid` 铁律；本地玩家联机隔离；BaseLib 全模块开关；Steam Deck 3 档预设；`work/`、大模型权重、版权文件严禁入 Git；严禁输出 `GEMINI_API_KEY`。
- **只读封版保护**：未经用户明确授权，禁止修改已封版 Gate #2A 母版、Phase 1 v2 10 卡、Gate #2B+/#2C v3 锁定拆件/图集，以及 `tools/art_qc.py`、`tools/verify_pck.py`、`docs/color-and-style-spec.md` §§2–4。

## Decisions and rejected approaches

- **退役本地 SDXL 主管线、`v2` LoRA 与 RealESRGAN**：因发色偏天蓝、胸衣串白、武器崩坏与 AI 锐化伪影永久停用，全面切换云端官方 Gemini API + 纯 Lanczos 2×（`DECISIONS.md` `D-003`、`D-006`）。
- **淘汰代码/PIL 手绘嘴型与微拆硬拧大表情**：因用户判定“与眼睛不在同一图层、毫无情绪”及 `#06` 脸崩，锁定纯净原画双系统面部架构，大情绪一律切 System 2 原生整脸（`D-007`、`D-008` A1）。
- **淘汰宽带 50/50 膝部 LBS 与 `include_shoulder` 混合**：因 `cos(Δθ/2)` 膝部吸管塌陷与 8–12 个裸肩翻转三角背面剔除，改用 100% 保体积内切圆球铰双膝 + 禁用 `include_shoulder` + `arm_r_upper ∈ [-28°, +30°]`（`D-008`）。
- **淘汰高成本盲画/盲合成重特效模式**：改用「两段式低成本快审门 + 三层独立治理 + 6 区零盲区审计」（`D-008`、`docs/teamwork2-optimization-and-governance-plan.md`）。

## Evidence: commands and results

| Command / check | Result | Scope or caveat |
| --- | --- | --- |
| `dotnet build src/GeminiSilent.Mod/GeminiSilent.Mod.csproj -c Release` | Passed (`0 Error / 0 Warning`) | `GeminiSilent.dll` SHA `119a2243dcaae8cf` |
| `python tools/verify_pck.py staging` | Passed (`4/4 PASS`) | `GeminiSilent.pck` `df7a9201d7486faa` (`11.93 MB`), 0 raw PNG bloat |
| Steam `mods/` vs `staging/` SHA-256 核验 | Passed (`9/9 1:1 MATCH`) | 已部署至 `D:\SteamLibrary\steamapps\common\Slay the Spire 2\mods\` |
| Godot `4.5.1` 无头冒烟 `work/gate2c_vfx_kit/smoke_gate2c_v2.gd` | Passed (`EXIT=0`) | 4/4 PCK / 110 骨 / 96 槽 / 17 动画 / 10 卡 / 4 分身 / 5 粒子 / Tier 0–2 |
| `hakimi_gate2c_60fps_showcase.mp4` 实机 GPU 录制 | Passed (`e83977e316814ee5`) | `1440×860 @ 60fps`, `37.033s`, CPU `0.16ms/f` / GPU `0.11ms/f` |
| Ultimate Auditor Gate B R65 (`work/qa/audit_gate_b_r65.md`) + 用户签字 | Passed (`✅ APPROVE` + 「确认封版」) | 6 区零盲区全扫通过，17/17 动画 0 翻转三角 |
| `git ls-files work/` | Passed (`0` files) | 工作区大文件与第三方参考图 100% 隔离于 Git |

## Recommended next steps

1. **接手对账（只读）**：在 `E:\WorkSpace\GeminiSilent` 读取 `AGENTS.md`、`HANDOFF.md`、`DECISIONS.md`、`PROJECT_STATE.md` 与 `docs/teamwork2-optimization-and-governance-plan.md`，执行 `git status` 与 `git log -n 3` 确认远程同步基线。
2. **向用户汇报并等待拍板（硬停靠点 — 严禁跳过）**：简要确认已承接的 Teamwork 1 封版基线与全部 14 项经验/治理要求，展示 Teamwork 2 的多子代理架构（`art_card_director` / `card_art_producer` / `spine_vfx_producer` / `runtime_csharp_engineer` / `ultimate_auditor`）及候选模块（A 剩余 108 卡 / B 118 卡动作路由与 SFX / C 遗物·能量·选人·Cut-in·处决 / D 文本·回归·创意工坊发布），**明确询问并等待用户确认启动范围与优先级后，再开启 Teamwork 2 实质开发**。
3. **获得用户确认后按标准 6 步闭环推进**：按选定模块组建对应三层子代理，严守 Gate A → 低成本快审门（用户签字）→ 制作与自动化校验 → Gate B 6 区全扫 → Coordinator `read_file` 目视复检 → 用户验收 → GitHub 阶段提交。

## Completion check

- Teamwork 2 每一阶段交付前必须同时满足：`ultimate_auditor` Gate B 6 区零盲区全扫 `✅ APPROVE`、Coordinator 亲自 `read_file` 目视确认、`tools/verify_pck.py staging` 4/4 PASS、Godot `4.5.1` 无头冒烟 `EXIT=0`、`git ls-files work/` == `0`，以及用户明确签字确认。
