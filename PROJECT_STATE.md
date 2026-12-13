# Project State

## Project Goal
为《杀戮尖塔 2》（*Slay the Spire 2* `v0.114.0`）的静默猎手（The Silent）制作对标 `Claude大小姐（愚者皮肤）` 体验的全套二次元外观与高燃演出 Mod（免费非商业 Steam 创意工坊同人项目），游戏内角色名替换为「哈基米」，忠实还原 ZipZipPipe（胖次狐）原版「四角星猫耳」Gemini 娘设定，零玩法侵入（`affects_gameplay: false`）。

## Current Status
- **阶段**：**Teamwork 2 方案三（主 A + 轻量 B-1）突破全卡池 89.1% 里程碑（冲刺最终 10 卡收官！）**：已完成 **STS2 `v0.114.0` 真实 92 张活跃静默卡全量摸底与全 92/92 剧本 Gate A 放行**、**Module B-1（全 92 卡零改骨动作与流派边缘光路由 + Active-Card Rim Override Latch）**、用户永久宪法 **`P-004`（头部偏向视角 × 身体转向姿态 × 情绪微表情强制丰富化，单批正面 `0°–35°` 占比 `≤ 25%` + 3D 真单侧手性解禁）**，以及 **Module A Batch 01–06（共 72 张新卡 + Phase 1 10 张 = 累计 `82 / 92 = 89.1%` 满血活跃卡实装，0 付费 API 消耗）** 的封版验收与本地 Steam `mods/` 9/9 1:1 部署；压轴 **Batch 07 `v1.1`（最后 10 张，0/7 正面朝屏，Gate A `10/10` 过审且获用户批复）** 正在内置云端全速制图，完成后即达成 **`92 / 92 = 100.0%`** 静默全活卡竣工！
  - **视觉基准与 Gate #1**：已正式锁定路线 A 并永久退役受损的 `GeminiSilent_Hakimi_v2.safetensors` LoRA；三视图与 8 格表情表（`work/previews/gate1_submit/`）全部通过 `tools/art_qc.py` v2.0 验收。
  - **Phase 1 首批 10 张核心卡面（v2，已通过用户正式验收）**：10/10 满血升级至官方 STS2 **`1000×760`** 详情卡 + **`500×380`** 2× 手牌图集（无损 WebP `VP8L`，无 Mipmap）并已打包进 `GeminiSilentCards.pck`。
  - **Gate #2A 战斗母版（Round 40 用户正式终签锁定，详见 `D-006`）**：已晋升锁定 `work/previews/gate2a_combat_master/hakimi_combat_3q_right_master.png`（`2304×2304`, SHA `ba0e9d6582db8471`）与 `hakimi_combat_3q_right_master_4k.png`（`4096×4096`, SHA `13e70b327456f88a`），并留存参考预览 `docs/approved-previews/combat_master_3q_preview.jpg`；正式淘汰本地 SDXL 核心制图管线，锁定云端官方 Gemini API 主生产管线（0% RealESRGAN）。
  - **Gate #2B+ & D-008 75 件纯净原画双系统解剖拆件 + 双页无损图集**：主图集 `hakimi.png`（`4096×2048`, SHA `108444f05dca543e`）、1:1 切线空间法线 `hakimi_normal.png`（`cc6774d3bab8c1df`, 19/19 面部纯平 `(128,128,255)`）、无损 `VP8L` `hakimi_parts_atlas.webp`（`5b54a73f5173f62a`, `max_diff=0`）与 Page-2 26 枚原生炫彩特效图集 `hakimi_vfx.png`（`2048×2048`, SHA `e7fff513df67fd80`, 含 `7.7:1` 针尖冰晶飞刀、`vfx2_sonic_star_ring` 与 `vfx2_blade_summon_rune`）。
  - **Gate #2C v3 旗舰战斗骨架与实机演出（详见 `D-008`）**：完成 **`110` 骨骼（82 角色骨 + 28 双层 VFX 骨）/ `96` 槽 / `16` 零翻转加权网格 / 保体积球铰双膝 / 2 眼白遮罩 / `17` 套灵动反差派动画**（7 官方 + 10 Phase 1 专属卡牌，100% 忠实 STS2 机制张数）、`hakimi_rim_light.gdshader`（含 Page-2 零串色护栏与 `rim_prismatic_overdrive`）、`hakimi_director.gd`（4 重实时半透明幻彩分身 + 5 组 `CPUParticles2D` 炫彩粒子 + Steam Deck 三档画质）与 `CardActionPatch.cs` 零玩法侵入 Hook。
