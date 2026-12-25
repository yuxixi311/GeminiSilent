# GeminiSilent 开发路线图（ROADMAP）

## 2026-12-24 · Teamwork 3 → Teamwork 4 交接与 `v1.1.0` 四轨总排期

线上稳定基线为 **`v1.0.9`**（`origin/main` `9cb1b4b`，已完成 Batch 3 状态辨识、Batch 4 92 张本职+小刀战斗演出、全 87 段零抽帧动画、联机队友静默默认同步与全路径死亡动画）。开发分支 **`origin/wip/b06-next`** 已完成并由用户签收 **`WO-001R`（BaseLib 软依赖）** 与 **`WO-002R1–R10`（11 项实时营火互动 + 真实场景尺寸/四席/光影适配）**，并完成轨 1 前置只读全检 **`WO-003A`**。详细接手快照见 [HANDOFF.md](HANDOFF.md)。

用户已拍板后续严格按以下 **4 轨顺序** 合并交付 **`v1.1.0`**（斩杀动画维持 `v4.7` 不替换；当前跳过临时本地测试包）：
1. **轨 1 · `WO-003B`（✅ 已签收 @ `4898ab8`，`D-039`）**：已完成六模块单向 DAG 无损拆分、`3.35 MB` 死资产清理、2 项临时 Buff 别名及 S2→R2→R3 全 35 项状态特效返工与 10 动作 60Hz 双刃零丢失冷验（`2,356/2,356 PASS`）。*注：按用户指示，将 **`鬼祟 (sneaky)`** 进一步视觉重塑明确记入下一版本（`v1.1.1+`）待办清单，当前 `v1.1.0` 冻结轨 1。*
2. **轨 2 · `WO-004`（✅ 全 92/92 完工待终审签收 · 档 D 锁定「`#34 猛扑` 唯一人物水彩墨韵标尺」，`D-040` / `D-042` / `D-043` / `D-044`）**：已完成全部 `92 / 92` 张活跃静默卡（`91` 静默池 + `1` `token/shiv`，`184` PNG，`0` `.import` 改动），含 Batch 1+2 既有 14 人物卡画风统一与 Batch 4–8 余下 56 卡（含 2 张 5:7 竖构图先古卡 `压制 / 幽魂形态`），全程温和双边微去噪导出并备份 `origin/wip/b06-next`，API 总支出 `\$6.90 / \$50.00`；待用户终审签收后即刻启动轨 3 `WO-005`。
3. **轨 3 · `WO-005`**：依据 [docs/batch-04-seal-audit.md](docs/batch-04-seal-audit.md) 补齐高抓取常规无色卡（66 张池）演出；根治首次施毒/匕首雨/先制打击起手长帧与退出非零资源计数债；**实装用户拍板的手牌快速辨识辅助「方案 B3 · 克制融合（100% 统一星夜紫底 + 极细外沿微光 + 深宝石牌匾 + 按原画框轮廓像素贴合的 `4px` 下沿细光带）+ 保留原版 3 类字标（`攻击/技能/能力`）」（BaseLib 开关，`D-041`）**；**并同步闭环 2026-12-25 Steam 创意工坊 3 项玩家实机高优问题**：① 正式版 `v0.111.1` / Beta `v0.115.0` 跨版本兼容（`ModEntry` 逐类隔离 + 非 `extra_pcks` 兼容结构 + 版本说明）；② 社区皮肤管理器适配（`Skin Changer 3787302680` / `Sts2SkinManager` 识别与防半套残留）；③ 每战进场加载卡顿优化（`43.5 MB` `hakimi_skel_data.tres` 跨战强引用缓存、静态路由/粒子贴图、开局预热与 `GhostClone` 懒加载）。
4. **轨 4 · `WO-006`**：真机三态 BaseLib 兼容 + 1P/2–4P 联机 + 1080p & 1280×800（Deck）实机回归 + 4-PCK 打包校验，获用户显式签收后合并 `origin/main`、发布 GitHub Release `v1.1.0` 与更新 Steam 创意工坊 `3856169758`。
5. **下一版本高优待办（`v1.1.1+` / post-`v1.1.0`，`D-039`）**：**重新构思并重塑 `鬼祟 (sneaky)` 常驻能力视觉特效**（用户反馈 R2/R3 暗影灵猫版本仍未达预期，需在下一版重新做视觉意象方案选型与重绘）。

## 2026-12-17 · v1.0.6

