# GeminiSilent v1.1.0 · [WO-007 皮肤管理器复验](docs/workflow/WO-007-skin-managers.md)

> **v1.1.0 发布交接**　作者已签收 RC17（`e3402be`）。[GitHub 手装版](https://github.com/yuxixi311/GeminiSilent/releases/tag/v1.1.0)与[创意工坊](https://steamcommunity.com/sharedfiles/filedetails/?id=3856169758)共用七个文件。手装 ZIP 只改发布文件名，包内单个 `GeminiSilent` 目录。旧四目录会使 Gurio 选人列表缺项，升级前请移出 `mods` 备份，勿叠加解压或与订阅并用。BaseLib 改为可选，使用 Spire Mentor 时保留。工坊物品 `3856169758` 仅解除子项 `3737335127`，[发布器说明](tools/SteamWorkshopPublisher/DEPENDENCY.md)列出回读与异常处理步骤。

> **前序记录**　[WO-006 双分支基线](docs/workflow/WO-006-dual-branch.md) 保留当时的四目录手装数据。当前安装方式见 [README](README.md)。另见 [WO-005 复验](docs/workflow/WO-005-receipt.md) 和 [WO-006 首轮验收](docs/workflow/WO-006-receipt.md)。

> **管理器实测结果**　每次只加载一款管理器，置于 GeminiSilent 之前。Sts2SkinManager 0.28.0 在正式版与 Beta 均可选静默猎手 → GeminiSilent，保存后重启生效。Gurio Skin Changer 1.0.19.11 原版在正式版可于选人页切换，已进入第二回合。Beta 同版下拉失效、首回合卡住，未装哈基米也能复现。Beta 推荐 Sts2SkinManager 或单独启用哈基米。实验适配版与兼容桥不计入原版验收。以下为早期快照。

**Project root:** `C:\Users\13531\.codex\worktrees\gs-b06-next\GeminiSilent`（`git rev-parse --show-toplevel` 已核验；主仓 `E:\WorkSpace\GeminiSilent` 处于 `main` 并保留 65 份早期水彩 WIP）
**Checkpointed:** `2026-12-26 15:05 +08:00`
**Git state:** 活动开发分支 `wip/b06-next`（基于 `origin/main` `v1.0.9` `9cb1b4b`），已完成并由用户签收 `WO-001R`、`WO-002R1–R10`、`WO-003A` 与 **轨 1 `WO-003B`（S1 `bfd8d5a` / S2 `15c5391` / R2 `c45b919` / R3 `4898ab8`）**；提交推送后与 `origin/wip/b06-next` 齐平、工作树 `0` 脏文件、`git ls-files work staging release/steam_workshop/content` == `0`。

> **防剧透说明**：本仓库公开。游戏内存在未在公开玩家文案中宣传的隐藏彩蛋斩杀演出；本文不写其名称与触发条件，查阅实现请看内部 `DECISIONS.md` 与 `src/GeminiSilent.Mod/Patches/KillShowPatch.cs`。

---

## Objective and acceptance criteria

推进 **`GeminiSilent v1.1.0` 大更新**（合并交付，不零散发版），用户已于 `2026-12-24` 明确拍板以下路线与边界：
1. **已签收前序里程碑，跳过本地临时测试包**：`WO-002R10` 营火真实场景适配已获用户正式签收（`可以`），用户明确当前**不需要**先打本地测试包（`不需要`），直接推进后续返工。
2. **严格执行顺序（`按轨123处理`）**：
   - **轨 1（✅ 已签收 · `WO-003B` @ `4898ab8`，`D-039`）**：常驻能力 / 状态特效精准返工 + `hakimi_constellation.gd` 六模块单向 DAG 拆分 + 清理 `3.35 MB` 零引用死资产 + 补齐 2 项临时 Buff 别名，已通过全 35 项+6 组叠压与 10 动作 60Hz 双刃零丢失冷验并获用户签收（**注：用户明确将 `鬼祟 (sneaky)` 的进一步重塑记入下一版本 `v1.1.1+` 待办**）。
   - **轨 2（✅ 已签收封版 · `WO-004` · `D-040`–`D-046`）**：已完成全部 `92 / 92` 张活跃静默卡（`91` 静默池 + `1` `token/shiv`，`184 / 184` 无损 RGB PNG、`0` `.import` 改动），先后完成大主体克制精修、`#49` 极净重绘、高张力回补、全套 `M1` 边缘保护净肤、四卷五维深审收官、最终 9 卡撞姿拆离与柔雅水彩道具化，以及先古神话进化卡 `#91 压制` 电影级贴地仰望重构（方案 F v2，完全对齐左右腿原设袜饰，`FlatN 0.99`），全套均达 `Score 9.96 / Quiet 46.4% / Glit 5.7% / FlatN 1.34 (Max 2.29)`，完整备份 `origin/wip/b06-next`；OpenAI `gpt-image-2.6-sunburst` 累计总支出 **`\$15.01 / \$50.00`（`30.0%`）**。用户已正式签收轨 2，现已进入轨 3 `WO-005`。
   - **轨 3（`WO-005`）**：补齐高抓取常规无色卡演出（基于 `docs/batch-04-seal-audit.md` 66 张无色池）+ 根治首次施毒/匕首雨/先制打击起手长帧与退出阶段非零资源计数/工作线程告警 + **手牌快速辨识辅助「方案 B3 · 克制融合（100% 统一星夜紫底 + 最外圈极细微光 + 深宝石牌匾 + 按原画框轮廓像素贴合的 `4px` 下沿细光带）+ 保留原版 3 类字标（`攻击/技能/能力`）」（BaseLib 开关，`D-041`）** + **纳入 2026-12-25 Steam 创意工坊社区巡检 3 项实机高优修复**：① 正式版 `v0.111.1` 与 Beta `v0.115.0` 跨版本兼容（`ModEntry` 逐补丁 `try/catch` + `ReflectionTypeLoadException` 隔离 + 评估 4 子目录分清单替代 `extra_pcks`）；② 主流皮肤管理器适配（`皮肤切换器-Skin Changer 3787302680` / `Sts2SkinManager`，解决被覆盖及列表不可见问题）；③ 每次战斗进场加载卡顿优化（强引用缓存 `43.5 MB` `hakimi_skel_data.tres` 与静态贴图/路由、开局预热、`GhostClone` 懒加载与骨架瘦身评估）。
   - **轨 4（`WO-006`）**：真机 BaseLib 三态（缺库/先加载/晚加载）、1P + 2–4P 联机、1080p & 1280×800（Deck）实机回归，经用户显式签收后合并 `origin/main`、发布 GitHub Release `v1.1.0` 与 Steam 创意工坊 `3856169758`。
3. **永久不变红线**：`"affects_gameplay": false`；零版本硬锁；免费非商业署名 **ZipZipPipe（胖次狐）** + 非 Google / 非 Mega Crit 官方声明；斩杀动画在 `v1.1.0` **维持 `v4.7` 不替换**；零剧透、零 `U+2726` 字形。

---

## Current state

**Implemented（已上线 · `origin/main` `9cb1b4b` + Steam 创意工坊 `3856169758`）**
- **`v1.0.9` 公开稳定基线**：含 `v1.0.3–v1.0.7` 全量基础体验、4 套受击/全挡反应、紫色飞牌星轨、Batch 3 64 状态辨识（`hakimi_constellation.gd`）、Batch 4 92 张本职+小刀战斗演出、`v1.0.8` 21 套腿膝网格与脸颊/发梢净修、以及 `v1.0.9` 全 87 段零抽帧表情与自然随动、74 动作右肘封口、腿色校准、联机队友静默默认同步（`ReplaceTeammateSilent = true`）与跨层 `Reparent` 全路径死亡动画修复。

**Implemented & Verified on `wip/b06-next`（已验收签收并备份至 GitHub，未合并 `main` / 未部署 `mods/`）**
- **`WO-001R`（`610458a`，回执 `docs/workflow/WO-001R-receipt.md`）**：移除两份清单对 `BaseLib` 的硬依赖（`dependencies: []`），重构 `ModEntry.cs` 与 `BaseLibConfigBridge.cs` 支持无 BaseLib / 先加载 / 晚加载任意顺序与旧配置继承（`SettingsUi 140/140 PASS`）。
- **`WO-002R1–R10`（`309a403`，回执 `docs/workflow/WO-002R10-receipt.md`，用户已签收）**：
  - 完整落地全部 **11 项营火实机互动**（10 套零复用大胆立绘姿势 + 2 套睡姿、多段破壳+翼猫 `HATCH`、三幕作画 `EVOLVE`、动漫暗黑搞笑漫画特写 `MEND`、黑魂 3 风格 `BONFIRE LIT` 金字横幅、11 份 44.1kHz 真立体声重制 WAV）。
  - 完成真实 STS2 `NRestSiteRoom` 场景标定（`0.380003×` 实机倍率）：接地舞台缩放 `ReactionStage` 对齐原版静默 `264.1px` 身高（站姿 `255–275px`、`COOK` `202.6px`、后排 `0.93×` 景深）、高清原生 `44px/72px` 自适应字号 + 四席联机防撞（51,120 对气泡与 335,928 项顶栏/标题/选项/聚焦说明校验 `0` 重叠）+ 纯 `u_time` 篝火暖光着色器 `hakimi_campfire_reaction.gdshader` 与落地阴影 `b06_vfx_ground_shadow.png`。
  - 全套 5 组自动化回归 **`2,347 / 2,347 PASS`**（`.NET 9 Release` `0W/0E`），Godot 4.5.1 10 轮×11 动作 `0` 泄漏。
- **`WO-003A` 只读全检完成（归档 `docs/workflow/WO-003A-audit.md` + `docs/workflow/WO-003A-metaphor-gate.md`）**：
  - 真实 Godot 4.5.1 + Spine 4.2 GPU 渲染全 35 项静默单开拼板 + 6 组多态叠压（32 次同相位撤除），保留 10 项精品并精准锁定 3 类缺陷（紫布撞脸 5 项、蚂蚁微粒/消失项、脚底同款紫水洼高价值态）。
  - 产出 `hakimi_constellation.gd`（5,247 行 / 168 定义 / 176 字段）六模块单向 DAG 拆解蓝图。
  - 补全 `sts2.dll` 只读缺口核查（61/61 核心已映射 + 2 项临时 Buff 别名 `TemporaryDexterityPower`/`TemporaryThornsPower`）与 `3.34 MB` 零引用死资产清单（4 PNG + 5 Shader，均 `prod=False, test=False`）。
- **本机磁盘大清理完成**：安全清理旧已上线 worktree、退役 SDXL 模型/torch、历史录屏归档 `E:\WorkSpace\GeminiSilent-Media` 等共计 **`162.65 GB`**（`E:` 从 `1.47 GB` 升至 **`129.29 GB` 可用**，`C:` 升至 **`226.32 GB` 可用**）；全工具链与核心母版 100% 完好。

- **`WO-003B`（S1 `bfd8d5a` → S2 `15c5391` → R2 `c45b919` → R3 `4898ab8`，回执 `docs/workflow/WO-003B-{S1,S2,R2,R3}-receipt.md`，用户已签收 `D-039`）**：
  - 将 5,247 行 `hakimi_constellation.gd` 无损拆分为 6 个平铺单向 DAG 模块（保留原 `uid://bydel40rtbtvg`），清理 `3.35 MB` 9 份零引用死资产，新增 `TemporaryDexterityPower` / `TemporaryThornsPower` 别名。
  - 新绘 6 份无黑晕绘本 `vfx_hd/` 贴图（含 `hakimi_wraith_lunar_dial.png`、`hakimi_status_motifs_{a,b}.png`、`hakimi_abrasive_briar_hd.png`、`hakimi_sneaky_shadow_cat.png`、`hakimi_corrosive_wave_hd.png`），扩展 `hakimi_rim_light.gdshader` 三相位本体着色，完成全 35 项常驻状态视觉返工与 R3 6 项精准构图收口（前层腰链怀表、86° 五刃新月刀扇、左翼次元刀隙+出鞘星刃、黑曜石脚底暗影池、双步 `Transform2D` 剑脊紧贴绯金烈焰鞘、贴腰触媒小瓶）。
  - 全 5 组回归 **`2,356 / 2,356 PASS`**（`.NET 9 Release` `0W/0E`）、29 冻结态 174 对逐像素 `0 px` 漂移、10 动作 60Hz 双匕首 `2,082 / 2,082` 零丢失、全主矩阵绘层 `0.00%` 遮脸。
  - **下一版本延后待办（`D-039`）**：用户对 `鬼祟 (sneaky)` 仍不满意，已明确登记至 `v1.1.1+` 下一版本继续重塑，不阻塞当前 `v1.1.0`。

**In progress / unfinished**
- **当前状态**：轨 2 `WO-004`（档 D 全 92/92 卡，含 `#91 压制` 方案 F v2 先古重构）已正式获用户签收封版并备份至 `origin/wip/b06-next`；当前正在执行 **轨 3 `WO-005`**（通过 Dot 派发 `>= gpt-6.2-astra ultra` 子代理群并行推进）。
- 轨 4（`WO-006` 实机三态/联机/Deck 终验与发版）及下一版本 `v1.1.1+` 的 `鬼祟 (sneaky)` 特效继续重塑待轨 3 验收后推进。

**Known issues and uncertainties**
- **真机实装边界（Unverified）**：`WO-001R`（真机三态 BaseLib）与 `WO-002R10`（真机 4P 营火房间与原生 UI 字体）仅通过独立离线测试与精确数值重建 GPU mock 验证，按用户决策延至轨 4 `WO-006` 统一真机实测。
- **主仓 `E:\WorkSpace\GeminiSilent` 留存 65 份早期 WIP**：停留在旧 `main (29e36f6)`，内含已获用户认可的新版水彩《致命毒药 A》与《生存者》（`godot/GeminiSilentCards/gemini_silent/cards/{atlas,hd}/silent/{deadly_poison,survivor}.png`）及备份 `work/backups/kill_show_v4_7`、`work/backups/cards_v1_0_2`、`work/refs/`、`work/previews/gate2a_combat_master/`。轨 2 开工时可直接从中提取已认可水彩《致命毒药》《生存者》接入 `wip/b06-next`，**切勿在主仓误执行 `git reset --hard` 或 `git clean`**。
- **外部 `image-generator` 限流规避**：单次并行调用勿超过 `1–2` 个生图子代理（3+ 并行偶发 `HTTP 503`）。

---

## Key files

| Path | Role | Current relevance |
| --- | --- | --- |
| `docs/workflow/WO-003A-metaphor-gate.md` | 轨 1 视觉意象确认门 + 死资产/DLL 补全审计 | **Teamwork 4 第一顺位入口**，等用户拍板 A/B 即开干 `WO-003B` |
| `docs/workflow/WO-003A-audit.md` | Dot 35 能力 GPU 量化表 + 5,247 行六模块拆解蓝图 | `WO-003B` 切片 1 拆分的逐行/逐函数/逐字段施工蓝图 |
| `docs/workflow/WO-002R10-receipt.md` | 已签收营火实机适配完整验收回执 | `WO-002` 终版基线证据与资产 SHA-256 账本 |
| `docs/workflow/GEMINI_CODEX_DOT_WORKFLOW.md` | Gemini × Codex Dot 双代理协作规范 | 派发 Dot（纯编排，`>= gpt-6.2-astra ultra`）的纪律基准 |
| `godot/GeminiSilent/gemini_silent/scripts/hakimi_constellation.gd` | 当前 5,247 行常驻状态/开场/手势单体脚本 | `WO-003B` 切片 1 拆分目标 + 切片 2 视觉返工主战场 |
| `godot/GeminiSilent/gemini_silent/scripts/hakimi_cinema_auras.gd` | 248 行常驻状态归一化与生命周期调度器 | `WO-003B` 补充 2 个临时 Buff 别名位置 |
| `godot/GeminiSilentIcons/gemini_silent_icons/scripts/hakimi_rest_site_sprite.gd` | 已签收 11 项营火实机互动脚本（含 `ReactionStage` & 四席防撞） | 冻结基线，勿破坏 |
| `godot/GeminiSilentIcons/gemini_silent_icons/shaders/hakimi_campfire_reaction.gdshader` | 已签收营火环境暖光闪烁着色器（纯 `u_time`） | 冻结基线，勿破坏 |
| `tests/StatusEffects/test_status_effects.py` | 35 项状态/开场/R22 天空源码契约测试 | 拆分 `hakimi_constellation.gd` 时必守的源码字面契约 |
| `docs/batch-04-seal-audit.md` | 66 张常规无色卡差距盘点与审计标准 | 轨 3 `WO-005` 无色卡演出补齐依据 |
| `RETROSPECTIVE.md` / `AGENTS.md` / `DECISIONS.md` | 历史踩坑、硬不变量与持久决策（`D-001 ~ D-038`, `P-001 ~ P-006`） | 轨 1/2/3 防回归与去 AI 味红线 |

---

## Constraints and important implementation details

- **双代理协作铁律（Gemini × Dot）**：
  - 永远称呼 Codex 编排器为 **Dot**（绝不叫“豆豆”——用户已澄清那是语音识别误字）。
  - Dot 本体为纯编排层，**所有核查、编码、测试、录屏均须派发 `gpt-6.2-astra / ultra`（或 `6.3-astra ultra`）独立子代理，不限个数**。
  - **Dot 派发实操（Electron `ChatGPT.exe`）**：先读 `computer-use` `SKILL.md`；使用 `windows-gui-control` MCP：`start_session` → `clipboard_write` → `bring_to_front` → `get_window_state({ query: "Message|Send", include_screenshot: false })` → 后台 `click` 输入框 → 前台 `hotkey ["ctrl","v"]` → 刷新状态并后台 `click` `Button "Send"` → 验证送达 → `end_session` → **必须立刻调用 `schedule(DurationSeconds=300..420)` 挂巡检计时器，绝不可口头说挂了却漏调工具**。
  - **备份铁律**：所有由 Dot 完成且经 Gemini 独立复验（亲自 `read_file` 看图看片 + 重跑编译/测试）的工单，**必须将回执归档至 `docs/workflow/` 并提交推送到 `origin/wip/b06-next`**；未经用户显式签收绝不碰 `origin/main`、Steam `mods/` 或工坊上传。
- **本地工具链（Windows PowerShell 5.1：用 `;` 而非 `&&`）**：
  - `.NET 9`：`E:\WorkSpace\GeminiSilent\work\tools\dotnet-9\dotnet.exe`（每次必设 `$env:DOTNET_ROOT` 与 `$env:DOTNET_ROLL_FORWARD='Major'`）
  - `Sts2ManagedDir`：`D:\SteamLibrary\steamapps\common\Slay the Spire 2\data_sts2_windows_x86_64`
  - `BaseLibDir`：`D:\SteamLibrary\steamapps\workshop\content\2868840\3737335127\BaseLib`
  - `Godot 4.5.1 Mono`：`E:\WorkSpace\GeminiSilent\work\tools\godot-4.5.1\Godot_v4.5.1-stable_mono_win64\Godot_v4.5.1-stable_mono_win64_console.exe`
  - `Python`：`E:\WorkSpace\GeminiSilent\work\ComfyUI\.venv\Scripts\python.exe`（已卸载退役 `torch`，保留 `Pillow 13.0 / NumPy 2.5.4 / SciPy 1.18.1`）
  - `FFmpeg`：`C:\Program Files\Softdeluxe\Free Download Manager\ffmpeg.exe`
- **Godot 4 / Spine / 美术防坑红线**：
  - `fragment()` 禁止直接 `* COLOR`（一律 `vertex()` 用 `varying` 传递）；严禁内置 `TIME`（全用 `u_time`）；严禁 `draw_rect(` 与负 `z_index`；`time_scale=0.0` Spine 残影禁每帧 `set_animation()`。
  - **禁止在未过「视觉意象确认门」前盲做新特效/新卡面**；禁止纯色线框几何体与扁平无厚度 2D 纸带；每批水彩卡必须保住 `P-004` 正面朝屏 `≤ 25%` 与丰富表情，短匕刃长严格 `1.0–1.3×` 前臂。

---

## Decisions and rejected approaches

- **Gemini × Codex Dot 协同分工（`D-035`）**：Gemini 负责审美/原画/音效/终审/GitHub 备份，Dot 调度 `>= gpt-6.2-astra ultra` 子代理负责复杂工程、Shader 与全量冷缓存回归；已通过 `WO-001R`、`WO-002R1–R10`、`WO-003A` 全链验证。
- **`BaseLib` 软依赖（`D-036`）**：移除两份清单硬依赖并支持任意加载顺序，避免玩家排查冲突误关 BaseLib 时整个模组静默失效。
- **营火真实场景适配 `ReactionStage`（`D-037`，用户已签收）**：弃用早期独立 0.82× 盲调，按实测 `0.380003×` 真实 `NRestSiteRoom` 坐标系做接地统一缩放、原生 `44/72px` 世界补偿字号、四席防撞与篝火暖光着色器。
- **轨 1 先全检后返工（`D-038`）**：发现 `v1.0.6` 已以 `hakimi_constellation.gd` 实现 64 状态且其中 10 项效果极佳；因此**拒绝推翻重写全部 24 能力**，仅精准重塑紫布撞脸 5 项、弱识别核心项与高价值脚底水洼态，同时按六模块蓝图无损拆分 5,247 行单体并清理 `3.34 MB` 死资产。
- **水彩卡面范围锁定 `档 D`（`D-038`）**：按用户拍板走全 92 张分批重绘（首修《打击》巨剑问题 + 沿用已认可水彩《致命毒药 A》《生存者》）；斩杀维持 `v4.7`（`D-033`）。

---

## Evidence: commands and results

| Command / check | Result | Scope or caveat |
| --- | :---: | --- |
| `.NET 9 Release` build `GeminiSilent.Mod.csproj` | **Passed** (`0W / 0E`) | `wip/b06-next @ 309a403` 实测 |
| 5 套自动化测试（`SettingsUi 140` + `DamageImpact 53` + `IntentNumbers 418` + `CampfireMapRoutes 1701` + `StatusEffects 35`） | **Passed** (`2,347 / 2,347`) | 均为离线/隔离测试，非实装游戏运行 |
| `WO-002R10` Godot 4.5.1 GPU 实录（1080p 单人/四人 + 1280×800 四人 + A/B 光影 + 10 轮无泄漏 + 24 段真立体声） | **Passed**（用户已签收） | 数值重建原创暗洞穴 mock，未启动原版游戏 |
| `WO-003A` Godot 4.5.1 + Spine 4.2 全 35 静默能力 + 6 组多态叠压 GPU 实录 + 六模块蓝图 | **Passed**（只读） | `work/dispatch/captures/wo003a_*.png` 完好 |
| Gemini `sts2.dll` 能力元数据 + `vfx_hd`/`shaders` 死资产审计 | **Passed**（只读） | 检出 2 项临时 Buff 别名 + 4 PNG (`3.34 MB`) + 5 Shader 零引用 |
| 磁盘清理后工具链与资产复核（`.NET 9.0.321` / `Godot 4.5.1` / `Python Pillow 13.0` / `kill_show_v4_7` / `refs` / 65 WIP） | **Passed** | `E:` `129.29 GB` 可用，`C:` `226.32 GB` 可用 |
| `WO-001R` / `WO-002R10` 真机实装测试 | **Not run** | 按用户指令延至轨 4 `WO-006` 统一真机实测 |
| `WO-003B` / `WO-004` / `WO-005` / `WO-006` | **Not run** | 待用户拍板 `WO-003A` 意象表后按轨 1→2→3→4 推进 |

---

## Recommended next steps

1. **第一安全动作（立刻承接）**：向用户确认 [docs/workflow/WO-003A-metaphor-gate.md](docs/workflow/WO-003A-metaphor-gate.md) 第四节 `A1–A5 / B1–B4 / C1` 的视觉意象选择（例如回复“全选推荐 A”或微调某项；若用户在新会话首句已给出选择，直接进入第 2 步！）。
2. **执行轨 1 `WO-003B`（两切片）**：
   - **切片 1（先交 Dot 执行零回归拆分+清理）**：按 `docs/workflow/WO-003A-audit.md` §3 六模块蓝图拆分 `hakimi_constellation.gd`、删除 4 张零引用 PNG（`3.34 MB`）+ 5 份死 Shader、补齐 `TemporaryDexterityPower` / `TemporaryThornsPower` 别名；锁死 35 项+6 组像素基线一致 + `2,347/2,347 PASS` 后备份至 `origin/wip/b06-next`。
   - **切片 2（Gemini 绘件 + Dot 实装视觉返工）**：按用户拍板的 `A/B` 方案绘制必要手绘 `vfx_hd/` 部件，派发 Dot 落地 2.5D/3D 状态视觉升级并输出更新后的全 35 项+6 组 60fps 对比片（严守 `0.00%` 遮脸与无白曝）；经 Gemini 审片、用户签收后备份 GitHub。
3. **执行轨 2 `WO-004`（水彩卡面 `档 D` 全 92 张分批）**：从 `E:\WorkSpace\GeminiSilent` 导入已认可水彩《致命毒药 A》《生存者》→ 优先重绘《打击》（锁短匕 `1.0–1.3×` 前臂 + `P-004`）→ 每 10–12 张一批（文字概念确认门 → 生图与 12 宫格盲审 → 无损打包 `1000×760` & `500×380` → 备份 GitHub）。
4. **执行轨 3 `WO-005`**：按 `docs/batch-04-seal-audit.md` 补齐高抓取常规无色卡演出，并派发 Dot 清理起手长帧与退出非零资源计数债。
5. **执行轨 4 `WO-006`**：打包 4-PCK（复用 `E:\WorkSpace\GeminiSilent\work\backups\kill_show_v4_7` 原片）→ 真机三态 BaseLib / 1P & 2–4P 联机 / 1080p & 1280×800 实测 → 获用户显式签收后合并 `origin/main`、发 GitHub Release `v1.1.0` 并更新 Steam 创意工坊 `3856169758`。

---

## Completion check

- **轨 1 `WO-003B` 完工**：6 模块拆分零像素回归、`3.34 MB` 死资产清零、2 项临时 Buff 别名生效、审定状态视觉返工全部通过 35 单开 + 6 组多态 60fps 目审（`0.00%` 遮脸、撤除可辨识度达标）+ 5 套单测全绿 + 获用户签收并推送 `origin/wip/b06-next`。
- **`v1.1.0` 封版完工**：轨 1/2/3/4 全部验收、4-PCK `verify_pck.py` 4/4 OK、真机实测与合规零剧透检查全绿、用户显式签收后完成 GitHub Release `v1.1.0` 与 Steam 创意工坊 `3856169758` 增量上线。

## Preserved notes

- **本机预览图存档**：`WO-002R10` 终版营火 60fps MP4 与拼板、`WO-003A` 3 张 GPU 拼板副本保存在本地 `C:\Users\13531\.gemini\antigravity\brain\fe706b87-cc43-4aed-80e0-6adcf5e37e92\`（以及 `work/dispatch/captures/wo003a_*.png`）。
- **已验证保留的未入库母版（`E:\WorkSpace\GeminiSilent\work\`）**：`backups\kill_show_v4_7`、`backups\kill_show_v10_proposal`、`backups\cards_v1_0_2`、`refs\`、`previews\gate2a_combat_master`、`previews\gate1_submit`、`previews\gold_master`。