- **决策状态**：`D-001 ~ D-014`、`P-001 ~ P-004` **全部 `CONFIRMED`**。

## Architecture / Structure
- 四包解耦架构：
  - `GeminiSilent`（核心 `GeminiSilent.dll` + `GeminiSilent.pck`）：BaseLib 全开关配置、Harmony 补丁（卡框/双清晰度卡面/骨骼 Prefix+Postfix 联机隔离/卡牌专属动作 Hook/中文文案）、蓝紫幻彩卡框与 360° 边缘光 Shader、`is_instance_valid` 演出脚本（4 重半透明幻彩分身 + 5 组炫彩粒子）、**`110` 骨骼 / `96` 槽 / `16` 零翻转网格 / 双页图集（26 枚原生 Page-2 炫彩精灵）/ `17` 动画** 2-Bone IK + 保体积球铰双膝 Spine `4.2.43` 旗舰骨骼；
  - `GeminiSilentCards`（纯 PCK）：已封版实装 **82 / 92 张（89.1%）** 活跃静默卡面（Phase 1 10 张 + Batch 01–06 共 72 张，均为 `hd/` `1000×760` + `atlas/` `500×380` 无损 `VP8L`，仅余压轴 Batch 07 最后 10 张冲刺 100%）；
  - `GeminiSilentIcons`（纯 PCK）：静默遗物/能量/处决大招包骨架（Phase 2/4 填充）；
  - `GeminiSilentText`（纯 PCK）：简体中文「哈基米」角色名与二创文本包（`SILENT.title = "哈基米"`）。
- 核心文档：`README.md`、`AGENTS.md`、`DECISIONS.md`、`HANDOFF.md`、`docs/teamwork2-optimization-and-governance-plan.md`、`docs/color-and-style-spec.md`、`docs/card-and-action-design-guide.md`、`docs/feasibility-and-architecture.md`、`docs/approved-previews/`。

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

## Recently Completed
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
- 无工程阻塞；Module B-1 与 Batch 01–06（累计 **82 / 92 = 89.1%** 活跃卡）已部署至本地 Steam `mods/` 并同步至 GitHub；压轴 **Batch 07 `v1.1`（最后 10 卡，已过 Gate A 并获用户批准）** 正在内置云端高速出图冲刺 100%。

## Next Steps
1. 完成已获批的压轴 **Batch 07 `v1.1`（最后 10 卡，0/7 正面朝屏）** 内置云端制图（0 付费 API 消耗）→ 纯 Lanczos 导出 → Layer 3 Gate B `P-004` & 6 区终审 → Coordinator 目视核验 → 用户签字封版部署，正式达成 **`92 / 92 = 100.0%`** 全静默活跃卡池竣工！
2. 全 92 张卡面封版收官后，向用户汇报全量战果并请用户拍板下一模块（Module B-2 专属新动画 / Module C 遗物·能量·选人·Cut-in·处决大招 / Module D 文本精修·实机回归·Steam 创意工坊发布）。

## Important Constraints
- 零玩法侵入（`affects_gameplay: false`）；严禁抄袭 `ClaudeFool` 或任何第三方 Mod 资产/代码；严禁将 Mega Crit 版权文件、大模型权重、下载的参考原图（`work/`）提交至 Git。
- Godot 4 Release 防闪退 `is_instance_valid` 铁律；联机本地玩家归属隔离；BaseLib 全开关回退；Steam Deck 3 档画质预设。
- 未经用户实机验收 Phase 1 MVP 前，不得擅自启动剩余 108 张卡面全量批产。

## Development Notes
- 公开视觉参考归档：`https://github.com/shuaizenge/ai-girls`（`characters/gemini/`）、`https://github.com/lmy414/ai-chan-sheets`（`参考原图/10_Gemini娘` 与 `设定图/10_Gemini娘`），仅本地下载至 `.gitignore` 忽略的 `work/refs/` 对齐使用。