第三批「状态辨识」已签收。当前入口见[合并、回归与恢复](docs/maintenance-1.0.6.md)和[中英文变更](release/steam_workshop/changelog-1.0.6.txt)。保留 v1.0.5 的拖尾兼容处理。后续按战斗动作、营火互动、整体画风逐批验收。第四批优先检查连续出牌时的收招与下一拍起势。只在隔离副本开发和验证。

## 历史记录

以下保留早期版本的交接、工作区和规划背景。版本、构建方法及交付顺序以本页上方入口为准。

> **2026-12-16 分批交付修订**　从 v1.0.2 的干净代码分出[第一批 v1.0.3](docs/maintenance-1.0.3.md)。用户已决定逐批独立审查、确认，再依次推送与更新工坊。后文合并大版本是旧安排。未审视觉、未完成内容和其他开发分支不得随维护批次发布。

> **姊妹文档（建议同读）**：[RETROSPECTIVE.md](RETROSPECTIVE.md)（三个 Teamwork 全量犯错总账、可优化点与十大未解难题） · [HANDOFF.md](HANDOFF.md)（任意 Agent 即插即用接手快照） · [AGENTS.md](AGENTS.md)（硬不变量与三层治理） · [DECISIONS.md](DECISIONS.md)（`D-001 ~ D-034` / `P-001 ~ P-006` 决策账本）  
> **最后核对日期**：`2026-12-15`  
> **当前公开线上基线**：**`v1.0.2`**（`origin/main` 代码基线 · [GitHub Releases](https://github.com/yuxixi311/GeminiSilent/releases/tag/v1.0.2) · [Steam 创意工坊 `3856169758`](https://steamcommunity.com/sharedfiles/filedetails/?id=3856169758)）  
> **当前本地开发态**：**`v1.1.0` WIP**（`65` 份未提交代码/着色器/卡面/贴图文件保留在开发者本地工作区，**未合入 `main`、未部署 `mods/`、未上传工坊**；详见 [HANDOFF.md](HANDOFF.md)）

> **防剧透说明**：本仓库为公开仓库。本路线图不公开游戏内隐藏彩蛋斩杀演出的名称与触发细节；需要查阅或修改其实现的协作者请直接查看内部 [DECISIONS.md](DECISIONS.md) 与 `src/GeminiSilent.Mod/Patches/KillShowPatch.cs`。

---

## 一、核心发布策略与状态口径

### 1.1 发布原则
1. **大更新合并发布**：暂停零散小版本刷屏。先完成 `v1.1.0` 既定特效重塑验收，再按用户拍板的卡面范围推进，齐活后一次性打包发布完整大版本（`D-034`）。
2. **零玩法侵入 & 零版本锁**：全四包强制 `"affects_gameplay": false`；永久省略 `min_game_version` 与依赖 `min_version` 硬限制（`D-027`）。
3. **显式签收门禁**：**“代码写完 / 自动化冒烟通过” ≠ “可封版发布”**。未经用户明确视觉/实机签收，禁止将 `D-034` 标注为 `CONFIRMED` / `SEALED`，禁止覆盖 Steam `mods/`、发布 GitHub Release 或推送 Steam 创意工坊。
4. **优先级排序原则**：按 **「Usage / 精力消耗由易到难 × 玩家高频可见度（兼顾抓取率与打出率）」** 排期（回应社区反馈：不能只看单局打出次数，能力牌等“单局只打一次但抓取率极高”的牌同样必须高优）。

### 1.2 两维状态标签说明
下文每项工作同时标注 **`(生命周期, 验证状态)`**，避免把未验收工作误报为完成：
- **生命周期**：`planned`（未开始） | `in_progress`（进行中） | `completed`（实现完成，**不代表已验收**）
- **验证状态**：`verified`（已有命令/实机证据通过） | `partial`（部分验证） | `blocked`（被外部依赖或环境阻塞） | `owner_decision`（待项目负责人拍板/签收） | `skipped`（明确跳过并记原因） | `not_applicable`（尚未开始）

---

## 二、当前总览（已完成基线 vs. 后续里程碑）

| 阶段 | 目标定位 | 当前两维状态 | 关键前置依赖 / 出口 |
| :--- | :--- | :---: | :--- |
| **`v1.0.2`（已上线）** | `92/92` 卡面 + `55` 动作 Spine + `23` 光环 + 全场景 UI/双语/斩杀 + `0–100%` Cut-In 概率滑块 + 毒爆 `40` 溢出阈值 | `(completed, verified)` | 线上稳定基线，SteamPipe 增量更新通道 `3856169758` 已就绪 |
| **`v1.1.0`（当前主线）** | 回应 Steam 创意工坊 9 条实机评价：`D-034` 24 能力语义/体积重塑 + 基础体验打磨 + 方案三水彩卡面首批 | `(in_progress, owner_decision)` | **先等用户签收 `D-034 v3`** → 完成 Wave 2 剩余 6 光环 → 拍板并完成卡面范围 → Gate B 全绿 + 显式签收 |
| **`v1.2.0`（中期）** | 动作僵硬修复与 5 组通用动作模板 + 下一波高抓取率水彩卡面 + Steam Deck / 联机实测 | `(planned, not_applicable)` | `v1.1.0` 正式上线；优先核对高抓取率榜单 |
| **`v1.3.0+`（长期）** | 剩余卡面批次 + ~15 套高抓取专属动作 + 篝火互动动画（锻炼/添火） | `(planned, not_applicable)` | `v1.2.0` 上线及用户对全池卡面范围/预算的决定 |
| **R&D 独立轨（不阻塞发版）** | 下一代斩杀演出探索 + 去“AI 味”系统性画风/工作流实验 | `(in_progress, owner_decision)` | 独立分支探索；当前正式版按 `D-033` 维持 `v4.7`，绝不强行替换 |

---

## 三、近期主线：`v1.1.0`（由易到难 · 拆解至可执行项）

> 下面标注“本地 WIP”的条目均存在于开发者本地未提交工作区，尚未推送到 `origin/main`。如需远端/云端 Agent 直接拉取，建议先将 65 份 WIP 另推 `wip/v1.1.0-d034-v3` 分支（切勿直接污染 `main`）。

### 阶段 1：已完成本地 WIP 的低消耗项（待随 `v1.1.0` 统一验收）

| 编号 | 任务内容 | 改动位置（相对仓库根） | 状态 | 说明 |
| :--- | :--- | :--- | :---: | :--- |
| `T1-A` | 补齐 `GEMINISILENT.mod_title`（BaseLib 设置 `41/41` 双语键） | `src/GeminiSilent.Mod/Patches/LocalizationPatch.cs` | `(completed, partial)` | 仅含 RC 阶段 C# 编译验证；发版前须随全包重跑 |
| `T1-B` | 地图路线角标高对比度强化（深紫描边 + 暖奶油内边） | `godot/GeminiSilentIcons/gemini_silent_icons/ui_icons/map_marker_silent_{49x64,46x60}.png` | `(completed, partial)` | 填充满度 `40.3% → 53.0%`；原版备份于 `work/backups/icons_v1_0_2/` |
| `T1-C` | 篝火双睡姿放大与重锚（`0.45/0.46 → 0.62/0.63`） | `godot/GeminiSilentIcons/gemini_silent_icons/scripts/hakimi_rest_site_sprite.gd` | `(completed, partial)` | 同步重锚双子星/极光环/`Zzz`，脚底贴地 |
| `T1-D` | 动态 Spine 动作锁（`0.30s–1.35s`）+ 无色/跨职业卡兜底路由 | `godot/GeminiSilent/gemini_silent/scripts/hakimi_director.gd`、`src/GeminiSilent.Mod/Patches/CardActionPatch.cs` | `(completed, partial)` | 兜底路由 `enemy_hit_allowed=false` |
| `T2-A` | 满格挡 / 受击实时冲击反馈（独立于 Cut-In 概率） | `src/GeminiSilent.Mod/Patches/CutInPatch.cs`、`hakimi_director.gd` | `(completed, partial)` | 驱动星晶护盾波纹 / 绯紫受击闪震 |
| `T1-E` | 斩杀动画维持 `v4.7`（`D-033`） | `godot/GeminiSilentIcons/.../kill_show/` | `(completed, verified)` | 此前实验性 `v10` 四段式共 49 文件已归档 `work/backups/kill_show_v10_proposal/` |

### 阶段 2：当前核心阻塞门 — `D-034` 24 种常驻能力特效重构

| 编号 | 任务内容 | 消耗/难度 | 状态 | 验收出口 |
| :--- | :--- | :---: | :---: | :--- |
| `T2-B1` | **`D-034 v3`（`2.3-3d-volume-pilot`）9 项先锋能力用户签收**（`毒雾`/`鬼祟` 沿用已认可版；7 项重做：`触媒`、`磨蚀` 3D 圆柱绞藤+10 晶刺、`灵动步法` 幻彩风带、`闪躲翻滚` 单道冰蓝垫步轻残影、`腐蚀波` 贴地回调、`刀扇` 手持双刃残影+`shiv_fan_aoe` 群体扇射、`精准` 恢复饱满星芒左移避发） | 零代码（仅评审） | `(completed, owner_decision)` | 技术侧已通过 `4/4` PCK、`5/5` 冒烟、180 帧 GPU 0 报错与固定 60fps 淡出零泄漏；**等待用户观看录屏并签收或给出返工意见** |
| `T2-B2` | **清理 `D-034` v1/v2 废弃残留文件**（仅在 `v3` 签收后执行！） | 极低 | `(planned, not_applicable)` | 删除未引用贴图 `vfx_hd_{13,13b,14,15,15b,16,17b}`（含 `.import`）、未用着色器 `vfx_ghost_shield_queue.gdshader`（含 `.uid`），移除 `hakimi_cinema_auras.gd` 中仅声明未调用的 `TEX_ACCEL_HOURGLASS`（L39）与 `SHD_GHOST_SHIELD`（L56）；可选重构去掉 `AbrasiveTube3D` 对 `vfx_hd_14b` 的占位依赖 |
| `T2-B3` | **`D-034` Wave 2 — 剩余 6 项能力语义重塑**（`infinite_blades`、`envenom`、`tools_of_the_trade`、`master_planner`、`nightmare`、`shadow_step`） | 中高 | `(planned, not_applicable)` | **必须先走「视觉意象多选确认门」**（先问用户认同的意象，再动代码/生图！）；同样严守 `D-020` 纯手绘 `vfx_hd/` + 2.5D/3D 立体体积，严禁扁平 A4 纸带与纯色线框；附 60fps 录屏 + 12 态并发不遮脸测试 |
| `T2-B4` | **可选：替换光学提取贴图为全新手绘 `vfx_hd/` 资产** | 中（受外部 503 阻塞） | `(planned, blocked)` | `v3` 中的 `vfx_hd_{12b,14c,14d}`（及 `v2` 的 `14b/15c/16b`）因 `gemini-nano-banana-3` `HTTP 503` 由既有自研母版光学提取；若 `v3` 质感已过关则保持，若需更强笔触则待生图恢复或换用其他绘图管线后补绘 |

### 阶段 3：卡面重绘（`方案三：通透冷压水彩厚涂 × P-004` — 当前暂缓「卡面稍后」）

> 已有 6 张 RC2 水彩卡写入本地 WIP（`strike_silent` / `defend_silent` / `neutralize` / `survivor` / `deadly_poison` / `shiv`，原版 `v1.0.2` 已完整备份于 `work/backups/cards_v1_0_2/`）。

| 编号 | 任务内容 | 消耗/难度 | 状态 | 验收出口 |
| :--- | :--- | :---: | :---: | :--- |
| `T3-A` | **拍板 `v1.1.0` 卡面目标范围** | 零消耗（决策） | `(planned, owner_decision)` | 在 `6 张` / `12 张` / `29 金卡` / `92 全池` 中明确本版本边界（未拍板前严禁批产） |
| `T3-B` | **3 卡打桩收口**：保留已认可的 **新版 `致命毒药`（方案 A）** 与 **新版 `生存者`**；**重绘被驳回的 `打击 v2`** | 中 | `(in_progress, owner_decision)` | 严格修复 `打击 v2` 巨剑化问题——**新增硬约束：星晶短匕刃长约 `1.0–1.3×` 前臂**；同时守住 `P-004`（不锁正面朝屏与表情）与 RC2 水彩清透感 |
| `T3-C` | **同步核验 `防御 / 中和 / 小刀` 及后续选定批次** | 高（按张数线性） | `(planned, not_applicable)` | `1000×760` HD + `500×380` Atlas 无损 `VP8L`/`compress/mode=0`，每批先过 **文字概念+四维姿态矩阵确认** → Gate A → 1K 快审 → Gate B 6 区全扫 |
| `T3-D` | **全池双画风混搭过渡检查** | 低 | `(planned, not_applicable)` | 若 `v1.1.0` 仅替换部分卡面，须实机检查手牌与图鉴中「新水彩 vs 旧赛璐璐」的观感落差并告知玩家 |

### 阶段 4：`v1.1.0` 封版与发布门禁（严格顺序执行）

1. **全栈重编译与打包**（必须设置 `DOTNET_ROOT` / `DOTNET_ROLL_FORWARD=Major`）：
   - `.NET 9 Release` 构建 `src/GeminiSilent.Mod/GeminiSilent.Mod.csproj`（`0W / 0E`）。
   - 全 4 包 PCK 重新导入打包至 `staging/`，核对全部受保护文件 `0` 字节漂移。
   - **注意**：`tools/build_and_deploy.ps1` 若会直接同步 `mods/`，发版前请先确认仅构建 `staging/` 或在用户签收后再部署。
2. **自动化全套验证**：
   - `python tools/verify_pck.py staging` → `4/4 OK`。
   - `5/5` True PCK-Only Godot `4.5.1` 无头冒烟 → `5/5 EXIT=0`。
   - `VerifyWave2Harmony` 反射验真（确认新增补丁全绿）。
   - RTX 4070 Ti Vulkan 实机压测（`0` GPU 报错、`0` `TrackEntry.mixingFrom` 泄漏、固定 60fps 淡出 `0` 残留）。
3. **Layer 3 `ultimate_auditor` Gate B 独立终审**（严禁降级模型）+ **Coordinator 亲自 `read_file` 过目全部视觉成品与 60fps 录屏**。
4. **双语公开文案与防剧透复核**：核对 `docs/steam-workshop-description.md`、`release/steam_workshop/workshop_item.vdf` 与 `README.md`，确认 **0 剧透、0 `U+2726` 字形、署名 ZipZipPipe（胖次狐）、非官方免费声明、`< 8000` UTF-8 字节**。
5. **用户显式签收后方可执行上线动作**：
   - 1:1 SHA-256 同步 `staging/` → 本地 Steam `mods/` 并请用户做最后一轮游戏内手测。
   - 清理本地暂存/无用 WIP，提交推送 `main`，打 `v1.1.0` tag 并发布 GitHub Release（附打包 ZIP 与 SHA-256）。
   - 通过 `release/steam_workshop/update_workshop.ps1` / `tools/SteamWorkshopPublisher` 推送 Steam 创意工坊 `3856169758` 增量更新。

---

## 四、中期规划：`v1.2.0`（动作补齐 × 高抓取率卡面 × 跨平台实测）

| 编号 | 任务内容 | 来源 | 优先级 / 难度 | 状态 |
| :--- | :--- | :--- | :---: | :---: |
| `M12-1` | **修复 `card_backflip` 后空翻僵硬**（重调曲线/滞空/IK，严守 `0` 翻转三角与 `arm_r_upper ∈ [-28°, +30°]`） | Steam 实机评论 | 高 / 中 | `(planned, not_applicable)` |
| `M12-2` | **新增 5 组可复用通用战斗动作模板**：`上毒`、`轻击`、`重击`、`连击`、`格挡`（含 `block` Spine 动画与受击格挡衔接） | Steam 实机评论 | 高 / 高 | `(planned, not_applicable)` |
| `M12-3` | **建立「抓取率（Pick Rate）+ 出牌率（Play Rate）」双权重排序表**（修正此前只按打出次数排序的偏差，为卡面与动画排期提供统一依据） | 社区深度反馈 | 高 / 低 | `(planned, not_applicable)` |
| `M12-4` | **方案三水彩卡面 Wave 1B / 1C（约 12 张）**（优先按双权重表挑选高频/高抓取牌） | Steam 评论 / `D-032` | 中 / 高 | `(planned, not_applicable)` |
| `M12-5` | **Steam Deck（1280×800 SteamOS/核显）与多人联机多静默实测**（验证 3 档画质预设、`LocalPlayerOnly` 与长战显存/帧率） | `AGENTS.md` 硬要求（至今未实机验证） | 中 / 中 | `(planned, not_applicable)` |
| `M12-6` | **轻量工程债清理**：拆分过大的 `hakimi_cinema_auras.gd`（当前 `2,715` 行）；为 `work/qa/` 核心冒烟与 Shader 卫生检查建立一键回归脚本 | Teamwork 3 复盘 | 中 / 中 | `(planned, not_applicable)` |

---

## 五、长期规划：`v1.3.0+` 与独立 R&D 轨

### 5.1 `v1.3.0+` 常规内容演进
- **剩余卡面水彩化批次**（约 74 张，按 10–12 张/批、双权重排序，仅在用户确认投入成本后逐批推进；顺带消化 `D-025` 留档的 **11 张保守缩放 `REDRAW` 候选卡**）。
- **~15 套高抓取率专属动作**（补齐能力牌与标志性高抓取技能/攻击牌的演出区分度）。
- **篝火休息互动动画**（锻炼、添火等动作与双睡姿的自然切换，回应 Steam 评论）。
- **可选：无损/合规音效补全与更多语言本地化**（保持零玩法侵入与自制/CC0 授权底线）。

### 5.2 独立 R&D 轨（不阻塞 `v1.1.0 / v1.2.0`，欢迎其他 Agent 提出颠覆方案！）
1. **下一代斩杀演出探索**：当前正式版按 `D-033` 保留 `v4.7`；`v10` 四段式归档于 `work/backups/kill_show_v10_proposal/`。核心悬案见 [RETROSPECTIVE.md](RETROSPECTIVE.md) 第四章 #2（如何同时获得 P5 风格简洁手绘感、鲜活动态与“一起赢了”的情绪共鸣，而不陷入“AI 视频服装/比例漂移”或“2D 纸片人僵硬呆眼”的两难）。
2. **系统性去“AI 味”实验**：针对画风线条过重、色块过于分明、缺乏“人的痕迹”的社区核心批评，在 `RETROSPECTIVE.md` 第四章 #1 中征集跨 Agent 实证方案（例如后处理纸纹/色调统一 LUT、精简提示词去“高饱和塑料反光”、手绘局部重描/精简关键帧等）。

---

## 六、多 Agent / 跨模型协同泳道与协作协议

后续项目将由用户协同**多个不同 Agent / 模型**共同推进，建议按以下泳道分工并严格遵守文件所有权：

| 泳道 | 建议职责 | 独占/主写范围 | 禁止越界 |
| :--- | :--- | :--- | :--- |
| **A · 审美与构思顾问**（推荐异构模型） | 挑战既有假设、设计去 AI 味方案、起草视觉意象多选题、做独立“毒舌美术总监”盲审 | `work/specs/`、评审意见 | 不直接改代码/贴图，不自批自己提出的方案 |
| **B · 卡面与平面美术** | `方案三` 水彩卡面、`vfx_hd/` 手绘零部件、UI/图标、宣发图 | `godot/GeminiSilentCards/`、`godot/GeminiSilent/gemini_silent/vfx_hd/`、`godot/GeminiSilentIcons/` | 不改 `tools/art_qc.py`、`skeleton/*`、`docs/color-and-style-spec.md` §§2–4 |
| **C · Godot VFX / Shader** | `D-034` 常驻光环、跨屏特效、GLSL Shader、60fps 录屏 | `godot/GeminiSilent/gemini_silent/{scripts,shaders}/` | 先过意象多选门再写代码；严禁纯色 `draw_polygon` 主体与扁平无厚度的 2D 纸带 |
| **D · Spine 4.2.43 骨骼动画** | `card_backflip` 修复、5 动作模板、篝火互动、专属动作 | `tools/spine_builder/`、`work/spine_sandbox/`（过审后才晋升 `skeleton/hakimi.spine-json`） | 不擅自重排 `hakimi.png` / `hakimi_normal.png` / `hakimi_vfx.png` |
| **E · C# 运行时与构建** | `.NET 9` Harmony 补丁、BaseLib 配置、双语表、PCK 打包与 SteamPipe | `src/GeminiSilent.Mod/`、`tools/build_and_deploy.ps1`、`release/steam_workshop/` | 严格 `"affects_gameplay": false`；不改动游戏随机源与数值 |
| **F · 独立 QA / 审计**（强模型，禁降级） | Gate A / Gate B、6 区零盲区目视、PCK/冒烟/GPU 压测、防剧透与隐私扫描 | `work/qa/` | 必须独立于制作者；不得仅凭文字结论放行 |

### 三条最小防踩坑协作约定
1. **先分支后开发**：`main` 永远保持可构建、已验收基线（或纯文档同步）。多 Agent 并行改代码/贴图时，各自使用 `wip/<lane>-<topic>` 分支，避免在 `main` 上堆叠数十个未提交文件。
2. **先问意象再开工**：凡是涉及新视觉隐喻（如 `D-034` Wave 2、新卡面、新斩杀），**先给 2–4 个具体视觉隐喻选项（必要时配 30 秒草图/剪影）请用户拍板**，不要在文字模糊时直接做完两三轮精修。
3. **交接即更新快照**：每完成一个阶段或切换 Agent 时，同步更新 [HANDOFF.md](HANDOFF.md)（当前事实与验证表）、[DECISIONS.md](DECISIONS.md)（仅持久决策）与本文件状态列；禁止把未验证或未签收项写成已完成。
