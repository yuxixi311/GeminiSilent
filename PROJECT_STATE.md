# Project State

## 2026-12-24 · Teamwork 3 终盘交接至 Teamwork 4（`wip/b06-next`：`WO-001R` + `WO-002R1–R10` 已签收、`WO-003A` 完检、磁盘清理 `162.65 GB`）

当前完整交接入口见 [HANDOFF.md](HANDOFF.md) 与轨 1 视觉意象确认门 [docs/workflow/WO-003A-metaphor-gate.md](docs/workflow/WO-003A-metaphor-gate.md)。线上公开基线维持 `v1.0.9`（`origin/main` `9cb1b4b`）；开发分支 `origin/wip/b06-next` 已通过 Gemini × Codex Dot（`gpt-6.2-astra / ultra` 独立子代理群）完成并签收：`WO-001R`（移除 BaseLib 硬依赖、支持任意加载顺序与旧配置继承，140/140 PASS）、`WO-002R1–R10`（全部 11 项实时营火互动、10 套零复用姿势、11 份 44.1kHz 真立体声 WAV、真实 `0.380003×` STS2 264px 身高标定、1080p & 1280×800 四人联机防撞与篝火暖光着色器/地影，5 套测试 2,347/2,347 PASS，用户已签收）、以及 `WO-003A`（全 35 项静默常驻能力真实 GPU 现状实录、6 组多态叠压测算、5,247 行 `hakimi_constellation.gd` 六模块拆解蓝图、`sts2.dll` 缺口与 `3.34 MB` 死资产清查）。本机硬盘已安全腾出 `162.65 GB`（`E:` 129.29 GB 可用，`C:` 226.32 GB 可用）。用户已拍板按 **轨 1（常驻能力 VFX 返工 `WO-003B`）→ 轨 2（水彩卡面 `档 D` 全 92 张分批重绘，首修《打击》）→ 轨 3（无色卡演出与长帧/退出债）→ 轨 4（终验发布）** 推进，斩杀维持 `v4.7`；Teamwork 4 首步等用户对 `WO-003A-metaphor-gate.md` 拍板后立即开工 `WO-003B`。

## 2026-12-22 · v1.0.9 零抽帧动作、联机队友同步与全路径死亡动画签收

[发布与维护](docs/maintenance-1.0.9.md) · [中英文变更](release/steam_workshop/changelog-1.0.9.txt)。全 87 段动画统一 System 1 连续微骨骼表情并对齐 83 段返待机轮廓（0 处头/脸/裙摆抽动），补齐发束/颈头/手腕随动、全 74 动作右肘封口与双腿肤色一致；联机配置升级为默认开启 `ReplaceTeammateSilent = true`（队友战斗骨骼+导演光环+营火右侧镜像+真假商人+头像全同步，左侧 Cut-In 与全屏大招严格隔离本地）；修复 `NGameOverScreen` 跨层 `Reparent` 误触 `hakimi_death_visual.gd._exit_tree()` 导致的正常战败与建筑师结局跪地残留问题。下一批继续推进路线角标与营火互动。

## 2026-12-21 · v1.0.8 战斗与形象热修复签收

[发布与维护](docs/maintenance-1.0.8.md) · [B05 战斗修正记录](docs/b05-combat-repair.md)。补齐《打击》《串刺》五层近身斩击光效，全局重构 21 套 `turn9` 动作大腿/膝盖网格消除增粗与偏折，净修 `hakimi.png` 右脸颊划痕与前刘海碎边并复归星形发卡，待机恢复原版 System 1 分层微骨骼表情与实时眼动追踪。下一批继续推进路线角标与营火互动。

## 2026-12-21 · v1.0.7 第四批签收

[发布与维护](docs/maintenance-1.0.7.md) · [第 42 轮验证](docs/batch-04-r42-acceptance.md)。本职及小刀 92 张的战斗演出，高低档与双人回归。下一批先复核路线角标与营火构图，推进锻炼、添火互动。

## 2026-12-21 · 第四批第 36 轮

[展翼、前景让位、分离毒系信号与命中数字](docs/batch-04-wing-readability.md)。八组实录同包核对，双端 9 次同步通过。测试工具在回菜单前清空骨骼引用。长帧与退出诊断仍未关闭，未发布。

## 2026-12-21 · 第四批第 35 轮

[同包 92 张、四张新画稿与双端帧时](docs/batch-04-same-build.md)。逐牌实录按键核齐。快速连出的可读时长、两处短时遮挡与长帧根因仍需区分处理。仅本地候选，未发布。

## 2026-12-21 · 第四批第 34 轮

[本职验收、常驻叠加与双端复测](docs/batch-04-seal-regression.md)。保留 92 张分轮证据，单人高叠加首次群蛇追击与回池资源已复测。双端有一次异常录制，未给出长局、四人和公网保证。等待视觉与封版签收。

## 2026-12-21 · 第四批第 33 轮

[本职逐牌、通用纸舟与实机复验](docs/batch-04-moonlit-effects.md)。五张月夜组、22 张重点牌和夜魇完成第一轮接入或调整。保留前期专属与合适的原动作。新旧录像分开标明，仍需联机回归、长帧复查与视觉签收。未发布。

## 2026-12-21 · 第四批第 32 轮

[爪痕、月印与双阵刀雨](docs/batch-04-violet-effects.md)更新猛扑、压制、匕首雨、切割与冲刺，增加斗篷与匕首至子弹时间五张即时演出。单人隔离测试中分开验证原生飞刃接手、消散材质和分帧编译。先制打击与回响斩击仍有长帧，回牌有时擦过爪尖。待视觉签收，尚未发布。

## 2026-12-20 · 第四批第 31 轮

[三道爪痕与一方月印](docs/batch-04-painted-effects.md)重做两组旧牌，新增铭记死亡至刀扇五张演出，修复连续提交时铭记死亡被后续通用动作打断。更新全项目战斗特效审美标准。预热成本仍在，限于隔离验证。等待本轮视觉确认，未发布。

## 2026-12-20 · 第四批第 30 轮

[两阵匕首雨与四刀收尾](docs/batch-04-sky-blades.md)新增五张牌的即时演出，重录猛扑、压制等七张。震荡波首帧换姿优化有实测改善，匕首雨起手长帧仍在追踪。已回归零攻击、击杀后的追加伤害、队列接牌、档位与开关。单人隔离审片，等待视觉确认，未推送或发布。

## 2026-12-20 · 第四批第 29 轮

[五张单体攻击与减益返工](docs/batch-04-motion-accents.md)已完成两组单人实录。重做切割、冲刺、猛扑、压制、刺杀，回看背刺、紧勒、萎靡和震荡波。起手长帧已缩小到角色网格绘制回调附近，仍待解决。未封版。

## 2026-12-20 · 第四批第 28 轮

[七张牌的起点与范围](docs/batch-04-ground-casts.md)已完成隔离实录。萎靡移至目标脚下，震荡波改为卷过敌阵，五张单体攻击扩大构图。已验证单人逐张与连出，尚待视觉确认，未封版。

## 2026-12-20 · 第四批第 27 轮

[五张单体攻击与两种减益](docs/batch-04-edge-scenes.md)已录制逐张、连出和第 26 轮同场景对照。紧勒实测两次失血与绳扣收紧相符。首出震荡波、上轮牌序下的萎靡长帧、返回菜单任务错误及退出资源警告仍在排查。未封版，未发布。

## 2026-12-20 · 第四批第 26 轮

[双星接拍与五种减益演出](docs/batch-04-debuff-scenes.md)已完成隔离实录、同序列连续出牌与独立计时。保留双星，修改刀舞回掌和开场节拍，接入扫腿、暴露、尖啸、震荡波、萎靡。预热只用原有加载窗口。仍待审片，未更新线上版本。第 23 轮全量清单保留原始签收状态。

## 2026-12-20 · 第四批第 25 轮

[双星合奏与七牌连出](docs/batch-04-twin-score.md)已录制逐张、连出及双人同机回环样片。两种造刀轨迹改版，侧步和预判加强，追加触不可及、手上技法。待用户审片。下一组优先区分萎靡、扫腿、暴露、尖啸与震荡波的非伤害减益。未改变第 23 轮全量审计的签收状态。

## 2026-12-20 · 第四批第 24 轮

[五张技能牌与连续投掷](docs/batch-04-skill-scenes.md)已在隔离环境完成首轮实机对照，待用户审片。前三张换用不同姿态，两张造刀牌共用旋刀动作，分别使用回旋与分声部轨迹。交响曲另经双客户端回环复核。下方 158 张表保留第 23 轮审计快照，本轮样片不自动改为签收。

## 2026-12-20 · 第四批封版审计

第四批仍在开发。范围已经确认为本职与小刀 92 张，加常规无色 66 张，扩展来源后续跟进。每张牌须有独有、可辨的即时特效，人物动作按牌义复用，按实际动作检查自然度和发力。以[美术验收标准与差距](docs/batch-04-seal-audit.md)和[158 张逐牌记录](docs/batch-04-seal-cards.csv)为准。第 23 轮的局部性能与联机验证不能替代逐牌签收。仅在隔离副本验证，第四批尚未授权发布。

## 2026-12-17 · v1.0.6

第三批「状态辨识」已签收。当前入口见[合并、回归与恢复](docs/maintenance-1.0.6.md)和[中英文变更](release/steam_workshop/changelog-1.0.6.txt)。保留 v1.0.5 的拖尾兼容处理。后续按战斗动作、营火互动、整体画风逐批验收。第四批优先检查连续出牌时的收招与下一拍起势。只在隔离副本开发和验证。

## 历史记录

以下保留早期版本的交接、工作区和规划背景。版本、构建方法及交付顺序以本页上方入口为准。

## Project Goal
为《杀戮尖塔 2》（*Slay the Spire 2*，不绑定硬性版本限制）的静默猎手（The Silent）制作对标 `Claude大小姐（愚者皮肤）` 体验的全套二次元外观与高燃演出 Mod（免费非商业 Steam 创意工坊同人项目），游戏内角色名替换为「哈基米」，忠实还原 ZipZipPipe（胖次狐）原版「四角星猫耳」Gemini 娘设定，零玩法侵入（`affects_gameplay: false`）。

## Current Status
- **阶段**：**🧪 大更新暂缓零散发布（当前线上 Steam 创意工坊 `3856169758`、GitHub 与本地 `mods/` 仍维持 `v1.0.2`，`2026-12-15`；详见 `D-032` / `D-033` / `D-034`）**：
  - **返工进行中（`D-034` `IN_PROGRESS — REDO`，24 能力 `vfx_hd/` 立体体积重构 `v3`）**：初版纯色 `draw_polygon` / `draw_polyline` 线条已彻底清除；现已按用户拍板方向完成 **9 项先锋能力 `v3`（`2.3-3d-volume-pilot`）实机构建与 60fps 录屏**：`毒雾` 与 `鬼祟` 保持认可现状；`触媒` 腰间毒瓶微幅提清晰；`磨蚀` 升级为法线拉伸 3D 圆柱明暗古铜绞藤 + 10 枚独立外凸切面晶刺（`vfx_hd_14c/14d`，拐角不压扁）；`灵动步法` 升级为三段幻彩渐变 + 阵风律动；`闪躲翻滚` 改为单道极淡冰蓝垫步轻残影（复用零泄漏实时克隆）+ 微风尘；`腐蚀波` 回调为贴地翻涌；`刀扇` 同步落地**双匕首叠扇残刃影（`vfx_hd_12b`）+ 打出小刀自动升级 6 刃群体扇射 `shiv_fan_aoe`（零 C# 改动）**；`精准` 恢复 `v1` 饱满金色 `vfx_hd_08a` 星芒并将左侧外移至头发外暗区等高对齐。保留 9 项已过审光环（`wraith_form` 唯一脚底星盘），其余 6 项 Wave 2 暂以轻量占位过渡，待用户显式签收 `v3` 后再推进。**严禁在用户显式签收前标注 `CONFIRMED` 或封版。**
  - **已保留 / 暂缓项**：斩杀动画按 `D-033` 维持 `v1.0.2`（`v4.7`），`v10` 四段式归档于 `work/backups/kill_show_v10_proposal/`；卡面水彩 × `P-004` 3 张打桩已于 `2026-12-15` 收到用户最新反馈（仍维持**「卡面稍后」**，暂不改动仓库卡面）：① **新版 `致命毒药`（方案 A）**与 **新版 `生存者`** 均认可可采纳；② **新版 `打击 v2` 驳回**（匕首比例严重画大成「巨刃/巨剑」，且用户偏好旧 RC2 水彩版的清透氛围与短匕尺幅，后续重启卡面时须严锁星晶短匕尺幅比例并对照旧版重绘）。待特效验收后再推进全量/批次卡面并合并发布大更新。
  - **`v1.1.0` RC3 升级亮点（回应 Steam 创意工坊 9 条实机评价）**：① 锁定卡面新主画风「方案三（米山舞 / GBF 通透冷压水彩厚涂）」，首批重绘 **6 张核心卡**（`打击 / 防御 / 中和 / 生存者 / 致命毒药 / 小刀`，`1000×760` + `500×380` 无损）；② **斩杀动画暂不替换**（按 `D-033` 完整沿用 `v1.0.2` 既有 `v4.7` 斩杀大片与双语 Atlus 结算面板，`Direction A v10` 四段式作为讨论方案完整归档于 `work/backups/kill_show_v10_proposal/`）；③ 23 种常驻状态光环升级为 **7 分区防重叠**（次级亮度下限 `0.58 → 0.76`，`well_laid_plans` 迁至 `(-325,-488)` 距群蛇 `357px`，`tracking` 星盘准星，`shadowmeld` 本体半透明潜行相位与即时复原，`afterimage` 3 道零泄漏残影，`blur` 双侧冰蓝风痕弧线）；④ `DamageResult` 实时驱动满格挡/受击冲击反馈 + 动态 Spine 动作锁（`0.30s–1.35s`）+ 无色/跨职业卡兜底路由；⑤ 高对比度深紫描边地图角标、篝火双睡姿 `0.45 → 0.62` 放大并重锚、`GEMINISILENT.mod_title` 补齐（`41/41` 双语设置键）与全仓库零版本锁 `1.1.0` 同步。
  - **延后规划**：`v1.2.0`（`card_backflip` IK 修复 + 轻/重/连击/毒/格挡 5 动作模板 + 卡面 Wave 1B/1C 12 张）；`v1.3.0+`（剩余 ~74 张卡面小批迭代 + 15 套高抓取专属动作 + 篝火互动姿态）。
  - **`v1.0.2` 线上基线（Steam 创意工坊 `3856169758` manifest `6410380621373727197` + GitHub Release `v1.0.2`，详见 `D-031`）**：① 左侧对话弹窗升级为 `0%–100%` 概率滑块 `CutInTriggerChance`（步长 `5%`，默认 `100%`，`0%` 关闭，使用 `Random.Shared` 零玩法侵入且未抽中不误触冷却）；② 保留斩杀一键关闭 `EnableKillShow` 与小刀门槛滑块（`2–8`，默认 `4`），单次毒爆门槛滑块扩至 `10–120` 并默认上调至 **`40`**，双重保障未截断理论毒伤含溢出计算（36 血小怪挂 50 毒按 50 触发），华丽收场触发规则不变；③ BaseLib 设置面板全 17 项选项、分组与画质下拉升级为中/英双语标签与悬停说明（`GEMINISILENT-*`，零剧透）；4 枚 `.pck` 保持 100% 比特不变，SteamPipe 增量更新仅 ~109 KB。
  - **`v1.0.1` 热修复基线（`D-030`）**：① 根治全部 3 套致死斩杀动画结算时序 Bug（`AfterCardPlayed` / `WrapPoisonTriggerTask.finally` / `AfterCombatEnd`）；② 静默猎手地图作画线条升级为鲜明亮紫 **`#7E3BFF`**（同步联机名牌 `#C59BFF` 与瞄准线 `#9B6BFF`）。
  - **Steam 创意工坊正式主页**：**https://steamcommunity.com/sharedfiles/filedetails/?id=3856169758**（已过审上线，含 v2 1:1 高饱和无黑边主封面与 5 张无框杂志画廊图、前置 **BaseLib `3737335127`**）。
  - **公开上线基线（`v1.0.0` GA）**：仓库 `yuxixi311/GeminiSilent` 已公开，**`v1.0.0`**（`D-029`，`work/qa/audit_v1_0_0_ga_workshop_gate_b_r02.md` `✅ APPROVE`）已 1:1 实装本地 Steam `mods/`（`9/9` SHA-256 精确匹配）并发布公开 GitHub Release `v1.0.0`（含 `GeminiSilent-v1.0.0.zip` `201.43 MB`，`GeminiSilent.dll` `FileVersion=1.0.0.0`，永久无版本限制）：
    - **Boss 战 `7 → 5 FPS` 越打越卡根治**：彻底修复 `hakimi_cinema_auras.gd` / `hakimi_director.gd` `time_scale=0.0` 残影克隆体 `spine-cpp` `TrackEntry.mixingFrom` 无限链表泄漏（RTX 4070 Ti 9 能力并发 `114.7→16.1 FPS` 提升至连续 960 帧稳锁 **`142–146 FPS` / `0.0 MB` 泄漏**，Layer 3 600 帧压测 `max_mixingFrom_depth=0`）；
    - **假商人（`NFakeMerchant`）同模等比例缩放统一**：统一挂载真商人 `HakimiMerchantVisual` 并按 `1 / 1.75` 等比例缩放；
    - **中/英双语适配（中文 `哈基米` / 英文 `Hakimi`）**：`GeminiSilentText.pck` 升级至 `12` 表 / `214` 键（`6 zhs + 6 eng`），同步覆盖斩杀结算面板与 14 格 Cut-In；
    - **选人界面大幅悬浮动态立绘 v3**：全新俏皮「猫爪+小虎牙歪头坏笑」立绘（`124%` 右半屏铺满、零裁耳、零遮挡、`aspect_ratio_err < 1e-7`）+ 11 处局部特效锚点；
    - **死亡退场动画 v3**：5 后景 + 6 前景三通道炫彩拉丝丝带 + `120` 枚贴带星晶火花；原版双星晶匕首非对称交错插地 + 远/近两颗纵向彗星**永久保留于双刃旁**并持续释放波纹、环绕微星与上升星尘；
    - **斩杀动画 `v4.7` 终极原设统一三部曲**：小刀/毒爆彻底去除静态滑入开场，补全瞬影分身/拉丝光带/绚丽拖尾，全三支统一原设白堆堆星饰短袜 + 紫蓝幻彩厚底玛丽珍短靴与精准**右粉左金异色瞳**（`seam/wrap MAE < 3.5`、`-14.0 LUFS`、`0` 黑帧）。
  - **Steam 创意工坊离线套件（`release/steam_workshop/`）— 已移除硬版本限制且严守零上传**：待用户就 `v0.9.3` 实测并确认签收 `v1.0.0` 后，再刷新离线套件并在用户明确授权后执行上传。
  - **视觉基准与 Gate #1**：已正式锁定路线 A 并永久退役受损的 `GeminiSilent_Hakimi_v2.safetensors` LoRA；三视图与 8 格表情表（`work/previews/gate1_submit/`）全部通过 `tools/art_qc.py` v2.0 验收。
  - **Phase 1 首批 10 张核心卡面（v2 → EX-1 AAA `v2.0` 升级实装）**：已通过 Wave EX-1 完成 10/10 AAA 18–20mm 广角爆裂升级，维持官方 STS2 满血 **`1000×760`** 详情卡 + **`500×380`** 2× 手牌图集（无损 `compress/mode=0`、无 Mipmap）并已打包实装进 `GeminiSilentCards.pck`。
  - **Gate #2A 战斗母版（Round 40 用户正式终签锁定，详见 `D-006`）**：已晋升锁定 `work/previews/gate2a_combat_master/hakimi_combat_3q_right_master.png`（`2304×2304`, SHA `ba0e9d6582db8471`）与 `hakimi_combat_3q_right_master_4k.png`（`4096×4096`, SHA `13e70b327456f88a`），并留存参考预览 `docs/approved-previews/combat_master_3q_preview.jpg`；正式淘汰本地 SDXL 核心制图管线，锁定云端官方 Gemini API 主生产管线（0% RealESRGAN）。
  - **Gate #2B+ & D-008 75 件纯净原画双系统解剖拆件 + 双页无损图集（100% 零漂移锁定）**：主图集 `hakimi.png`（`4096×2048`, SHA `108444f05dca543e`）、1:1 切线空间法线 `hakimi_normal.png`（`cc6774d3bab8c1df`, 19/19 面部纯平 `(128,128,255)`）、无损 `VP8L` `hakimi_parts_atlas.webp`（`5b54a73f5173f62a`, `max_diff=0`）与 Page-2 26 枚原生炫彩特效图集 `hakimi_vfx.png`（`2048×2048`, SHA `e7fff513df67fd80`, 含 `7.7:1` 针尖冰晶飞刀、`vfx2_sonic_star_ring` 与 `vfx2_blade_summon_rune`）。
  - **Gate #2C v3 + Module B-2 / B-3 哈基米剧场版战斗全栈（100% SEALED & LIVE，详见 `D-008`/`D-016`/`D-019`–`D-022`/`P-005`–`P-006`）**：完成 **`110` 骨骼 / `96` 槽 / `16` 零翻转加权网格 / `55` 套完整动画（`17` 封版 + `5` 先锋 v2.2 + `33` B-3 38 骨二级物理升级，954 万三角形 `0` 翻转）**、`12` 枚过审无损 RGBA8 `vfx_hd/` 精绘组件（含 3 层空间纵深纯 2D 彩玻三灵龙、折光星夜棱镜斗篷、星晶小刀与通透星云毒雾）、`12` 个全新纯 `u_time` GLSL Shader（30/60/144fps `0.0%` 偏差）、`23` 套三分区防遮脸常驻状态光环（`26` 个 IL 验真 `*_POWER`、6 套严格水平脚下星盘、8 态并发自动柔化 `0.0%` 遮脸）、`92` 路由机制边界引擎（`50` 纯技能 0 敌伤 / `42` 敌方坐标互动）、`2.35s` 全屏《华丽收场》（0 躯干光带 · 双臂挥刃 4 次元斩 + 12 月华晶刃 + 响指超新星 + 单帧熔断）以及 `PowerStatusSyncPatch.cs` / `CardActionPatch.cs` / `NSerpentFormVfx` 本地静默与 BaseLib 3 项热开关。
- **决策状态**：`D-001 ~ D-033`、`P-001 ~ P-006` 为 `CONFIRMED / SEALED`；**`D-034` 为 `IN_PROGRESS — REDO`（尚未签收/未封版）**。

## Architecture / Structure
- 四包解耦架构（全 4 包已永久移除 `min_game_version` 与依赖 `min_version` 硬限制，当前正式版 `v1.0.2`）：
  - `GeminiSilent`（核心 `GeminiSilent.dll` `108,544 B` + `GeminiSilent.pck` `21.33 MiB` / `80` 文件）：BaseLib 全静态中英双语配置面板（17/17 含悬停说明与 `CutInTriggerChance` 0–100% 概率滑块）、`82/82` 实机 `sts2.dll` Harmony 2.4.2 补丁验真（含假商人统一 `FakeMerchantCharacterPatch`、全败北死亡视觉 `DeathVisualPatch`、双语 `LocalizationPatch`、`SilentThemeColorPatches` 亮紫地图线条、`KillShowPatch` / `CutInPatch`），以及已根治 `TrackEntry.mixingFrom` 5 FPS 泄漏的 55 动画剧场版战斗 VFX 全栈；
  - `GeminiSilentCards`（纯 PCK，`105.99 MiB` / `369` 文件）：**100% 封版实装 `92 / 92 张` 活跃静默卡面**（`184 / 184` 无损贴图，全 89 横版卡已完成 `v1.1-zero-loss` 主体比例放大重平衡 + 2 张先古牌原生 `5:7` 竖版 + `shiv` Token）；
  - `GeminiSilentIcons`（纯 PCK，`80.18 MiB` / `196` 文件）：**Wave 1（`47/47` 原版尺幅标定）+ Wave 2 全量升级实装**（地图图腾 Concept D、14 格无损双语 Cut-in、右半屏大幅悬浮动态选人立绘 v3 + 11 局部特效锚点、炫彩多丝带消散 & 非对称交错双刃 + 永久双彗星死亡动画 v3、双睡姿动态双星篝火、真/假商人统一 3/4 下蹲全周双星炫彩立绘，以及斩杀动画 `v4.7` 异色瞳与厚底短靴全统一三部曲 + 双语 Atlus 结算面板）；
  - `GeminiSilentText`（纯 PCK，`29.9 KB` / `12` 文件）：**中/英双语全量上线**（`6 zhs` `哈基米` + `6 eng` `Hakimi` = `214` 键 + 静默限定 `YUMMY_COOKIE.SILENT.flavor` + 双语创意工坊发布页 `docs/steam-workshop-description.md`）。
- 核心文档：`README.md`、`ROADMAP.md`、`RETROSPECTIVE.md`、`HANDOFF.md`、`AGENTS.md`、`DECISIONS.md`、`docs/animation-and-vfx-constitution.md`、`docs/character-bible.md`、`docs/teamwork2-optimization-and-governance-plan.md`、`docs/color-and-style-spec.md`、`docs/card-and-action-design-guide.md`、`docs/feasibility-and-architecture.md`、`docs/approved-previews/`。

## Important Decisions
- **`P-001`（`CONFIRMED`）**：Steam 创意工坊免费非商业同人 Mod；忠实还原 ZipZipPipe（胖次狐）公开允许非商业再创作的 Gemini 娘原设，显式署名原作者并声明非 Google / 非 Mega Crit 官方，全部 Mod 资产与代码独立制作。
- **`P-002`（`CONFIRMED`）**：角色名「哈基米」；明快清透日系萌系赛璐璐画风；保留约 95% 原版造型锚点（三层蓝-紫-粉渐变长卷发、右粉左金异色瞳、左耳单四芒星饰、深藏蓝星扣露肩上衣、白荷叶宽袖与衬裙、左腰金链星云毒瓶、左右不对称长袜）并融合双直星晶短匕；Phase 1 v2 锁定「统一深星夜氛围底 × 局部流派高光特效编码」与 §5 头身比/解剖/0.5 秒动作语义硬门禁。
- **`D-003`（`CONFIRMED`）**：正式锁定**路线 A（直连 `standing_preview.jpg` 视觉参考管线 + 局部手术精修）**，永久停用退役受损的 `GeminiSilent_Hakimi_v2.safetensors` LoRA；游戏实装详情卡升级为官方满血 **`1000×760`** + 2× 图集 **`500×380`**（无损 WebP `VP8L`，无 Mipmap）。
- **`D-004`（`CONFIRMED`）**：Python 程序化 Spine `4.2.43` 真解剖多部件 + 2-Bone IK + 柔性 Mesh 骨骼 + Godot `4.5.1` Shader / GDScript 参数化演出架构。
- **`D-006`（`CONFIRMED`）**：正式锁定 Gate #2A 唯一战斗母版（`hakimi_combat_3q_right_master.png` SHA `ba0e9d6582db8471` / `4K` SHA `13e70b327456f88a`），正式淘汰本地 SDXL 核心制图管线，锁定云端官方 Gemini API（`gemini-3-pro-image` 主力 + `gemini-nano-banana-2.1` 批产辅助）原生 4K/2K + 纯 Lanczos 2× 光学超采样为主生产管线（0% RealESRGAN）。
- **`D-007`（`CONFIRMED`）**：正式锁定 Gate #2B+ 75 件纯净原画双系统解剖拆件（`parts_manifest.json` SHA `83b22dda1e8a6944`，0 枚代码手绘假嘴，13 件 Live2D 眼眉嘴微拆 + 6 套 Gemini 原生整脸表情 + 6 替换手型 + 7 赛璐璐 VFX）、单张 `4096×2048` 真无损 `VP8L` 图集（`min_gap=12px`, `Util=79.00%`, Godot `4.5.1` Rest-Pose `PSNR=62.35 dB`）与 1:1 切线空间法线图（`3176324e00a014f3`）。

- **`D-008`（`CONFIRMED / SEALED`）**：确立 Gate #2C v3「灵动反差派 + 三层治理架构 + 裸动作剪影速览门」，完成保体积球铰双膝（左膝饱满度 100% 追平右膝）、深埋零切裂双猫耳、0 翻转三角裸肩、A1 `#06 刀刃之舞` 原生 `expr_01` 浮空垂臂、A2 `cast` 顺袖握匕 + 药瓶前移悬倾、`7.7:1` 针尖冰晶飞刀及 26/26 原生 Page-2 炫彩特效（`110` 骨骼 / `96` 槽 / `16` 网格 / `17` 动画），获 Gate B R65 `✅ APPROVE` 与用户正式「确认封版」（`GeminiSilent.pck` `df7a9201d7486faa`，`GeminiSilent.dll` `119a2243dcaae8cf`，60fps 演示片 `e83977e316814ee5`）。

- **`D-009`（`CONFIRMED`）**：确立《Character Bible v1.0》永久归档（`docs/character-bible.md`）、STS2 `v0.114.0` 92 张活跃静默卡真值（82 张待绘分 7 批）、方案三（主 A + 轻量 B-1 零改骨路由）、**暂时禁用付费 API Token 生图并恢复 Antigravity 内置云端 `image-generator` 主力管线**（提示词与 Layer 3 6 区 QA 不降级）、以及**逐卡参考原版卡面意象的独立背景与差异化体态铁律**。Batch 01 v2.0 12 卡与 Module B-1 已获 Layer 3 Gate B `✅ APPROVE`、用户确认封版及 Steam 1:1 部署（`GeminiSilentCards.pck` `73556224c561a1b6`，`GeminiSilent.pck` `859c46aa957ec4bb`，`GeminiSilent.dll` `6b6c59673e984703`）。

- **`D-010`（`CONFIRMED / SEALED`）**：新增三项永久治理铁律（批次生图前文字方案确认制、Zone ② 1:1 华丽服饰/饰品完整度硬核校验、统一日系动画赛璐璐敌方画风）；完成 Batch 02 `v2.2` 12 张满血卡面封版与 Steam 1:1 部署（累计 **`34 / 92`** 活跃卡，`GeminiSilentCards.pck` `cfa222320e1bbd0e`，3/3 Godot 无头冒烟 `EXIT=0`）。

- **`D-011`（`CONFIRMED / SEALED`）**：固化动态非并列构图、全卡精致纵深背景与两件式高定胸衣防白胸漂移规范；完成 Batch 03 `v1.2 R2` 12 张飞刀科技专场满血卡面封版与 Steam 1:1 部署（累计 **`46 / 92`** 活跃卡跨越 **50%** 里程碑，`GeminiSilentCards.pck` `21a37100d265f0e6`，3/3 Godot 无头冒烟 `EXIT=0`）。

- **`D-012`（`CONFIRMED / SEALED`）**：固化机制即视觉第一法则（零无关刀具/卡牌抢镜）、圆形爆破/三层厚雾/强斜角形态张力与虚幻半透明星影分身双体隔离范式；完成 Batch 04 `v1.2` 12 张剧毒炼金与减益专场满血卡面封版与 Steam 1:1 部署（累计 **`58 / 92 = 63.0%`** 活跃卡，`GeminiSilentCards.pck` `54e5a598577fc107`，3/3 Godot 无头冒烟双模式 `EXIT=0`）。

- **`D-013`（`CONFIRMED / SEALED`）**：永久确立「表情 × 动作视线 × 大幅度动态姿态」红线（严禁看镜头礼貌微笑模板、同批 0 重复微表情、视线锁动作目标、高幅度动态构图与 55%–60% 行动主角占比）；完成 Batch 05 `v2.1 R2` 12 张奇巧/弃牌/策略专场满血卡面封版与 Steam 1:1 部署（累计 **`70 / 92 = 76.1%`** 活跃卡，`GeminiSilentCards.pck` `49e07bdc8b4dd12b`，`140/140` 无损贴图，3/3 Godot 无头冒烟双模式 `EXIT=0`）。

- **`P-004` & `D-014`（`CONFIRMED / SEALED`）**：永久立宪 **《头部偏向视角 × 身体转向姿态 × 情绪微表情强制丰富化宪法》**（单批正面 `0°–35°` 朝屏严格 `≤ 25%`、强制 `≥ 4` 种立体机位原型、解禁 3D 真实单侧深侧颜与背身回眸手性、全情绪光谱扩容、Gate A/B 双门禁反拉回正面否决）；首战落地 Batch 06 `v2.0 R2` 12 卡（`2/9 = 22.2%` 正面、8 种机位、9 种情绪，0 付费 API + 纯 Lanczos，Layer 3 Gate B R02 `12/12 ✅ APPROVE` + 用户签字封版）与 Steam 1:1 部署（累计 **`82 / 92 = 89.1%`** 活跃卡，`GeminiSilentCards.pck` `51462445df3ae2d8` / `92.09 MiB` / `329` 文件，`164/164` 无损贴图，3/3 Godot 无头冒烟双模式 `EXIT=0`）。

- **`D-015`（`CONFIRMED / SEALED`）**：确立 **AAA *Shadowverse / Arknights E2* 18–20mm 广角爆裂标杆**并封版终局 Batch 07 `v2.0 R2`（`H_std = 1.99° / V_std = 1.33%` 创历史最高发色一致性，`≤ 1/7 = 14.3%` 正面占比，5 卡首抽锁定 + 5 处 `dx=0, dy=0 / MAE=0` 无痕光学精修，Layer 3 Gate B R02 `10/10 ✅ APPROVE` + 用户签字封版），正式达成 **`92 / 92 = 100.0%` 活跃静默卡满编上线**（`GeminiSilentCards.pck` `4376b9d19a383b77` / `104.53 MiB` / `369` 文件，`184/184` 无损贴图，4/4 Godot 无头冒烟 `EXIT=0`，`170/170` 既有资产零漂移，Steam `mods/` `9/9` 1:1 实装）；同步拍板基于 `STS2-AI-Advisor` 200 局实测数据的 **Module A-EX 44 卡 AAA 重绘（全 20 非 B7 金卡 + Phase 1 经典 10 卡 + 15 张 Tier-S/A 高频卡）** 与 **Module B-2 方案 2（`+38` 专属 Spine 动作 = 全 29 金卡 + 10 Tier-S，覆盖 84.5% 出牌）**。

- **`D-016`（`CONFIRMED / SEALED`）**：完成用户终签批准的 **Package #1（Wave EX-1 `10/10` + Wave EX-2 `10/10` AAA `v2.0` 卡面升级【`20/44` A-EX 实装】+ Module B-2 全量 `38/38` 专属 Spine 动作统一晋升【`55` 总动画 / `48` 张专属卡 = `100%` 全 29 金卡 + `84.51%` 出牌覆盖，`0` 图集重排】）** 生产部署与 Steam `mods/` 9/9 1:1 实装（`GeminiSilent.pck` `e662cbb4cdee40fb` / `13.66 MiB`，`GeminiSilent.dll` `ea23b0d042e2e9e8`，`GeminiSilentCards.pck` `b5e61e01fae6db99` / `105.14 MiB`，`hakimi.spine-json` `130d86b6df972ae6`，`card_action_routes.json` `092c67002bf55f5d`）；同步加固 `tools/build_and_deploy.ps1` 防覆盖 55 动画骨架，完成 4/4 Godot `4.5.1` 双模式无头冒烟（含新建 `smoke_b2_55anims_pck.gd` 真 PCK 独载与工程挂载双 `EXIT=0`、`0` VFX 槽泄漏）与全量保护文件零漂移核验。

- **`D-017`（`CONFIRMED / SEALED`）**：完成用户终审签收包 #2A（**Wave EX-3 压轴 9 张稀有金卡 AAA `v2.0 R2`**）热更部署与 Steam `mods/` 9/9 1:1 实装，正式达成 **静默全池 `29 / 29 = 100.0%` 金卡/古遗物全部 AAA `v2.0` 满血上线**（Module A-EX 累计 **`29 / 44` LIVE**）；`GeminiSilentCards.pck` = `d12f0d764748c3ec`（`105.48 MiB` / `369` 文件）、`GeminiSilent.pck` 逐字节不变（`e662cbb4cdee40fb`）、`GeminiSilent.dll` = `929ac137ad8b9e27`（`.NET 9 Release` 0W/0E），`166/166` 未动卡 + `184/184` `.png.import` + `12/12` 保护文件 `0` 漂移，3/3 Godot `4.5.1` 无头冒烟 `EXIT=0`。

- **`D-018`（`CONFIRMED / SEALED`）**：完成用户终审签收包 #2B（**Wave EX-4A 8 卡 `ex4a_v2_r3` + Wave EX-4B 7 卡 `ex4b_v2_r2` = 压轴最后 15 卡**）大收官部署与 Steam `mods/` 9/9 1:1 实装，正式达成 **Module A-EX `44 / 44（100.0%）` 封版 + 静默全池 `92 / 92（100.0%）` 卡面 + Module B-1/B-2 `55` Spine 动画（`48` 专属卡）全部 100% LIVE**；`GeminiSilentCards.pck` = `b2ef31064394d590`（`105.95 MiB` / `369` 文件）、`GeminiSilent.pck` 比特级不变（`e662cbb4cdee40fb`）、`GeminiSilent.dll` = `6fb1aa45e8b5da23`（`.NET 9 Release` 0W/0E），`154/154` 未动卡 + `184/184` `.png.import` + `12/12` 保护文件 `0` 漂移，3/3 Godot `4.5.1` 无头冒烟 `EXIT=0`。

- **`P-005` / `P-006` & `D-019`–`D-022`（`CONFIRMED / SEALED`）**：确立永久《动画与特效十大核心准则宪法（`P-006`）》（机制意图决定演出边界、动作驱动特效 0 躯干光带、角色 3/4 立体空间纵深、纯 2D 扁平彩玻美学、毒雾通透朦胧 `≤0.54`/`≤0.46`、Zone A 双层脚下纯水平星盘 `rotation=0 & Y=0`、38 骨二级物理与 30/60/144fps 纯 `u_time` 帧率无关、Tier S/A/B 三档克制分级、`≥4` 态多 Buff 自动柔化 `0.0%` 遮脸）；以用户终签的 5 卡 `D-021 v2.2` 剧场版为标杆，完成 **Module B-3 全量实装上线（Milestone #11，`D-022`）**：全 55 动画（954 万三角形 `0` 翻转）、12 枚无损 `vfx_hd/`、12 份纯 `u_time` VFX Shader、23 套常驻状态光环（26 个 IL 验真 `*_POWER`）、92+3 路由机制边界引擎、2.35s 全屏《华丽收场》与 100% 只读 C# 零竞态桥接（`16/16` Harmony 2.4.2 补丁实检 + 本地原版绿蛇静默 + 3 项 BaseLib 热开关），`GeminiSilent.pck` = `0af3b124115c1bfd`（`21.32 MiB`, `80` 文件）、`GeminiSilent.dll` = `f8b0878976485f83`、`17/17` 受保护文件 `0` 漂移、`3/3` 真 PCK 独载冒烟 `EXIT=0`、Steam `mods/` `9/9` 1:1 实装。

## Recently Completed
- **Teamwork 3 — 🚀 `v0.9.3` 全栈最新测试版上线（Boss 战 5 FPS 根治 + 中英双语 `哈基米`/`Hakimi` + 假商人统一 + 选人大幅悬浮动态立绘 v3 + 死亡永久双彗星 v3 + 斩杀 `v4.7` 异色瞳与厚底短靴全统一，Steam `mods/` `9/9` 1:1 实装 & GitHub Release `v0.9.3` 公开！）（`2026-12-14`）**：经 Layer 3 `ultimate_auditor` 6 大支柱 Gate B `✅ APPROVE`（`work/qa/audit_v1_0_0_rc3_gate_b_r01.md`）、`verify_pck.py` `4/4 OK`、`VerifyWave2Harmony` `77/77 PASS`、`5/5` 真 PCK 独载冒烟 `EXIT=0` 与 Steam `mods/` `9/9` SHA-256 1:1 实装（详见 `D-028`）。
- **Teamwork 3 — 🚀 `v0.9.2` 体验版热修复发布（全量 10 件遗物/图鉴圆头/地图标/选人标原版同尺幅标定 + 永久移除所有版本硬限制，Steam `mods/` 1:1 实装 & GitHub Release `v0.9.2` 上线！）（`2026-12-14`）**：实测 `SlayTheSpire2.pck` 原版全职业图标尺幅，重导出 `38/38` 无损 PNG（10 遗物 `248/79 px`、顶栏/图鉴圆头 `72×79`、地图图腾 `49×56`/`46×53`、能量标 `70×72`/`22×22`、选人标 `130×191`，纯白 0 黑晕、轮廓 `ol_bdr=0`），同步移除全部 4 模块清单与 Workshop 模板的 `min_game_version` / 依赖 `min_version` 硬限制（`5/5` 实机 `ModManifest.ReadFromStream` `0` 报错验证），获 Layer 3 Gate B `✅ APPROVE`（`work/qa/audit_v0_9_2_icons_noversion_gate_b_r01.md`）、`verify_pck.py` `4/4 OK`、`5/5` 真 PCK 独载冒烟 `EXIT=0` 与 Steam `mods/` `9/9` SHA-256 1:1 实装。
- **Teamwork 3 — 🚀 `v0.9.1` 实机热修复补丁上线（Commit `c304575` & 公开 GitHub Release `v0.9.1`）（`2026-12-14`）**：完成全部 6 项实机反馈修复 + BaseLib `17/17` 静态配置 + `KillShowPatch` `FullHitDamage` 溢出遥测部署与公开上线。
- **Teamwork 2 里程碑 #13 — 🚀 Wave 2 体验版全量实装上线（地图图腾 D + 14 Cut-in + 选人观星台 + 50/50 双睡姿动态双星篝火 + 3/4 下蹲全周双星商人 + 全 92 卡 `v1.1-zero-loss` 主体比例重构 + 斩杀 v3.0 抢先占位，Steam `mods/` 1:1 实装！）（`2026-12-14`）**：经 Layer 3 Gate B R02 `✅ APPROVE`、`62/62` 实机 `sts2.dll` Harmony 反射验真、RTX 4070 Ti 实机 Vulkan GPU 3 联校验 `0` 报错/`0` RGB 暗化（`1.0143×`/`1.0165×`/`1.0145×`）、`verify_pck.py staging` `4/4 OK`、`5/5` 真 PCK 独载 Godot `4.5.1` 冒烟 `EXIT=0` 及 Steam `mods/` `9/9` SHA-256 1:1 实装（`GeminiSilent.dll` `752966A3CF065473`、`GeminiSilentCards.pck` `74495A7DD76683EB`、`GeminiSilentIcons.pck` `EFD2C188EFB5DA73`、`184` 文件 `0` `sleep2` 残留）。
- **Teamwork 2 里程碑 #12 — 🎨 Wave 1 全量实装上线：Module C-1（`47/47` 联机四手/UI/五层能量球/10 遗物）+ Module D（全 6 表 `107` 键汉化 + 工坊页）+ 两张先古牌竖版 `5:7` 修复（Steam `mods/` 1:1 实装！）（`2026-12-14`）**：极速根治实机发现的 `Suppress` / `Wraith Form` 两张先古牌 `AncientPortrait` 拉伸问题（原生竖版重构导出 `606×852` HD / `500×702` Atlas 并避让顶部横幅）；完成 Module C-1 全部 `47/47` 无损 `CompressedTexture2D`（含 Layer 3 纯白 `#FFFFFF` 法医 0 黑晕终验）与 Module D 全 6 表 `107` 键汉化 + `37/37` 实机 Harmony C# 补丁（`0W/0E`），通过 `4/4` 真 PCK 独载冒烟 `EXIT=0` 与 Steam `mods/` `9/9` SHA-256 1:1 匹配（`GeminiSilent.dll` `F2AE567A49939C6D`、`GeminiSilentCards.pck` `4BC3856832533C25`、`GeminiSilentIcons.pck` `6FDEF3BFF8BE0A2B`、`GeminiSilentText.pck` `21F38070657E5EA9`）。
- **Teamwork 2 里程碑 #11 — 🎬 Module B-3 哈基米剧场版全栈实装上线（`55` 动画 + `23` 常驻/`26` `*_POWER` + `92` 路由机制边界 VFX + 全屏《华丽收场》+ C# 零竞态桥接，Steam `mods/` 1:1 实装！）（`2026-12-14`）**：完成 5 卡剧场版 `v2.2`（3 层角色立体后方纵深纯 2D 彩玻三灵龙、通透朦胧毒雾、脚下纯水平双层自转星盘+3 实时幽魂重影、折光星夜棱镜斗篷析出双小刀零敌伤、零躯干光带双臂挥刃 4 次元斩+12 月华晶刃+响指超新星《华丽收场》）用户正式批准，固化 `P-006` 十大准则宪法至 `docs/animation-and-vfx-constitution.md` / `AGENTS.md` / `DECISIONS.md`；经 Layer 1 总蓝图 → Layer 3 Gate A `✅ APPROVE` → 双路并行沙盒与 C# 实装 → Layer 3 Gate B `✅ APPROVE` 后原子晋升至 `godot/GeminiSilent/`，运行官方 `build_and_deploy.ps1` 完成 `.NET 9 Release` 0W/0E（`16/16` Harmony 2.4.2 目标验真）、`verify_pck.py staging` `4/4 OK`、`17/17` 受保护文件 `0` 漂移、3/3 真 PCK 独载无头冒烟 `EXIT=0`（含新建 `smoke_b3_full_rollout_pck.gd`）及 Steam `mods/` `9/9` 1:1 SHA-256 实装。
- **Teamwork 2 里程碑 #10 — 🎊 大收官部署：Wave EX-4A（8 卡）+ Wave EX-4B（7 卡）压轴 15 卡上线（Module A / A-EX 全 `44/44` & `92/92` + Module B-1 / B-2 全 `55` 动作 Spine 100% 封版实装！）（`2026-12-13`）**：将用户批准的签收包 #2B（EX-4A `ex4a_v2_r3` 8 卡 + EX-4B `ex4b_v2_r2` 7 卡，共 30 枚纯 Lanczos 无损 RGB PNG）安装至 `silent/`，其余 77 卡（`154/154` PNG）、`184/184` `.png.import` 与 12 项保护资产 `0` 漂移；完成 `.NET 9 Release` 0W/0E 编译、`verify_pck.py staging` `4/4 OK`（`GeminiSilent.pck` 保持比特级不变 `e662cbb4cdee40fb`，`GeminiSilentCards.pck` `b2ef31064394d590` / `105.95 MiB`）、Steam `mods/` `9/9` SHA-256 1:1 实装，以及 3/3 Godot `4.5.1` 无头冒烟（`smoke_cards_batch07_92cards.gd` PCK-only & 工程挂载 + `smoke_b2_55anims_pck.gd` TRUE PCK-only 全部 `EXIT=0`）。
- **Teamwork 2 里程碑 #9 — 🏆 Wave EX-3 压轴 9 张稀有金卡 AAA `v2.0 R2` 热更上线（全池 `29 / 29 = 100.0%` 金卡/古遗物全部 AAA `v2.0` LIVE，Module A-EX `29 / 44` 实装）（`2026-12-13`）**：将用户批准的签收包 #2A（`fan_of_knives`、`storm_of_steel`、`corrosive_wave`、`burst`、`sneaky`、`grand_finale`、`knife_trap`、`nightmare`、`shadowmeld` 共 18 枚纯 Lanczos 无损 RGB PNG）安装至 `silent/`，其余 83 卡（`166/166` PNG）、`184/184` `.png.import` 与 12 项保护资产 `0` 漂移；完成 `.NET 9 Release` 0W/0E 编译、`verify_pck.py staging` `4/4 OK`（`GeminiSilent.pck` 保持比特级不变 `e662cbb4cdee40fb`，`GeminiSilentCards.pck` `d12f0d764748c3ec` / `105.48 MiB`）、Steam `mods/` `9/9` SHA-256 1:1 实装，以及 3/3 Godot `4.5.1` 无头冒烟（`smoke_cards_batch07_92cards.gd` PCK-only & 工程挂载 + `smoke_b2_55anims_pck.gd` PCK-only 全部 `EXIT=0`）。
- **Teamwork 2 里程碑 #8 — 🚀 Package #1 生产上线：Wave EX-1（10 卡）+ Wave EX-2（10 卡）AAA `v2.0` 卡面重绘（`20/44` A-EX）+ Module B-2 全量 `38/38` 专属 Spine 动作晋升（`55` 总动画 / `48` 专属卡，Steam `mods/` 1:1 实装）（`2026-12-13`）**：将用户审批通过的 Wave EX-1（Phase 1 经典 10 卡，40%→63.76% 出牌核心）与 Wave EX-2（首批 10 张旗舰金卡）共计 40 张无损 RGB PNG 安装入库（`144/144` 未动卡与 `184/184` `.png.import` 零漂移）；将 Stage 2 过审的统一 55 动画骨架 `hakimi_b2_55anims_stage2.spine-json`（`130d86b6df972ae6`）逐字节晋升至生产 `hakimi.spine-json` 并更新 `card_action_routes.json` 至 `v2.0`（`38` 专属 B-2 + `10` Phase 1 + `44` B-1 = `92/92`，`hakimi_director.gd` 与 C# 源码零侵入直通）；加固 `tools/build_and_deploy.ps1` 默认保护已晋升的 55 动画骨架（`-RebuildBaseSpine` 显式开关）；完成 `.NET 9 Release` 0W/0E 构建、`verify_pck.py staging` `4/4 OK`、Steam `mods/` `9/9` 文件 SHA-256 1:1 匹配校验、4 枚封版图集与全部受保护文件 `0` 字节漂移校验，以及 4/4 Godot `4.5.1` 无头冒烟（`smoke_b2_55anims_pck.gd` 真 PCK 独载 & 工程挂载 + `smoke_cards_batch07_92cards.gd` PCK 独载 & 工程挂载全部 `EXIT=0`）。
- **Teamwork 2 里程碑 #7 — 🎉 终局 Batch 07 `v2.0 R2` AAA 广角标杆封版（`92 / 92 = 100.0%` 全静默活跃卡满编上线！）+ `STS2-AI-Advisor` 数据驱动战略拍板（`2026-12-13`）**：针对 Batch 07 经 3 卡旗舰打样（`#08/#02/#07`）验证并铺开 **AAA *Shadowverse / Arknights E2* 18–20mm 广角透视 + 4 层爆裂复合特效 + 鲜活动漫演技** 新标杆；Batch 07 `v2.0 R2` 实现 5 卡首抽锁定（`15/15` SHA-256 零漂移）+ 5 处 0-API 像素锁死无痕精修（`#03` 左鞋清蝴蝶结、`#04` 漩涡环与铜边零伪符文、`#07` 右腿星环裸胫外蝴蝶结、`#08` 三连法阵纯几何刻度、`#09` 8× 远端玫瑰粉右瞳+左腿深袜口，全员 `non-patch MAE = 0.000000`），未修改 `tools/art_qc.py` 双档 `7/7 FULL PASS`（HD **`H_std = 1.99°`** 破 2° 纪录、`V_std = 1.33%`），获 Layer 3 Gate B R02 `10/10 ✅ APPROVE` 与用户审批封版；完成 `.NET 9 Release` 0W/0E 构建、`verify_pck.py` 4/4 OK（`GeminiSilentCards.pck` `104.53 MiB` / `369` 文件、`GeminiSilent.pck` 逐字节不变 `859c46aa957ec4bb`）、`170/170` 前序资产零漂移、4/4 Godot `4.5.1` 无头冒烟（含新建 `smoke_cards_batch07_92cards.gd` PCK-only & project-mounted 全 92 卡 184 贴图 `EXIT=0`）与 Steam `mods/` 9/9 1:1 部署；同步完成 `STS2-AI-Advisor` `silent_v0114.e2ew` 200 局（112,431 次出牌）实测审计与 44 卡 A-EX 蓝图落盘，Wave EX-1 获 Gate A `✅ APPROVE` 并已产 7/10 原画。
- **Teamwork 2 里程碑 #6 — `P-004` 立体头身视角×情绪宪法入宪 + Module A Batch 06 `v2.0 R2`（12 卡，累计 `82/92 = 89.1%`）封版与 Steam 1:1 部署（`2026-12-13`）**：将 `P-004` 永久宪法写入 `AGENTS.md` §4 与 `DECISIONS.md`；完成 Batch 06 历经 `v1.2 R2` 4 卡大场景特效升级（`#03 华丽收场`、`#04 刀刃陷阱`、`#07 幻影之刃`、`#12 紧勒`）与 `v2.0 R2` 7 卡 `P-004` 电影级立体视角重构（`#02/#06/#07/#08/#09/#10/#11`，正面占比降至 `2/9 = 22.2% ≤ 25%`）+ 4 处 0-API 像素锁死精修（`#06` `1→3` 复制+右弯呆毛、`#08` 原生精灵翻正呆毛、`#09` 抹净右腿误加炭紫袜边、`#10` Gamma 2.2 清除隐藏弧形穹顶），全程 0 付费 API 消耗 + 纯 Lanczos 导出，经 Layer 3 Gate B R02 `12/12 ✅ APPROVE`（`H_std=3.27°`, `V_std=1.36%`）与用户正式审批；完成 `.NET 9 Release` 4-Pack 编译（0 Warning/0 Error）、`verify_pck.py` 4/4 OK（`GeminiSilentCards.pck` `92.09 MiB` / `329` 文件，`GeminiSilent.pck` 逐字节不变 `859c46aa957ec4bb`）、3 套 Godot `4.5.1` 无头冒烟（`smoke_cards_batch06_82cards.gd` PCK-only & project-mounted 双模式 `EXIT=0`）、146/146 既有封版资产零漂移与 Steam `mods/` 9/9 SHA-256 1:1 部署；同步完成压轴 Batch 07 `v1.1`（`P-004` 0% 正面朝屏，Gate A `10/10 ✅ APPROVE` + 用户批准）启动全速生图。
- **Teamwork 2 里程碑 #5 — 永久表情/视线/动作红线固化 + Module A Batch 05 `v2.1 R2`（12 张奇巧/弃牌/策略卡，累计 `70/92 = 76.1%`）封版与 Steam 1:1 部署（`2026-12-11`）**：将用户确立的新永久红线固化至 `AGENTS.md` §4 与 `docs/teamwork2-optimization-and-governance-plan.md`；保留 `#07 连续反弹` / `#10 必备工具`（6/6 PNG 逐字节一致），对 10 卡执行 `v2.1` 深度重绘并完成 `#02 爆发`（亚像素光学融合 `MAE=1.388/255` 去左脚踝蝴蝶结＋零右耳饰）与 `#06 本能反应`（背景圆拱改纯直角石梁＋柔压左下闪光）2 处 0-API 局部精修，全程 0 付费 API 消耗 + 纯 Lanczos 导出，经 Layer 3 Gate B R02 `12/12 ✅ APPROVE`（9/9 人物卡 0 看镜头笑、`H_std=2.48°`、`V_std=0.83%`）与用户审批通过；完成 4-Pack 全量编译（0 Warning/0 Error）、`verify_pck.py` 4/4 OK（`GeminiSilentCards.pck` `78.30 MiB` / `281` 文件）、3 套 Godot `4.5.1` 无头冒烟（`smoke_cards_batch05_70cards.gd` PCK-only 与 project-mounted 双模式 `EXIT=0`）、122/122 既有封版资产零漂移与 Steam `mods/` 9/9 SHA-256 1:1 部署；同步完成 Batch 06 `v1.1`（Gate A R02 + 用户确认）与 Batch 07 `v1.0`（Gate A R01）全 92/92 剧本归档。
- **Teamwork 2 里程碑 #4 — Module A Batch 04 `v1.2`（12 张剧毒炼金与减益专场，累计 `58/92 = 63.0%`）封版与 Steam 1:1 部署（`2026-12-10`）**：严格执行生图前 12 卡方案确认制、7 卡深度艺术升级 `v1.1`（`#02` 亲手戳泡、`#04` 纯酸液海啸清零卡牌、`#06` 爆破碎盾弱点暴露、`#07` 三层浓厚迷雾荒沼、`#09` 虚幻棱镜星影哈基米特效、`#10` 360° 球形冲击波剧毒核爆、`#11` 强斜角星宿群蛇张力）与 `#02 咕嘟冒泡 v1.2` 纯毒零武器重构，全程零付费 API 消耗 + 纯 Lanczos 导出，经 Layer 3 Gate B `12/12` 首次全票 `✅ APPROVE` 与用户签字封版；完成 4-Pack 全量编译（0 Warning/0 Error）、`verify_pck.py` 4/4 OK、3 套 Godot `4.5.1` 无头冒烟（`smoke_cards_batch04_58cards.gd` PCK-only 与 project-mounted 双模式 `EXIT=0`）、98/98 既有封版资产零漂移与 Steam `mods/` 9/9 SHA-256 1:1 部署；同步完成 Batch 05 `v1.1` 剧本并获 Layer 3 Gate A R02 `✅ APPROVE`。
- **Teamwork 2 里程碑 #3 — Module A Batch 03 `v1.2 R2`（12 张飞刀科技专场，累计 `46/92` 跨越 50% 里程碑）封版与 Steam 1:1 部署（`2026-12-10`）**：严格执行生图前 12 卡方案确认制、12 组完全独立色相、两件式 1:1 高定胸衣锁死与 5 卡动态非并列/背景深度升级，全程零付费 API 消耗 + 纯 Lanczos 导出，经 Layer 3 Gate B R02 12/12 `✅ APPROVE` 与用户签字封版；完成 4-Pack 全量编译（0 Warning/0 Error）、`verify_pck.py` 4/4 OK、3 套 Godot `4.5.1` 无头冒烟（`smoke_cards_batch03_46cards.gd` 双模式 `EXIT=0`）与 Steam `mods/` 9/9 SHA-256 1:1 部署。
- **Teamwork 2 里程碑 #2 — Module A Batch 02 `v2.2`（12 张满血卡面，累计 `34/92` 活跃卡）封版与永久治理升级（`2026-12-10`）**：永久固化生图前概念方案确认制、Zone ② 1:1 华丽服饰锁死与统一日系敌方画风至 `AGENTS.md` §4 与治理计划文档；全程采用内置云端 `image-generator`（0 API Token 消耗）+ 纯 Lanczos 导出完成 Batch 02 12 卡（含 `#03 背刺` 侧背身半脸修罗阴森特写、`#08 尖啸` 飞机耳暗影竖瞳面部特写、`#04 无尽刀刃` 方案 4A 星穹莫比乌斯星门等精细迭代），通过 Layer 3 Gate B 12/12 `✅ APPROVE` 与用户签字封版；完成 4-Pack 全量编译（0 Warning/0 Error）、3 套 Godot `4.5.1` 无头冒烟（`GATE2C_EXIT=0`, `MODULE_B1_EXIT=0`, `CARDS_34_EXIT=0`）与 Steam `mods/` 9/9 SHA-256 1:1 部署。
- **Teamwork 2 里程碑 #1 — Module B-1（92 卡零改骨路由）+ Module A Batch 01 v2.0（12 张满血卡面）封版与 Steam 1:1 部署（`2026-12-10`）**：升级 `CardActionPatch.cs` 与 `hakimi_director.gd` + `card_action_routes.json` 实现 92/92 活跃静默卡零改骨动作路由及 Active-Card Rim Override Latch；按 `D-009`（内置云端 `image-generator` 0 API 消耗 + 逐卡原版意象独立场景）完成 Batch 01 v2.0 12 张满血卡面并通过 Layer 3 Gate B 14/14 6 区终审与用户签字封版；完成 4-Pack 全量编译、3 套 Godot `4.5.1` 无头冒烟（`GATE2C_EXIT=0`, `MODULE_B1_EXIT=0`, `CARDS_22_EXIT=0`）与 Steam `mods/` 9/9 SHA-256 1:1 部署（累计实装 `22/92` 卡）。
- **Teamwork 1 正式封版、经验沉淀与 Teamwork 2 交接（`2026-12-10`）**：终极审核层 `ultimate_auditor` Gate B R65 6 区零盲区全扫 + 全栈工程/Godot 无头冒烟通过（`✅ APPROVE`），用户回复「确认封版」；已沉淀 14 大类踩坑与三层治理宪法至 `docs/teamwork2-optimization-and-governance-plan.md`、更新 `AGENTS.md` §4 与 `HANDOFF.md`，完成 GitHub 里程碑同步并创建宏观多子代理交接会话 `mode 制作的 teamwork 2`。
- **Gate #2C v3 阶段二全炫彩成品落地（`D-008`）**：在用户正式签字确认 R63 裸动作/双膝/双耳/A1+A2 与 `7.7:1` 极锋锐冰晶飞刀后，全量激活 26/26 原生 Page-2 炫彩特效 + 4 重实时半透明幻彩分身 + 5 组 `CPUParticles2D` 粒子爆发 + `rim_prismatic_overdrive`，全 17 动画实现 `0` 翻转网格三角形，完成 `tools/build_and_deploy.ps1` 4-Pack 终版编译校验与 Steam `mods/` 9/9 SHA-256 1:1 部署，升级桌面审阅器并录制全新 60fps 旗舰演示片与两张 `3600px` 成品审验大盘。
- **Gate #2B+ Round 50 正式锁定**：完成 75 件纯净原画解剖拆分、双系统面部架构定型（删除代码手绘假嘴、保留原画直扣 `mouth_01/02` + 独立双眉 + 眼睑随动 + 6 套原生整脸）、`4096×2048` 真无损 `VP8L` 图集打包与 1:1 切线空间法线图 360° 边缘光实机验证，获独立 QA Round 50 `✅ APPROVE` 及用户正式终签（详见 `D-007`）。
- **Gate #2A v10 Round 40 正式锁定**：完成零接缝保色相凸组合校色与精准去腮红（2304px 接缝 `= 0`、24/24 核心保护区 `0 px`、PIL/Float HSV 全绿），获用户正式回复「确认」签字，已逐字节晋升为 `hakimi_combat_3q_right_master.png` / `_4k.png` 并导出 `docs/approved-previews/combat_master_3q_preview.jpg`。
- 完成 Phase 1 v2 规范升级与 4 卡定向返工（`#01 打击` / `#03 中和`彻底重绘 / `#05 小刀` / `#08 杂技`），全套 10 卡升级至 `1000×760` + `500×380` 并通过 QA Round 16 与用户正式验收。
- 修复 `hakimi_card_frame.gdshader` `COLOR` 双乘 Bug（改为 `varying vec4 modulate_color`），升级 `CardPortraitPatch.cs` 双清晰度路由（手牌 `atlas/ 500×380`、放大 `hd/ 1000×760`、兼容 `afterimage` / `after_image`），加固 `CreatureVisualsPatch.cs`（`NCreature._Ready` `[HarmonyPrefix]` 提前替换骨骼 + `[HarmonyPostfix]` 兜底与 `SpineBody` 刷新 `idle_loop`）。
- 升级 `tools/spine_builder/build_hakimi_spine.py` 为色度抠图零白边 + 24 骨骼平滑加权 Spine `4.2.43` 三角蒙皮网格（零重影、脚底防滑步）+ 7 组官方静默动画（新增 `relaxed_loop`）+ 真实前向蒙皮 QC 预览图 `work/previews/phase1_spine/hakimi_spine_preview.jpg`。
- 装入 20 张无损 `VP8L` 卡面至 `godot/GeminiSilentCards/`，完成 `tools/build_and_deploy.ps1` 全链路编译、Godot `4.5.1` 导入、PCK v3 校验、无头 Godot 冒烟验证并部署四包至本地 `Slay the Spire 2\mods\`。

## Current Problems
- **`D-034 v3` 待用户视觉签收**：9 项先锋常驻能力 `v3` 已完成构建与技术冒烟，但尚未获得用户显式签收（禁止标 `CONFIRMED` 或封版）；同时本地暂留 7 组未用 `vfx_hd` 与 1 份未用 Shader 待签收后清理。
- **外部生图后端中断**：`image-generator`（`gemini-nano-banana-3`）于 `2026-12-15` 连续 2 次 `HTTP 503 UNAVAILABLE`（无容量），已停止盲目重试。
- **本地 65 份未提交 WIP**：`v1.1.0` 未签收代码/着色器/卡面/贴图保留在本地工作区，未合入 `main`；`origin/main` 代码、Steam `mods/`、GitHub Release 与 Steam 创意工坊均维持 `v1.0.2`。
- **深层未解议题与未测平台**：去“AI 味”、下一代斩杀演出、92 卡重绘范围与 24 Buff 视觉预算等 10 大悬案详见 [RETROSPECTIVE.md](RETROSPECTIVE.md) §4；Steam Deck 与多人联机多静默尚未实机验证。

## Next Steps
1. **协同评审 `D-034 v3` 或研讨 `RETROSPECTIVE.md` §4 核心难题**：待用户签收 `v3` 后清理废弃残留（`ROADMAP.md` `T2-B2`），并对 Wave 2 剩余 6 项能力先走视觉意象多选确认门再实现。
2. **重启卡面范围拍板**：特效验收后确定 `v1.1.0` 卡面范围（`6 / 12 / 29 / 92`），保留新版 `致命毒药 (A)` 与 `生存者`，按 `1.0–1.3×` 前臂短匕比例重绘 `打击 v2`。
3. **`v1.1.0` 封版发布（严格门禁）**：完成全包 `.NET 9 Release` + 4-Pack 打包 + `verify_pck.py` + `5/5` 冒烟 + `VerifyWave2Harmony` + GPU 压测 + Layer 3 Gate B + 公开文案防剧透复核，**获用户显式签收后**再同步 Steam `mods/`、推 `main`、发 GitHub Release `v1.1.0` 与增量更新 Steam 创意工坊 `3856169758`。
4. **中长期规划**：详见 [ROADMAP.md](ROADMAP.md)（`v1.2.0`、`v1.3.0+` 与独立 R&D 轨）。

## Important Constraints
- 零玩法侵入（`affects_gameplay: false`）；严禁抄袭 `ClaudeFool` 或任何第三方 Mod 资产/代码；严禁将 Mega Crit 版权文件、大模型权重、下载的参考原图（`work/`）提交至 Git。
- Godot 4 Release 防闪退 `is_instance_valid` 铁律；联机本地玩家归属隔离；BaseLib 全开关回退；Steam Deck 3 档画质预设。
- 未经用户实机验收 Phase 1 MVP 前，不得擅自启动剩余 108 张卡面全量批产。

## Development Notes
- 公开视觉参考归档：`https://github.com/shuaizenge/ai-girls`（`characters/gemini/`）、`https://github.com/lmy414/ai-chan-sheets`（`参考原图/10_Gemini娘` 与 `设定图/10_Gemini娘`），仅本地下载至 `.gitignore` 忽略的 `work/refs/` 对齐使用。
