# DECISIONS.md — GeminiSilent 关键架构与制作决策记录

状态标签：`CONFIRMED`（已锁定） | `PROVISIONAL`（暂定默认，可调整） | `OPEN`（待探测/待定）

> **当前总状态**：Teamwork 1 全部里程碑与核心决策（`D-001 ~ D-008`、`P-001 ~ P-003`）已**全部正式封版锁定（`CONFIRMED / SEALED`）**。已于 `2026-12-06` 锁定 Gate #1 与 Phase 1 v2 首批 10 张满血卡面，于 `2026-12-08` Gate #2A v10 Round 40 锁定唯一战斗母版，于 `2026-12-09` Gate #2B+ Round 50 锁定 75 件纯净原画双系统解剖拆件、无损 `4096×2048` 图集与 1:1 法线贴图，并于 **`2026-12-10` 完成 Gate #2C v3 全炫彩终版（110 骨/96 槽/16 零翻转网格/26 枚 Page-2 原生特效/17 动画/4 重幻彩分身/5 组炫彩粒子）、4-Pack Steam 1:1 部署、60fps 旗舰录片、终极审核层 Gate B R65 `✅ APPROVE` 与用户正式「确认封版」**。Teamwork 1 全量踩坑总结与 Teamwork 2 治理规范见 [docs/teamwork2-optimization-and-governance-plan.md](docs/teamwork2-optimization-and-governance-plan.md) 与 [HANDOFF.md](HANDOFF.md)。

---

## 已确认决策（CONFIRMED）

### D-001：目标角色与游戏版本
- **状态**：`CONFIRMED`
- **内容**：目标角色为 *Slay the Spire 2*（`v0.114.0`）的**静默猎手（The Silent）**。
- **实测范围**：118 张专属卡面（`images/packed/card_portraits/silent/`）、9 个角色 `.tscn` 场景、3 套 Spine 骨骼（`4.2.43` / `4.2.40`）、12 个飞刀/匕首/毒雾专属 VFX 场景。

### D-002：主角设定方向与流派视觉转译
- **状态**：`CONFIRMED`（已于 2026-12-04 对齐 ZipZipPipe 原版「Gemini 娘 / 哈基米」公开设定并定稿）
- **内容**：忠实还原中文互联网与 `Claude大小姐（愚者皮肤）` 同宇宙的 **ZipZipPipe（胖次狐）《大AI和小AI们》版 Gemini 娘（「哈基米」）** 形象替换静默猎手，保留约 95% 原版高辨识度服饰与猫娘特征，并自然融入静默猎手武器与毒瓶，**禁止改成全黑传统刺客斗篷而丢失原设辨识度**。
- **静默三大流派视觉转译**：
  - **小刀 / 飞刀（Shiv）** → 金边幻彩四芒星晶刃 / 星光飞刃（融合“谷歌亲女儿家里有矿漫天甩刃”与多模态/香蕉画笔等社区二创彩蛋）
  - **剧毒（Poison）** → 蓝紫粉星云蚀雾 / 量子毒瓶（保留微弱青绿高光以保证战局辨识度，配合猫系恶作剧小得意或反差演出）
  - **弃牌 / 残影 / 幽魂形态（Discard / After Image / Wraith Form）** → 双子星全息分身 / 幻彩星光猫影 / 丢错牌健忘委屈与反杀破防反差演出

### D-003：118 张卡面与立绘的绘画路线（正式锁定路线 A）
- **状态**：`CONFIRMED`（`2026-12-06` Gate #1 Round 01 实测后锁定 **Route A**）
- **内容**：正式确立 **路线 A（Route A）：直连 [docs/approved-previews/standing_preview.jpg](docs/approved-previews/standing_preview.jpg) 高保真视觉参考管线 + 局部手术精修（Masked Inpaint / HSV·像素级局部修补）** 为 Phase 1 首批 10 张高频核心卡面、Type 4 核心大牌及全量卡面/立绘的**主生产管线**；同时正式**停用并退役（DISABLED / RETIRED）**在 Gate #1 Round 01 四色对比实测中全面不达标的本地 `GeminiSilent_Hakimi_v2.safetensors` LoRA。
- **理由**：Gate #1 Round 01 同等四色命题对比铁证显示，直连 `standing_preview.jpg` 视觉参考管线在**线条锐度、100% 深星夜藏蓝原版胸衣锁定、三层蓝-紫-粉发色（冠发 `H ∈ [228°, 258°]`）、双星晶直刃共线精度与四色背景解耦**上全面胜出；而 `GeminiSilent_Hakimi_v2.safetensors` 存在 3/4 冠发偏天蓝（`H = 215°–221°` FAIL）、2/4 白抹胸污染、武器崩坏、悬浮毒瓶与异色瞳串色等结构性缺陷，禁止继续用于任何资产生成（ComfyUI 本地仅作为辅助局部修补 / 质检后处理工具，严禁再挂载 `v2` LoRA 出图）。
- **Phase 1 v2 升级拍板（`2026-12-06` 用户复验锁定）**：
  1. **游戏实装满血分辨率升级**：详情卡面（`card_portraits/`）全面升级至官方 STS2 满血规格 **`1000×760`**（Godot 无损 WebP `VP8L`，无 Mipmap 模糊），战斗手牌图集（`card_atlas`）同步对齐 2× 清晰度 **`500×380`**（无损 `VP8L`），全面超越 `668×508` 常规规格；
  2. **QA 一票否决硬门禁增补**：在 `docs/color-and-style-spec.md` 新增 §5 人体比例（~5–5.5 头身）、宽袖手臂解剖连续性与 0.5 秒动作语义可读性硬审查红线。

### D-004：Spine 4.2 骨骼与动作方案（由 AI 决策并主导跑通）
- **状态**：`CONFIRMED`
- **内容**：采用 **AI 主导的「分层立绘 + Python 程序化 Spine `4.2.43` 骨骼生成 + 12–16 组通用动作原型 + Godot 4.5.1 Shader/精灵图集参数化演出」** 混合架构：
  1. **Phase 1 MVP**：先用 Python 生成标准层级化 Spine `4.2.43` 骨骼（`root → hip → torso → head/ears/ahoge/hair/arms/sleeves/legs/tail/ribbons/weapon`，特别包含毛绒猫耳、蓬松猫尾、双丸子头与宽袖飘动层）与 5 组基础循环/触发动画（`idle_loop`、`attack`、`cast`、`hurt`、`die`），直接导入 Godot `4.5.1` 验证全链路跑通；
  2. **Phase 2 升级**：扩展为 60–80 个细拆件、补齐网格变形（Mesh）/长发、宽袖、燕尾飘带与毛绒猫尾次级飘动曲线、猫耳飞机耳/抖动与多种手型/表情切换，以及 12–16 组覆盖静默全部 118 张牌的通用动作原型；
  3. **Phase 4 演出**：用 Godot 4.5.1 GLSL Shader 与 2.5D 精灵图集按牌型/流派叠加差异化幻彩星刃、星云毒雾、双子猫影特效，将原本 118 套手工骨骼动画的成本降低 10 倍以上。
- **理由**：用户不熟悉 Spine 手工绑骨；而 Spine `4.2.43` JSON/二进制 `.skel` 规范透明，程序化生成可版本控制、可复现、易于 AI 持续迭代调整关键帧与曲线，必要时仍可直接导入 Spine 编辑器微调。

### D-005：模块化四包结构与四阶段垂直切片
- **状态**：`CONFIRMED`
- **内容**：拆分为 `GeminiSilent`（核心 DLL+PCK）、`GeminiSilentCards`、`GeminiSilentIcons`、`GeminiSilentText` 四个独立 Mod 包；先做 **Phase 1 MVP（定稿三视图与 LoRA + 工程与 DLL 骨架 + 蓝紫幻彩卡框 + 10 张高频核心卡面 + 程序化基础骨骼）** 跑通进游戏闭环，再按阶段扩充。

### D-006：Gate #2A 唯一战斗母版锁定与主生产绘画管线升级（淘汰本地 SDXL，锁定云端官方 Gemini API 原生 4K/2K + 纯 Lanczos 超采样）
- **状态**：`CONFIRMED`（`2026-12-08` Gate #2A v10 Round 40 经独立 QA 复验与用户正式回复「确认」终签锁定）
- **锁定资产与校验指纹**：
  - **2304×2304 战斗母版**：`work/previews/gate2a_combat_master/hakimi_combat_3q_right_master.png`（SHA-256 `ba0e9d6582db8471574140795a84a2b5e901a2a192c52e52c110d683cedc8306`，由 `pose_A_draft2_v10_final.png` 逐字节晋升）
  - **4096×4096 原始母档**：`work/previews/gate2a_combat_master/hakimi_combat_3q_right_master_4k.png`（SHA-256 `13e70b327456f88a0424e141694f1cb2896a603df276ef3db43355dc0908fa92`，由 `pose_A_draft2_v10_raw4k.png` 逐字节晋升）
  - **Git 留存参考预览**：[docs/approved-previews/combat_master_3q_preview.jpg](docs/approved-previews/combat_master_3q_preview.jpg)（`1200×1200` JPG Q95，SHA-256 `4506877614899f54e9ec84b933815536e3b5098d77f2927c0bd07811f1a6c845`）
  - **关键指标存档**：黄金 `+13.83°` 微前倾 3/4 实战站姿、激光笔直双冰晶星刃、3D 双浮空星辰（`CC4=CC8=(3,3,3)`）、1:1 还原 `standing_preview.jpg` 服饰与冷丁香渐变发色（PIL `H_p50=279.53° / H_p90=295.06° / S_p50=41.18% / S_p90=45.10% / HOT=0.55% / OV=1.03%`，Float `H_p90=292.39° / OV=1.19%`）、清透无重腮红双颊（`R-G=26/28, S=13.4%`）、`2304px` 人工接缝 `= 0`、24/24 核心保护区 `0 px` 偏移、`Sobel/4=114.16 / Lap=105.59`、`tools/art_qc.py` 冠发 PASS。
- **管线架构正式更替**：
  - **正式淘汰本地 SDXL 核心制图管线**（`ComfyUI` + `WAI-Illustrious v14` 不再作为核心立绘/母版/旗舰卡/部件补全的主力生图管线）；
  - **正式锁定云端官方 Gemini API 原生 4K/2K + 纯 Lanczos 2× 光学超采样为主生产管线**：主力母版、旗舰卡面与高精度遮挡补全/表情差分统一使用 **`gemini-3-pro-image`**（原生 4K/2K），快速草稿与大批量辅助生成使用 **`gemini-nano-banana-2.1`**，**`0% RealESRGAN`**（全面禁用 AI 锐化放大伪影，保持赛璐璐线条原生锐度）。

### D-007：Gate #2B+ 75 件纯净原画双系统拆件、无损图集与 1:1 法线边缘光方案锁定
- **状态**：`CONFIRMED`（`2026-12-09` 独立 QA Round 50 `✅ APPROVE` + 用户正式回复「确认」终签锁定）
- **锁定资产与校验指纹（全部位于 `work/gate2b_parts/`，只读不可修改）**：
  - **总清单**：`work/gate2b_parts/parts_manifest.json`（SHA-256 `83b22dda1e8a6944`，`total_parts == part_count == packed_parts == 75`：43 枚基础解剖件 + 6 枚 Gemini 原生整脸表情 + 7 枚内置赛璐璐战斗 VFX + 6 枚动态替换手型 + 11 枚 Live2D 眼眉微拆件 + 2 枚原画直扣嘴型）；
  - **单张 `4096×2048` 真无损图集**：`atlas/hakimi_parts_atlas.png`（SHA-256 `2baf3200c3f6ce61`）、`atlas/hakimi_parts_atlas.webp`（SHA-256 `d8c5a55219b2e0af`，真无损 `VP8L` `max_diff=0`）、`atlas/hakimi_parts_atlas.atlas`（SHA-256 `918d9df964d46114`）；空间利用率 **`79.00%`**，最小精灵间距 **`min_gap = 12 px`**（`padding_per_side = 6 px`）；
  - **Godot `4.5.1` 原地拼装零误差验证**：RTX 4070 Ti GPU 实机拼装全图 `MAE = 0.0062` / 前景 `MAE = 0.0034` / **`PSNR = 62.35 dB`**；
  - **1:1 切线空间表面法线图与 360° 实时边缘光方案**：`atlas/hakimi_parts_atlas_normal.png`（`4096×2048` `RGB888`, `X_right_Y_down_Z_out`, SHA-256 `3176324e00a014f3`，全部 19 枚面部区域严守平坦中性法线 `(128,128,255)`，杜绝面部发光脏片），配合 Godot `4.5.1` 实时 360° 流派边缘光着色器实现冰青（小刀）、翠紫（剧毒）、紫金（防御/星轨）及受击瞬闪三系立体受光，透明背景零污染（`strict_bg_max == 0`）。
- **纯净原画双系统面部架构（用户最终裁决方案 A1）**：
  - **彻底清除代码手绘嘴型（`0` 枚 PIL 手绘假嘴）**：仅保留 100% 来自 Gemini 原画直扣的 `mouth_01_smirk_fang` 与 `mouth_02_grin_fierce`；
  - **System 1（Live2D 13 件原画微拆）**：`face_micro_base`（刘海下方零双眉残影纯净肤底）+ 独立双眉（`brow_r`/`brow_l`）+ 双眼白/独立粉金异瞳虹膜/开闭睫毛 + 原画微笑/双虎牙嘴型，专职负责待机/轻互动阶段的**实时眼球追踪、自然眨眼/Wink、微微挑眉与原画微笑切换**；
  - **System 2（6 套 Gemini 原生整脸表情 `expr_01..06`）**：100% 承接全部戏剧化战斗大情绪（攻击锐笑 `expr_03`、施法狡黠 `expr_04`、受击 `>_<` `expr_05`、低血倔强 `expr_06`、柔美闭眼 `expr_02`），切入大情绪时自动隐藏 System 1 并归零眼动，零重叠、零违和。
- **6 枚动态替换手型**：左右手各扩展 `open_palm`、`point`、`grasp_bottle`（共 4 种姿态：默认双匕握姿 + 3 替换手型），解锁掷飞刀、甩牌、施法举倾星云毒瓶与星盾施放演出。

### D-008：Gate #2C v3「灵动反差派 + 三层治理架构 + 裸动作剪影门 + 保体积球铰双膝 / 零切裂双耳 / 无翻转裸肩 & 7.7:1 极锋锐冰晶飞刀」定案
- **状态**：`CONFIRMED / SEALED`（`2026-12-10` 经终极审核层 Gate A 批准 + 裸动作剪影门 R63 经用户拍板 A1/A2 签字 + 阶段二全炫彩终版获终极审核层 **Gate B R65 `✅ APPROVE`** + 用户正式回复 **「确认封版」** 锁定）
- **创作定调与三层治理架构**：
  1. **创作定调「灵动反差派」**：攻击/能力牌保持极致华丽酷飒（武术弓步双刃外指 `+X`、真 `+360°` 抱膝后空翻、4 重持续护体幻彩分身），技能/过牌/弃牌/放松大方展现哈基米猫系灵动反差萌（`Survivor` 失衡慌抓唯一 1 张星尘弃牌、`relaxed_loop` 踮脚轻点 Wink、`cast`/`Deadly Poison` 念力悬倾发光星云毒瓶），且 100% 精准对齐 STS2 游戏机制张数（`Survivor`=弃 1、`Shiv`=单发 1 刃、`Blade Dance`=前景 4 刃环身悬停不发射、`Acrobatics`=抽 3 弃 1、`Backflip`=真 `+360°` 后空翻 + 盾 + 抽 2、`After Image`=能力牌 4 分身领域）；
  2. **三层独立治理与低成本裸动作速览门**：确立「导演层（`choreography_director`）→ 终极审核层（`ultimate_auditor`，Gate A 前置剧本审 + Gate B 6 区零盲区成品全栈终审，严禁降级模型）→ 制作层（`action_vfx_producer`）」三层制衡，并强制实行「先关重光效做 X 光裸动作与 4× 关节法证验收 → 用户签字确认动作与建模后再合成全炫彩特效与 60fps 长片」；全套治理与 14 大类防回归红线已固化至 [docs/teamwork2-optimization-and-governance-plan.md](docs/teamwork2-optimization-and-governance-plan.md) 与 [AGENTS.md](AGENTS.md) §4；
- **用户明确授权的定点建模根治与封版资产指纹**：
  1. **100% 保体积内切圆球铰双膝（消除 LBS `cos(Δθ/2)` 塌陷变薄 + 左腿饱满度 100% 追平右腿）**：取消宽带 50/50 膝部 LBS 混合，构建真实全宽球铰接（`leg_l`: `O_L=(1394.0,1602.0), R_L=50.0px`；`leg_r`: `O_R=(1056.5,1622.0), R_R=52.5px`），左髋窝 `wl_hip` 复位 `(1192,1245)`，仅对授权的 `leg_l_thigh.png`（`6398544b2f7eb1d5`）与 `leg_l_shin_sock.png`（`81fd69e92531ac06`）抹平后缘内凹、磨圆膝前尖角、暖化统一肤色并保留脚踝 2-Bone 柔顺网格；
  2. **深埋发冠零切裂双猫耳 + 头冠/鬓发锁头 + 0 翻转三角裸肩**：仅修洁授权 `ear_cat_r.png`（`9ca561dceccbbee5`）与 `ear_cat_l.png`（`f805d3359aa67bdf`）边缘碎发并改走深埋头骨无切折整体旋转；`hair_back_main` 顶冠锁头 + `hair_side_lock_near/far` 顶部锁 `head` 彻底消除 `hurt`/`die` 脸颊撕裂与颈侧黑竖条；取消 `include_shoulder` 扭曲混合并硬断言全动画 `arm_r_upper ∈ [-28°, +30°]` 与 **17/17 动画全时段 `0` 翻转网格三角形**；
  3. **用户拍板 A1 + A2 + `7.7:1` 极锋锐冰晶飞刀**：`#06 刀刃之舞` 采用纯锁定原生整脸 `expr_01_default_predator` + 优雅轻盈浮空垂臂意念召 4 刃盖尾（A1）；`cast` 右手保持与白蕾丝宽袖 100% 同轴的 `default` 握匕 + 远侧左手念力悬倾大幅前移药瓶（A2）；云端 `gemini-3-pro-image` 双参考重绘 `vfx2_crystal_shiv_hero`（`520×112`，`7.7:1` 针尖细剑，`strict_bg_max=0`）并打包全量 26/26 原生 Page-2 图集 `hakimi_vfx.png`（`e7fff513df67fd80`）；
  4. **封版校验 SHA-256（其余 71/75 原件 100% 逐字节未动，19/19 面部法线纯平 `(128,128,255)`，VP8L `max_diff=0`）**：
     - 骨架与图集：`hakimi.png` = `108444f05dca543e`、`hakimi_normal.png` = `cc6774d3bab8c1df`、`hakimi_parts_atlas.webp` = `5b54a73f5173f62a`、`hakimi_vfx.png` = `e7fff513df67fd80`（`110` 骨骼 / `96` 槽 / `16` 零翻转网格 / `26/26` 原生 Page-2 炫彩精灵 / `17` 动画）；
     - 实装包与演示成品：`GeminiSilent.pck` = `df7a9201d7486faa`（`11.93 MB`，`verify_pck.py` 4/4 PASS）、`GeminiSilent.dll` = `119a2243dcaae8cf`（`.NET 9 Release` 0 Error/0 Warning）、Steam `mods/` 9/9 文件 SHA-256 1:1 匹配、Godot `4.5.1` 无头全栈冒烟 `EXIT=0`、`hakimi_gate2c_60fps_showcase.mp4` = `e83977e316814ee5`（`1440×860 @ 60fps`, `37.033s`, CPU `0.16ms/f` / GPU `0.11ms/f`）。

### D-009：Teamwork 2 方案三确认、STS2 `v0.114.0` 真实 92 卡真值、内置云端生图回归（暂禁 API Token 消耗）与逐卡独立场景铁律
- **状态**：`CONFIRMED`（`2026-12-10` 用户在 Batch 01 Step 3 审阅后明确拍板）
- **核心决策**：
  1. **人设蓝本永久落盘**：完整《GeminiSilent Character Bible v1.0》固化于 [docs/character-bible.md](docs/character-bible.md)，作为全量卡面与文案的统一叙事与 OOC 防呆红线。
  2. **STS2 `v0.114.0` 真实活跃卡池校准**：实测 `sts2.dll`（`SilentCardPool` 91 张 + `SHIV` 衍生 1 张）与 `SlayTheSpire2.pck`，确认静默猎手真实活跃卡总量为 **92 张**（扣除 Phase 1 已封版 10 张，实际待绘 **82 张**，分 7 批；排除 24 张重复 `beta/` 变体、2 张已砍废案与 1 张已移入无色池的 `孤注一掷`）。
  3. **方案三（主 A + 轻量 B-1 协同）**：Module A（82 卡分批制图）为主线，同步完成 Module B-1（零改骨 92 卡数据驱动动作路由 + Active-Card Rim Override Latch，已通过 Gate B）。
  4. **暂时禁用消耗付费 API Token 的直连生图调用，恢复内置云端生图路径**：为避免 `GEMINI_API_KEY` 高额消耗，常规卡面生产与迭代统一改由 **Antigravity 内置云端生图子代理（`image-generator`）** 执行；仅在遇到极其特殊的精细化修补需求且获用户明确授权时才允许调用付费 API。**提示词要求、视觉锚点、纯 Lanczos 满血导出（`0%` RealESRGAN）与 Layer 3 `ultimate_auditor` 6 区 QA 标准 100% 不降级**（宁可多轮修改也不降低验收门槛）。
  5. **逐卡参考原卡意象定制独立场景与体态（严禁通用背景撞车）**：严禁大量卡牌复用雷同的“通用暗夜哥特教堂拱门背景”或近似构图体态（如 Batch 01 初稿中 `幽魂形态` 与 `刀刃之舞` 过分雷同）。导演层编排每张卡前必须先查阅本地 `.gitignore` 隔离的 `work/refs/sts2_vanilla_cards/` 原版卡面意象（严禁搬运/复制原画或提交进 Git），在保持整体暗星夜色调协调的同时，为每张卡单独设计独特背景环境、镜头角度与角色动态。
- **已封版实装指纹（`2026-12-10` Batch 01 v2.0 12 卡 + Module B-1 获 Layer 3 Gate B `✅ APPROVE` 与用户「确认」终签，4-Pack 1:1 部署至 Steam `mods/`）**：
  - **Module B-1（92 卡零改骨路由）**：`card_action_routes.json` = `89268a0a25f63bca`、`GeminiSilent.dll` = `6b6c59673e984703`（`.NET 9 Release` 0 Error/0 Warning）、`GeminiSilent.pck` = `859c46aa957ec4bb`（封版 Spine 5 件套 SHA-256 100% 未动）；
  - **Batch 01 v2.0 封版 12 卡（全部内置云端 `image-generator` 0 API 消耗 + 纯 Lanczos 无损 `compress/mode=0, mipmaps=false`）**：`GeminiSilentCards.pck` = `73556224c561a1b6`（累计 22/92 活跃卡 = 44 无损贴图，Godot `4.5.1` 无头 `smoke_cards_batch01_22cards.gd` + `smoke_module_b1_92cards.gd` + `smoke_gate2c_v2.gd` 3/3 `EXIT=0`）；12 张 HD (`1000×760`) SHA-256：`accuracy`=`db65a57b9f9d9671`、`adrenaline`=`2d001def700e3acd`、`bouncing_flask`=`f50e747fa600db02`、`calculated_gamble`=`9626c2eecc05f166`、`cloak_and_dagger`=`e9a7c3e957adac96`、`dagger_spray`=`6053073954ef3cd1`、`dagger_throw`=`4beddb9935802112`、`leg_sweep`=`dd34b615e3a7a5c8`、`noxious_fumes`=`3e456817dcd57d79`、`poisoned_stab`=`b1d1130b13a5b326`、`prepared`=`d532413ffc0977b8`、`wraith_form`=`b214f201126a508e`（Phase 1 封版 10 卡 20/20 PNG 逐字节零变化）。

### D-010：生图前方案确认制、Zone ② 1:1 华丽服饰铁律、统一日系敌方画风与 Batch 02 `v2.2` 封版（累计 34 / 92 活跃卡）
- **状态**：`CONFIRMED / SEALED`（`2026-12-10` 永久治理条款已固化于 `AGENTS.md` §4 及 `docs/teamwork2-optimization-and-governance-plan.md`；Batch 02 `v2.2` 经 Layer 3 Gate B `✅ APPROVE` 与用户正式回复「确认」终签封版）
- **新增永久治理铁律（适用于后续 Batch 03–07 及全部新美术资产）**：
  1. **批次生图前文字概念方案前置确认（Pre-Generation Concept Sign-Off）**：每批卡牌在 Gate A 审核后、启动任何 `image-generator` 生图前，必须先向用户呈交精炼的 12 卡文字概念/场景/体态/特效方案表并取得明确确认，彻底消除意图偏差返工；
  2. **Zone ② 1:1 华丽服饰与饰品完整度硬核校验（严禁简化）**：严禁将 `standing_preview.jpg` 简化为普通黑背心/无扣紫腰带/露肤胸口；所有出镜角色卡须按视角 1:1 锁定立领金边+领口星扣、**纯白菱形胸布+中央四角星（严禁裸肤乳沟）**、宽紫腰带+中央星扣、双层细金腰链、金边星空百褶裙+白色荷叶衬裙、上臂白蕾丝环、金边星扣蕾丝宽袖、燕尾星坠飘带、左腰星云毒瓶与右腿星环/不对称长袜；
  3. **统一日系动画赛璐璐敌方画风**：所有敌方/尖塔怪物均须采用与主角同系的锐利日系动画赛璐璐暗影/黑曜石/赤甲风格（严禁美式卡通滑稽虫怪混入）。
- **Batch 02 `v2.2` 封版实装指纹（12 卡全部内置云端 `image-generator` 0 API 消耗 + 纯 Lanczos 无损 `compress/mode=0, mipmaps=false`，Steam `mods/` 9/9 1:1 SHA-256 实装）**：
  - **运行期包体**：`GeminiSilentCards.pck` = `cfa222320e1bbd0e`（`38.4 MiB`，137 文件 = 累计 **34 / 92** 活跃卡 = 68 张无损贴图，`verify_pck.py staging` 4/4 PASS）、`GeminiSilent.pck` = `859c46aa957ec4bb`、`GeminiSilent.dll` = `53ed87aa36fc50fb`（`.NET 9 Release` 0 Warning / 0 Error）；
  - **三套 Godot `4.5.1` 无头冒烟与零漂移校验**：`smoke_gate2c_v2.gd` (`EXIT=0`)、`smoke_module_b1_92cards.gd` (`EXIT=0`)、`smoke_cards_batch02_34cards.gd` (`EXIT=0`, 34/34 卡 68 张纹理全量解码验签 PASS)；既有封版 22 卡（44/44 PNG）与 Gate #2C 骨架 5 件套 SHA-256 100% 字节零变化；
  - **12 张 HD (`1000×760`) SHA-256**：`slice`=`600258544e800ab7`、`deflect`=`ca0b4f2b24559b4a`、`backstab`=`6ee84cf00e947f73`、`infinite_blades`=`50aa8470c5dad086`、`dodge_and_roll`=`80f4ba2b9c79877d`、`dash`=`0e06063251c9fb2a`、`blur`=`ac413fa8707b5b4f`、`piercing_wail`=`d822ce70b736d449`、`sucker_punch`=`85a23b7fcd08e304`、`anticipate`=`123bbe575e533c3d`、`footwork`=`f0e20c6a18c99079`、`finisher`=`a2899068fb1349a1`。

### D-011：Module A Batch 03 `v1.2 R2` 封版（跨越全卡池 50% 里程碑：累计 46 / 92 活跃卡）与动态构图/背景/两件式服饰硬化规范
- **状态**：`CONFIRMED / SEALED`（`2026-12-10` 经生图前 12 卡文字方案确认、Gate A R02、Gate B R01→R02 全 12/12 `✅ APPROVE` 与用户正式回复「确认」终签封版）
- **创作与质检经验固化（自 Batch 04 起全面前置应用）**：
  1. **严禁僵硬正面站桩与平行并列构图**：所有飞刃/卡牌/道具群组均采用 3D 螺旋、S 形纵深或前扇散射错位构图（彻底消除平行叉状排布与背后对称翅膀剪影）；
  2. **杜绝纯色空白底**：每张卡无论极简或华丽风格，均须具备精致的尖塔建筑/剧场/自然光影纵深背景设计（零通用哥特拱门、零空白纯黑/平面放射底）；
  3. **两件式高定胸衣防白胸衣漂移硬锁**：所有角色卡显式锁死深星夜蓝贴身胸杯紧框小巧纯白菱形胸布（严禁白胸衣污染）、薰衣草紫腰封+星扣、**干净三角露脐**、分体 V 尖星空裙腰星扣+双金链，以及全身卡左腿深炭紫内袜口不对称长袜。
- **Batch 03 `v1.2 R2` 封版实装指纹（12 卡全部内置云端 `image-generator` 0 API 消耗 + 纯 Lanczos 无损 `compress/mode=0, mipmaps=false`，Steam `mods/` 9/9 1:1 SHA-256 实装）**：
  - **运行期包体**：`GeminiSilentCards.pck` = `21a37100d265f0e6`（`51.9 MiB`，185 文件 = 累计 **46 / 92** 活跃卡 = 92 张无损贴图，`verify_pck.py staging` 4/4 PASS）、`GeminiSilent.pck` = `859c46aa957ec4bb`、`GeminiSilent.dll` = `ae682c60addb31ef`（`.NET 9 Release` 0 Warning / 0 Error）；
  - **三套 Godot `4.5.1` 无头冒烟与零漂移校验**：`smoke_gate2c_v2.gd` (`EXIT=0`)、`smoke_module_b1_92cards.gd` (`EXIT=0`)、`smoke_cards_batch03_46cards.gd` (`EXIT=0`, PCK 独载与工程挂载双通过，46/46 卡 92 张纹理全量解码验签 PASS)；既有封版 34 卡（68/68 PNG）与 Gate #2C 骨架 6 件套 SHA-256 100% 字节零变化；
  - **12 张 HD (`1000×760`) SHA-256**：`blade_symphony`=`989cb19d8a3636ab`、`echoing_slash`=`ea4bc74213caf535`、`envenom`=`ccafaa580d15d9f4`、`fan_of_knives`=`c13bdecf1c4dc563`、`flechettes`=`653a6ae64ca40117`、`hidden_daggers`=`33d04745b2b2d1d7`、`leading_strike`=`e98807f811d08511`、`pinpoint`=`76c49e8ebc3c1594`、`precise_cut`=`7a919b7e7484fe4e`、`skewer`=`fe1cf7d1f56f8d80`、`storm_of_steel`=`aac42c2edcf2c395`、`up_my_sleeve`=`daeea66033ca31a4`。

### D-012：Module A Batch 04 `v1.2` 封版（剧毒炼金与减益专场 · 累计 58 / 92 = 63.0% 活跃卡实装）与机制纯度/虚幻特效规范
- **状态**：`CONFIRMED / SEALED`（`2026-12-10` 经生图前 12 卡文字方案确认、Gate A R01 → 首次 R2 12/12 PASS → 用户 7 卡深度艺术升级 `v1.1`（`#02`/`#04`/`#06`/`#07`/`#09`/`#10`/`#11`）→ 用户单卡精准纠偏 `#02 咕嘟冒泡 v1.2` 纯毒零武器重构 → Layer 3 Gate B `12/12` 首次全票 `✅ APPROVE` 与用户正式回复「确认通过」终签封版）
- **创作与质检经验固化（自 Batch 05 起全面前置应用）**：
  1. **机制即视觉第一法则（零错置武器与卡牌抢镜）**：纯剧毒/过牌/防御/能力技能卡严禁将无关大匕首放在画面中心喧宾夺主（如 `#02 咕嘟冒泡 v1.2` 彻底清零刀具、把沸腾翡翠毒釜+溢泡药水瓶+裸指戳爆大毒泡推成绝对 C 位）；纯元素特效卡绝不强插突兀卡牌（如 `#04 腐蚀波 v1.1` 清零浪尖竖插卡牌）；
  2. **大场面爆破、三层雾深与形态张力基准**：破防牌强化盾片/符文环炸裂与弱点核暴露（`#06 暴露`）；迷雾类构建三层景深厚雾与丁达尔雾柱（`#07 迷雾`）；爆破类优先采用 360° 球形/圆形同心冲击波（`#10 毒性爆发`）而非单调垂直光束；3 费形态大牌采用强斜角透视+极限前景纵深压迫（`#11 群蛇形态`）；
  3. **虚幻半透明幻影特效双体分离范式**：`#09 蜃景 v1.1` 成功验证「左中 65% 半透明极光棱镜虚幻星影哈基米攻防特效 + 右侧 35% 100% 实绘两件式高定真身哈基米」的空间与材质干净隔离方案（无双头/连体畸形、HSV 精准达标），可复用于 `爆发 (Burst)` 等双子分身卡。
- **Batch 04 `v1.2` 封版实装指纹（12 卡全部内置云端 `image-generator` 0 API 消耗 + 纯 Lanczos 无损 `compress/mode=0, mipmaps=false`，Steam `mods/` 9/9 1:1 SHA-256 实装）**：
  - **运行期包体**：`GeminiSilentCards.pck` = `54e5a598577fc107`（`64.39 MiB` / `67,513,632 B`，233 文件 = 累计 **58 / 92** 活跃卡 = 116 张无损贴图，`verify_pck.py staging` 4/4 PASS）、`GeminiSilent.pck` = `859c46aa957ec4bb`、`GeminiSilent.dll` = `5670ed1b434c61d0`（`.NET 9 Release` 0 Warning / 0 Error）；
  - **三套 Godot `4.5.1` 无头冒烟与零漂移校验**：`smoke_gate2c_v2.gd` (`EXIT=0`)、`smoke_module_b1_92cards.gd` (`EXIT=0`)、`smoke_cards_batch04_58cards.gd` (`EXIT=0`, PCK 独载与工程挂载双通过，58/58 卡 116 张纹理全量解码验签 PASS)；既有封版 46 卡（92/92 PNG）与 Gate #2C 骨架 6 件套 SHA-256 98/98 字节零变化；
  - **12 张 HD (`1000×760`) SHA-256**：`accelerant`=`9bacde46e4de8a51`、`bubble_bubble`=`c9f3b0bab349830d`、`concoct`=`f4773f6816c012a0`、`corrosive_wave`=`faefc366829b3f2b`、`escape_plan`=`3851a3c4db99e5a4`、`expose`=`0c8093cc2699bd01`、`haze`=`8b70d5b43c803d01`、`malaise`=`51f38da21c39e199`、`mirage`=`02f7b110ca009cef`、`outbreak`=`2e0344259fa28e03`、`serpent_form`=`81a24fbb26aab362`、`snakebite`=`42f7ec852269c132`。

### D-013：永久确立「表情 × 动作视线 × 大幅度动态姿态」红线与 Module A Batch 05 `v2.1 R2` 封版（累计 70 / 92 = 76.1% 活跃卡实装）
- **状态**：`CONFIRMED / SEALED`（`2026-12-11` 新永久制作红线已固化于 `AGENTS.md` §4 及 `docs/teamwork2-optimization-and-governance-plan.md`；Batch 05 `v2.1 R2` 经 10 卡深度重绘 + 2 卡 `KEEP_R02` 保留 + 2 处 0-API 局部精修、Layer 3 Gate B R02 `12/12 ✅ APPROVE` 与用户正式审批「通过」终签封版）
- **新增永久创作与质检红线（自 Batch 05 `v2.1` 及 Batch 06–07 起一票否决）**：
  1. **严禁千篇一律「看镜头礼貌微笑 + 正面站桩」模板**：所有角色出镜卡必须逐卡定制贴合牌面语义的独立微表情（同批次 0 重复表情），角色视线必须严格锁定在画面内动作对象上（盯沙盘、盯笔尖蓝图、盯擦颊金箭、盯偷袭闪电、偷瞄苦战队友、盯被踢敌群等，绝不直视镜头礼貌微笑）；
  2. **大幅度动态姿态与主角占比保障**：彻底释放跑酷撑跃、极限下腰闪避、猫贼矮身潜行、俯身推演、3/4 侧身执笔与狂热战吼裂牌等高幅度动态构图（行动主体卡确保主角占画面 55%–60% 明确 C 位），同时严守因果直觉（`磨蚀` 必须明确呈现敌方拳甲反震自碎，`爆发` 必须呈现 1→2 技能牌裂变且严禁混淆为残影分身）。
- **Batch 05 `v2.1 R2` 封版实装指纹（12 卡全部内置云端 `image-generator` 0 付费 API 消耗 + 纯 Lanczos 无损 `compress/mode=0, mipmaps=false`，Steam `mods/` 9/9 1:1 SHA-256 实装）**：
  - **运行期包体**：`GeminiSilentCards.pck` = `49e07bdc8b4dd12b`（`78.30 MiB` / `82,101,632 B`，281 文件 = 累计 **70 / 92 = 76.1%** 活跃卡 = 140 张无损贴图，`verify_pck.py staging` 4/4 PASS）、`GeminiSilent.pck` = `859c46aa957ec4bb`、`GeminiSilent.dll` = `0a45ddb4512eaaf9`（`.NET 9 Release` 0 Warning / 0 Error）；
  - **三套 Godot `4.5.1` 无头冒烟与零漂移校验**：`smoke_gate2c_v2.gd` (`EXIT=0`)、`smoke_module_b1_92cards.gd` (`EXIT=0`)、`smoke_cards_batch05_70cards.gd` (`EXIT=0`, PCK 独载与工程挂载双通过，70/70 卡 140 张纹理全量解码验签 PASS)；既有封版 58 卡（116/116 PNG）与 Gate #2C 骨架 6 件套 SHA-256 `122/122` 字节零变化；
  - **12 张 HD (`1000×760`) SHA-256**：`abrasive`=`1adb08bbfbcbeecf`、`burst`=`e95a9ccf0e24bc84`、`expertise`=`538d39c77b249a18`、`flick_flack`=`c4ddd571d9585d8c`、`hand_trick`=`f1eab16ce446d5ac`、`reflex`=`21c988cee641a805`、`ricochet`=`e4245fc329dfd1cf`、`sneaky`=`07f20da0556adcb6`、`tactician`=`1bb488803bb14955`、`tools_of_the_trade`=`a76627ac748da6c3`、`untouchable`=`faac5cb21e5f0597`、`well_laid_plans`=`305c24262a2c3437`。

### D-014：落地 `P-004` 宪法级头身视角×情绪重构与 Module A Batch 06 `v2.0 R2` 封版（累计 82 / 92 = 89.1% 活跃卡实装）
- **状态**：`CONFIRMED / SEALED`（`2026-12-13` 首轮落地用户新增永久宪法 **`P-004`**；Batch 06 历经 `v1.2 R2` 四卡特效重构【`#03/#04/#07/#12`】与 `v2.0 R2` 七卡 `P-004` 立体头身机位×全情绪谱系重构【`#02/#06/#07/#08/#09/#10/#11`】+ 四处 0-API 像素锁死精修，通过 Layer 3 Gate B R02 `12/12 ✅ APPROVE` 与用户正式审批封版）
- **`P-004` 宪法级首战验收实绩**：
  1. **正面朝屏严格达标**：全批 9 张人物卡中传统正面/微侧 `0°–35°` 姿态仅占 **`2 / 9 = 22.2%`（≤ 25% PASS**，仅保留 `#03 华丽收场` 与 `#12 紧勒`），彻底打破立绘正面统一化；
  2. **8 种立体机位 × 3D 真单侧手性零失真**：覆盖 `+75°` 纯右侧颜蹲伏吹雾（`#02`）、`+28°` 斜倾高视角卧月（`#06`）、72% 巨刃+`~68°` 冷酷左侧颜指挥（`#07`）、`45°` 陡峭高机位俯冲扑杀（`#08`）、`135°` 低蹲侧背越右肩雪豹斩（`#09`，1:1 对齐 `03_back_view.png`）、`~78°` 极深左侧颜步入双盾（`#10`）、`125°` 侧背滑步越左肩吐舌挑衅 `:P`（`#11`，1:1 对齐 `03_back_view.png`），双档 `tools/art_qc.py` 冠发 HSV `9/9 PASS`（HD `H_std=3.27°`, `V_std=1.36%`）。
- **Batch 06 `v2.0 R2` 封版实装指纹（12 卡全部内置云端 `image-generator` 0 付费 API 消耗 + 纯 Lanczos 无损 `compress/mode=0, mipmaps=false`，Steam `mods/` 9/9 1:1 SHA-256 实装）**：
  - **运行期包体**：`GeminiSilentCards.pck` = `51462445df3ae2d8`（`92.09 MiB` / `96,561,108 B`，329 文件 = 累计 **82 / 92 = 89.1%** 活跃卡 = 164 张无损贴图，`verify_pck.py staging` 4/4 PASS）、`GeminiSilent.pck` = `859c46aa957ec4bb`（100% 逐字节不变）、`GeminiSilent.dll` = `3528f34ce99aa888`（`.NET 9 Release` 0 Warning / 0 Error）；
  - **三套 Godot `4.5.1` 无头冒烟（4 次运行）与零漂移校验**：`smoke_gate2c_v2.gd` (`EXIT=0`)、`smoke_module_b1_92cards.gd` (`EXIT=0`)、`smoke_cards_batch06_82cards.gd` (`EXIT=0`, PCK 独载与工程挂载双通过，82/82 卡 164 张无损纹理全量解码验签 PASS)；既有封版 70 卡（140/140 PNG）与 Gate #2C 骨架 6 件套 SHA-256 `146/146` 字节零变化；
  - **12 张 HD (`1000×760`) SHA-256**：`blade_of_ink`=`edee8f27f81673b2`、`fade`=`a1e5f5d1b3542b41`、`grand_finale`=`bfd6e153f37d6005`、`knife_trap`=`a9c8a61a03b7af16`、`memento_mori`=`ed4b173a74a797d4`、`nightmare`=`8ed816238421acd2`、`phantom_blades`=`bb0daf61dd6458e8`、`pounce`=`f2d0996f25b6b39c`、`predator`=`327c6d043e367835`、`shadowmeld`=`4dd26fc7ebc2fea0`、`sidestep`=`3d4b0e9bfa4ac646`、`strangle`=`a2e0838a3011eeea`。

### D-015：Module A 终局 Batch 07 `v2.0 R2` AAA 广角爆裂标杆封版（**全池 `92 / 92 = 100.0%` 活跃静默卡满编实装！**）及用户拍板的 `STS2-AI-Advisor` 数据驱动 Module A-EX 44 卡重绘 & Module B-2 精简专属动作范围
- **状态**：`CONFIRMED / SEALED`（`2026-12-13` 在用户否决 `v1.1` 站桩/张力不足后，成功以 3 卡旗舰打样确立 **AAA *Shadowverse / Arknights E2* 18–20mm 极限广角 + 4 层爆裂复合特效 + 鲜活动漫演技** 新标杆；Batch 07 `v2.0 R2` 经 5 卡首抽锁定 + 5 处 0-API 像素锁死光学精修【`dx=0.0, dy=0.0`、非补丁区 `MAE=0.000000/255`】、Layer 3 `ultimate_auditor` Gate B R02 `10/10 ✅ APPROVE` 与用户正式审批封版，实现 `v0.114.0` 静默猎手 92 张活跃卡 **100.0% 满编实装**！）
- **AAA 广角爆裂提示词与质检突破（永久写入后续全波次基线）**：
  1. **告别衣架子清单僵化**：精简 Reference 1 锚点为 ~50 词，将 **~80% 提示词权重释放给 18–20mm 极限鱼眼透视破框、S 曲线脊柱扭转、4 层复合光影特效与鲜活情绪演技**；
  2. **零伪符文纯几何锁死**：一切魔法阵、星环、盾面与漩涡刻度强制为纯几何同心双环、径向刻度与四角星点（`0` 弯曲书法伪符文）；
  3. **创历史最高发色一致性与 `P-004` 满分实绩**：未修改 `tools/art_qc.py` 双档 `7/7 PASS`（HD **`H_std = 1.99°`**、**`V_std = 1.33%`**，历史首次跌破 `2.0°`；Atlas `H_std = 2.35° / V_std = 1.33%`），正面朝屏比例 **`≤ 1 / 7 = 14.3%`（≤ 25% PASS）**。
- **用户拍板的下一阶段数据驱动战略（基于 `E:\WorkSpace\STS2-AI-Advisor` 中 `silent_v0114.e2ew` 200 局 / 112,431 次实测出牌）**：
  1. **Module A-EX 44 卡 AAA `v2.0` 升级重绘（已获用户显式授权定向替换以下 44 张既有封版卡）**：
     - **Wave EX-1（10 张）**：Phase 1 经典 10 卡全量升级（占全职业出牌 `63.76%`，含金卡 `AFTERIMAGE` + 9 张核心基础/招牌卡；已获 Layer 3 Gate A `✅ APPROVE`）；
     - **Wave EX-2（10 张）+ EX-3（9 张）**：除 Batch 07 之外的全部 19 张剩余金卡（含 Batch 06 的 5 张与 Batch 01–05 的 14 张，使全池 **29 / 29 金卡 100% 统一至 AAA `v2.0` 顶格张力**）；
     - **Wave EX-4A（8 张）+ EX-4B（7 张）**：实测 Tier-S 极高频 10 张 + Tier-A 精选 5 张（`EXPOSE / ACCURACY / DASH / BLUR / CALCULATED_GAMBLE`，保留已达标/专修的 `PHANTOM_BLADES / BACKSTAB / PIERCING_WAIL`）。
  2. **Module B-2 专属 Spine 动作精简方案（方案 2）**：不追求 92 张全卡独立动作，仅针对 **全部 29 张金卡 + 10 张 Tier-S 极高频卡** 新增 **`+38` 个专属骨骼动作**（连同 Phase 1 既有 10 张共 `48` 张专属，覆盖 **`100%` 金卡 + `84.51%` 全职业出牌**）；其余 44 张卡全部干净沿用 Module B-1 六大通用动作原型！
- **Batch 07 `v2.0 R2` 满编 `92 / 92` 封版实装指纹（10 卡全部内置云端 `image-generator` 0 付费 API 消耗 + 纯 Lanczos 无损 `compress/mode=0, mipmaps=false`，Steam `mods/` 9/9 1:1 SHA-256 实装）**：
  - **运行期包体**：`GeminiSilentCards.pck` = `4376b9d19a383b77`（`104.53 MiB` / `109,605,188 B`，369 文件 = **92 / 92 = 100.0% 满编活跃卡 = 184 张无损贴图**，`verify_pck.py staging` 4/4 PASS）、`GeminiSilent.pck` = `859c46aa957ec4bb`（100% 逐字节不变）、`GeminiSilent.dll` = `ecbb97008525d1dd`（`.NET 9 Release` 0 Warning / 0 Error）；
  - **三套 Godot `4.5.1` 无头冒烟（4 次运行）与零漂移校验**：`smoke_gate2c_v2.gd` (`EXIT=0`)、`smoke_module_b1_92cards.gd` (`EXIT=0`)、`smoke_cards_batch07_92cards.gd` (`EXIT=0`, PCK 独载与工程挂载双通过，92/92 卡 184 张无损纹理全量解码验签 PASS)；既有封版 82 卡（164/164 PNG）与 Gate #2C 骨架 6 件套 SHA-256 `170/170` 字节零变化；
  - **10 张 HD (`1000×760`) SHA-256**：`assassinate`=`d61ea3e9fd6be230`、`bullet_time`=`33d5b020f5fac74d`、`flanking`=`aa7c87f9f83ed96c`、`master_planner`=`30ed670fb70b7cf6`、`murder`=`0da58a569510be37`、`shadow_step`=`dc5d9ec0e04e797f`、`speedster`=`ed39e8059d4a900b`、`suppress`=`3c42f851a91ee9a9`、`the_hunt`=`14a82af1ee102c7f`、`tracking`=`da2930d762cc2f3c`。

### D-016：里程碑 #8 生产晋升 — Wave EX-1（10 张）+ Wave EX-2（10 张）AAA `v2.0` 卡面重绘（`20 / 44` Module A-EX 实装）与 Module B-2 全量 `38` 个专属 Spine 动作统一晋升（`55` 总动画 / `48` 张专属卡 / `0` 图集重排）
- **状态**：`CONFIRMED / SEALED`（`2026-12-13` 经 Layer 3 `ultimate_auditor` Gate B R02 `EX-1 10/10 ✅ APPROVE`、`EX-2 10/10 ✅ APPROVE`、`Module B-2 Stage 2 38/38 ✅ APPROVE`【`6,097,456` 蒙皮三角 `0` 翻转、`171/171` Page-2 VFX 槽零泄漏、`17/17` 封版动画逐字节不变】与用户正式审批 `module_a_ex1_ex2_and_b2_review.md` 终签晋升并 1:1 实装至 Steam `mods/`）
- **核心交付与架构零退化验证**：
  1. **Wave EX-1（Phase 1 经典 10 卡，占全职业出牌 `63.76%`）+ Wave EX-2（首批 10 张旗舰金卡）AAA `v2.0` 升级上线**：全部 40 张纯 Lanczos 无损 RGB PNG（20 张 `1000×760` HD + 20 张 `500×380` Atlas，`0` Alpha，`shiv.png` 精准入位 `token/`）已无损安装至 `godot/GeminiSilentCards/`；其余 **72 张未变动卡（`144/144` PNG）与全部 `184/184` `.png.import`（`compress/mode=0`、`mipmaps/generate=false`、`184` 唯一 UID）`0` 字节漂移**；
  2. **Module B-2 方案 2 统一 `55` 动画 Spine 4.2.43 骨架晋升（`0` 图集重排、`0` 额外显存、`0` C#/GDScript 侵入）**：将沙盒过审的 `hakimi_b2_55anims_stage2.spine-json` 逐字节晋升为生产 `hakimi.spine-json`（`110` 骨骼 / `96` 槽 / `7/7` 静态区块逐字节不变 / `17/17` 封版动画逐字节不变 + `38` 个净增专属动作 = **`55` 总动画**）；同步将 `card_action_routes.json` 升级至 `spec_version: "2.0 (Module B-2: 55 Anims / 48 Bespoke Cards)"`（`38` 张 B-2 专属路由更新 + `10` 张 Phase 1 封版 + `44` 张 B-1 通用原型 = **`92/92`** 全覆盖、`48` 张专属卡 = **`100%` 全 29 张金卡 + `100%` Tier-S 高频卡 = `84.51%` 出牌覆盖**）；`hakimi_director.gd` 与 `src/GeminiSilent.Mod/` 零改动直通兼容；
  3. **构建管线防误覆盖加固**：为 `tools/build_and_deploy.ps1` 增加默认保护逻辑（保留已晋升的 55 动画 `hakimi.spine-json` 与 4 枚封版图集文件，仅在显式传入 `-RebuildBaseSpine` 时才重跑 17 动画 `build_hakimi_spine.py`），杜绝后续波次打包误覆盖；
  4. **4 枚封版 Spine 图集与受保护文件 `0` 字节漂移**：`hakimi.png` = `108444f05dca543e`、`hakimi_normal.png` = `cc6774d3bab8c1df`、`hakimi_vfx.png` = `e7fff513df67fd80`、`hakimi.atlas` = `ad1ad4661bce5798`、`hakimi_skel_data.tres` = `db3ab1d4743b9f7f`、`tools/art_qc.py` = `161becc9943480cb`、`tools/verify_pck.py` = `1f6d1b4576337b73`、`docs/color-and-style-spec.md` = `4ea4102c52a79c15`。
- **里程碑 #8 生产实装指纹（`.NET 9 Release` `0` Warning / `0` Error，`verify_pck.py staging` `4/4 OK`，Steam `mods/` `9/9` 文件 SHA-256 1:1 匹配）**：
  - **核心骨架与路由**：`hakimi.spine-json` = `130d86b6df972ae6`（`1,676,912 B`，55 动画）、`card_action_routes.json` = `092c67002bf55f5d`（92 路由 + 3 别名）；
  - **运行期四包与 DLL**：`GeminiSilent.pck` = `e662cbb4cdee40fb`（`13.66 MiB` / `14,325,776 B`，26 文件）、`GeminiSilent.dll` = `ea23b0d042e2e9e8`（`24,064 B`）、`GeminiSilentCards.pck` = `b5e61e01fae6db99`（`105.14 MiB` / `110,248,516 B`，369 文件 = 92 卡 184 张无损贴图）、`GeminiSilentIcons.pck` = `961bc600219d7b9c`（`336 B`）、`GeminiSilentText.pck` = `f1ff074894c8e4a6`（`1,440 B`）；
  - **四次 Godot `4.5.1` 无头冒烟全绿（`4/4 EXIT=0`）**：新建 `work/qa/smoke_b2_55anims_pck.gd` 在**真 PCK 独载（隔离无资产宿主先验不存在再挂载 4 PCK）**与**工程直挂**双模式下全部 `EXIT=0`（验证 `55/55` 动画、`38/38` B-2 专属卡完整播完回 `idle_loop` 且 `0` VFX 槽泄漏【实测触发 `157` 次 Spine 事件】、`15/15` Phase 1 封版+别名、`44/44` B-1 通用路由、共享卡 `ACCURACY` Rim Latch 与 `hurt` 打断清锁、Tier 0/1/2 与眼动钳位）；`smoke_cards_batch07_92cards.gd` 在 PCK 独载与工程直挂双模式下均 `EXIT=0`（`92/92` 卡 `184/184` 纹理全量解码验签 PASS）；
  - **Wave EX-1 10 张 HD (`1000×760`) SHA-256**：`shiv`=`54088e867ce9d8a1`、`strike_silent`=`30640028c00b5924`、`defend_silent`=`c2628a7077afd2c8`、`neutralize`=`eb1495160a01889d`、`survivor`=`e1271c0539cbca96`、`backflip`=`c4b679507120909b`、`blade_dance`=`f546bb396f755ea9`、`deadly_poison`=`b14460ffbc2b72c0`、`acrobatics`=`a7ba5f94e994c2fa`、`afterimage`=`f52e22f9e0fd146b`；
  - **Wave EX-2 10 张 HD (`1000×760`) SHA-256**：`adrenaline`=`5d666a3bbf947789`、`wraith_form`=`76152039713cb616`、`serpent_form`=`cddea9b1f3d41cfb`、`malaise`=`c9e83cb4287ebe3f`、`tools_of_the_trade`=`3be8184648d90c29`、`well_laid_plans`=`18678809a884b2f8`、`envenom`=`afbda8ba50bc58f3`、`abrasive`=`30f85eaaa2a7a2da`、`outbreak`=`13c820219cae9721`、`blade_of_ink`=`17a65e19b9a05cfd`。

### D-017：里程碑 #9 热更部署 — Wave EX-3 压轴 9 张稀有金卡 AAA `v2.0 R2` 上线（**静默全池 `29 / 29 = 100.0%` 金卡/古遗物全部 AAA `v2.0` 满血上线！** Module A-EX `29 / 44` 实装）
- **状态**：`CONFIRMED / SEALED`（`2026-12-13` 经 Layer 3 `ultimate_auditor` Gate B R02 `9/9 ✅ APPROVE` 与用户正式签收「终审签收包 #2A」后完成热更打包与 Steam `mods/` 1:1 实装）
- **核心成果与零漂移校验**：
  1. **全池 `29 / 29`（`27` 稀有金卡 + `2` 古遗物金卡）`100%` 统一至 AAA `v2.0` 顶格张力**：本次替换压轴 9 张稀有金卡（18 枚纯 Lanczos 无损 RGB PNG：`1000×760` HD + `500×380` Atlas，`0` Alpha，全部落位 `silent/`，零触碰 `token/`），至此静默猎手全部 29 张金卡/古遗物卡与全部 10 张 Phase 1 经典卡（累计 **`29 / 44` Module A-EX**）均已完成 AAA `v2.0` 实装上线；
  2. **100% 零漂移校验**：其余 **83 张未动卡（`166 / 166` PNG）**、全部 **`184 / 184` `.png.import`**（`compress/mode=0`、`mipmaps/generate=false`、`184` 唯一 UID）、`hakimi.spine-json`（`130d86b6df972ae6`，55 动画）、`card_action_routes.json`（`092c67002bf55f5d`）、4 枚封版图集（`hakimi.png` / `hakimi_normal.png` / `hakimi_vfx.png` / `hakimi.atlas`）、`hakimi_skel_data.tres`、`tools/art_qc.py`、`tools/verify_pck.py` 与 `docs/color-and-style-spec.md` 均 **`0` 字节漂移**，且重打包后的 **`GeminiSilent.pck`（`e662cbb4cdee40fb`）与里程碑 #8 保持逐字节完全一致**！
- **里程碑 #9 生产实装指纹（`.NET 9 Release` `0` Warning / `0` Error，`verify_pck.py staging` `4/4 OK`，Steam `mods/` `9/9` 文件 SHA-256 1:1 匹配）**：
  - **运行期四包与 DLL**：`GeminiSilentCards.pck` = `d12f0d764748c3ec`（`105.48 MiB` / `110,606,692 B`，369 文件 = 92 卡 184 张无损贴图）、`GeminiSilent.pck` = `e662cbb4cdee40fb`（`13.66 MiB` / `14,325,776 B`，逐字节不变）、`GeminiSilent.dll` = `929ac137ad8b9e27`（`24,064 B`）、`GeminiSilentIcons.pck` = `961bc600219d7b9c`（`336 B`）、`GeminiSilentText.pck` = `f1ff074894c8e4a6`（`1,440 B`）；
  - **三套 Godot `4.5.1` 无头冒烟全绿（`3/3 EXIT=0`）**：`smoke_cards_batch07_92cards.gd`（PCK-only + 工程挂载双重验证 `92/92` 卡 = `184/184` 纹理均 `EXIT=0`）与 `smoke_b2_55anims_pck.gd`（真 PCK-only 验证 `55/55` 动画 + `92/92` 路由 + `0` VFX 槽泄漏 `EXIT=0`）；
  - **Wave EX-3 9 张 HD (`1000×760`) SHA-256**：`fan_of_knives`=`ee31fde03efbe762`、`storm_of_steel`=`99fdefbd33fbdb6c`、`corrosive_wave`=`c10707d6ef77f81c`、`burst`=`4627f064060f7dd2`、`sneaky`=`faf599eccb6fec5d`、`grand_finale`=`10dc612ad68c69a5`、`knife_trap`=`dafee8ee8639c90d`、`nightmare`=`8c31f6ea7d31a5b0`、`shadowmeld`=`ca555fd7c721ee35`。

### D-018：里程碑 #10 大收官部署 — Wave EX-4A（8 卡）+ Wave EX-4B（7 卡）压轴 15 卡上线（**Module A-EX 全 `44 / 44 = 100%` 封版 + 全池 `92 / 92 = 100%` 卡面 + Module B-2 全 `38 / 38` 专属 / `55` Spine 动画全栈实装收官！**）
- **状态**：`CONFIRMED / SEALED`（`2026-12-13` 经 Layer 3 `ultimate_auditor` Gate B `EX-4A r3 8/8 ✅ APPROVE`、`EX-4B r2 7/7 ✅ APPROVE` 与用户正式签收「终审签收包 #2B」后完成终极打包、1:1 Steam `mods/` 实装与 GitHub 同步）
- **大收官里程碑总览**：
  1. **Module A & Module A-EX 100% 封版收官**：压轴替换最后 15 张 Tier-S/A 极高频卡（Wave EX-4A `ex4a_v2_r3` 8 卡 + Wave EX-4B `ex4b_v2_r2` 7 卡，共 30 枚纯 Lanczos 无损 RGB PNG：`1000×760` HD + `500×380` Atlas，`0` Alpha，全部落位 `silent/`，零触碰 `token/`），正式达成 **Module A-EX `44 / 44（100.0%）` AAA `v2.0` 顶格张力全量上线**（覆盖全池 `29 / 29` 金卡/古遗物 + `10 / 10` Phase 1 经典卡 + `15 / 15` 极高频核心卡）与 **STS2 `v0.114.0` 静默全活跃池 `92 / 92（100.0%）` = `184 / 184` 无损贴图满编上线**；
  2. **Module B-1 & Module B-2 100% 封版收官**：统一 `55` 动画 Spine 4.2.43 骨骼（`17` 封版 + `38` 专属 B-2 = `48` 张专属卡覆盖 `100%` 金卡与 `84.51%` 出牌、`44` 张通用原型、`92 / 92` 全路由、`0` 图集重排、`0` 翻转三角、`0` VFX 槽泄漏）稳定运行；
  3. **100% 零漂移校验**：其余 **77 张未动卡（`154 / 154` PNG）**、全部 **`184 / 184` `.png.import`**（`compress/mode=0`、`mipmaps/generate=false`、`184` 唯一 UID）与全部 **`12 / 12` 受保护文件**（`hakimi.spine-json`=`130d86b6df972ae6`、`card_action_routes.json`=`092c67002bf55f5d`、4 枚封版图集、`hakimi_skel_data.tres`、`tools/art_qc.py`、`tools/verify_pck.py`、`docs/color-and-style-spec.md`、`build_hakimi_spine.py`、`hakimi_animations.py`）均 **`0` 字节漂移**，且重打包后的 **`GeminiSilent.pck`（`e662cbb4cdee40fb`）与 M8/M9 保持比特级完全一致**！
- **里程碑 #10 大收官生产实装指纹（`.NET 9 Release` `0` Warning / `0` Error，`verify_pck.py staging` `4/4 OK`，Steam `mods/` `9/9` 文件 SHA-256 1:1 匹配）**：
  - **运行期四包与 DLL**：`GeminiSilentCards.pck` = `b2ef31064394d590`（`105.95 MiB` / `111,098,852 B`，369 文件 = 92 卡 184 张无损贴图）、`GeminiSilent.pck` = `e662cbb4cdee40fb`（`13.66 MiB` / `14,325,776 B`，比特级不变）、`GeminiSilent.dll` = `6fb1aa45e8b5da23`（`24,064 B`）、`GeminiSilentIcons.pck` = `961bc600219d7b9c`（`336 B`）、`GeminiSilentText.pck` = `f1ff074894c8e4a6`（`1,440 B`）；
  - **三套 Godot `4.5.1` 无头冒烟全绿（`3/3 EXIT=0`）**：`smoke_cards_batch07_92cards.gd`（PCK-only + 工程挂载双重验证 `92/92` 卡 = `184/184` 纹理均 `EXIT=0`）与 `smoke_b2_55anims_pck.gd`（真 PCK-only 验证 `55/55` 动画 + `92/92` 路由 + `0` VFX 槽泄漏 `EXIT=0`）；
  - **Wave EX-4A (`ex4a_v2_r3`, 8 张) HD (`1000×760`) SHA-256**：`cloak_and_dagger`=`2db5de6e3fdce6bf`、`leading_strike`=`9fe4b4b94ec1f491`、`deflect`=`e71f7abfd6c10900`、`hidden_daggers`=`0ede1430c816a7be`、`infinite_blades`=`82bde67fadea51bd`、`footwork`=`53b9a8d6e4305e4d`、`dodge_and_roll`=`82cfee62ecc27dcd`、`prepared`=`57450f945b12884b`；
  - **Wave EX-4B (`ex4b_v2_r2`, 7 张) HD (`1000×760`) SHA-256**：`noxious_fumes`=`6e691dfd87ef239f`、`leg_sweep`=`748b8df0e40638af`、`expose`=`9a87463d941852f0`、`accuracy`=`753b036e6e9732d4`、`dash`=`9b31749f3d3c4b59`、`blur`=`0194546447a9b278`、`calculated_gamble`=`54645060eb5dc722`。

### D-019：Module B-3 架构升级立项 — 大范围动作台 × 远距巨型跨屏华丽特效 × 全帧率无关适配 × 23 卡三层常驻状态特效（5 卡样片先行）
- **状态**：`CONFIRMED`（`2026-12-13` 用户审阅 Module B-2 60fps 动态内录视频后明确拍板 A1+A2+A3，并固化为永久宪法 `P-005`）
- **决策依据**：60fps 动态内录暴露出 B-2 原动作存在四大体验短板：① 动作幅度偏小、耗时偏快导致观感接近“原地抽动”；② 毒瓶、起盾与各类特效位置偏低、尺寸偏小且离角色过近；③ `hakimi_director.gd` 中存在线性 `minf(1.0, delta * k)` 插值，需升级为 30/60/120/144/240fps 严格帧率无关驱动；④ 缺少对永久能力牌与回合持续技能牌的「角色常驻状态特效」（对标原版 `群蛇形态` 身后常驻蛇影）。
- **用户拍板范围（A1 / A2 / A3）**：
  1. **A1（多 Buff 三层防遮脸分区）**：严格划分 **Zone A 脚底地阵** / **Zone B 身周侧翼（避开面部中心）** / **Zone C 身后高空远景** 三层空间，同时叠加 `≥ 4` 个持续状态时自动柔化次要层亮度，华丽且绝不挡脸；
  2. **A2（5 卡样片先行验证）**：先用 **`群蛇形态`、`幽魂形态`、`毒雾`、`斗篷与匕首`、`华丽收场`** 5 张代表卡完成 B-3 新规范改造与 3 卡常驻光环（含三状态同时叠加实测 + 30/60/144fps 帧率一致性实测），呈上 **60fps Before vs After 对比内录 MP4** 经用户拍板手感与华丽度后，再批量铺开全部 38 套专属动作 + 23 套常驻特效；
  3. **A3（23 卡持续状态全覆盖）**：覆盖重点卡池内全部 **15 张永久能力牌**（`群蛇形态`、`幽魂形态`、`余像`、`磨蚀`、`涂毒`、`刀扇`、`计划妥当`、`必备工具`、`谋划专家`、`跟踪`、`鬼祟`、`无尽刀刃`、`灵动步法`、`毒雾`、`精准`）+ **8 张本回合/下回合持续技能牌**（`子弹时间`、`爆发`、`腐蚀波`、`夜魇`、`融入暗影`、`暗影步`、`残影/Blur`、`闪躲翻滚`），通过只读同步 `Creature.Powers` 保持 100% `"affects_gameplay": false`。
- **零图集重排与画质保障**：继续严格保持 `hakimi.png` / `hakimi_normal.png` / `hakimi_vfx.png` / `hakimi.atlas` 与 `17/17` 封版基础动画 0 改动；超远距离、巨型尺寸与常驻华丽特效由 Godot 侧 `HakimiDirector` 程序化/Shader 跨屏层（`HakimiStageVfxLayer` + `HakimiPersistentAuraLayer`）与 Spine 大幅度骨架位移动画协同呈现，确保放大 2×–4× 依然矢量级锐利不发糊、Steam Deck 三档画质兼容。

### D-020：Module B-3 底层华丽度架构重构（Architecture v2 — 独立精绘透明 `vfx_hd/` + GLSL 流动 Shader + 身前 2–3 身位与敌我实时互动 + `华丽收场` 全屏大招 + 二级惯性流畅连招）
- **状态**：`CONFIRMED`（`2026-12-13` 用户检阅首版 5 卡样片后指出纯代码几何绘图仍显简单、范围与流畅度不足，经架构探讨后正式拍板 A1+A2+A3 升级底层架构并同步写入 `AGENTS.md` §4 `P-005` 第 6 款）
- **核心架构升级**：
  1. **独立高精手绘透明 VFX 零部件库（`res://gemini_silent/vfx_hd/`，0 付费 API，不破坏已封版 Spine 图集）**：统一锁定**日系星夜华丽赛璐璐风（A2）**，为星云灵蛇（蛇首+流动蛇身带）、星晶棱镜巨盾、星云毒浪、星夜歌剧天幕、纯几何星象召唤阵、星晶大剑与星爆玫瑰花瓣制作高精透明部件，并配以自定义 Godot GLSL 顶点波动、UV 星海流动与极光色散 Shader；
  2. **三空间战斗剧场（身前 2–3 身位常驻舞台 × `CombatTargetVfxLayer` 敌我实时坐标互动 × `FullScreenUltimateLayer` 全屏大招）**：常驻特效开放至身前 `2–3` 身位大空间游弋（保持面部清晰区）；`CardActionPatch.cs` 只读传入目标/全体敌人实时世界坐标实现跨战场真实命中交互（`"affects_gameplay": false`）；**`华丽收场`（A1）** 独享 100% 视口全屏暗场聚光、红金歌剧天幕、全屏星晶剑雨轰炸敌阵与轻微镜头震动/微闪（并在 `GeminiSilentConfig` 提供独立开关，默认开）；
  3. **Spine 敏捷多段连招与二级物理惯性链求解器（Secondary Overlap Physics）**：为 8 根长发骨、3 段猫尾骨、4 段燕尾飘带骨与裙摆自动求解 35–115ms 物理滞后与弹性回弹，废除僵硬死停改用动态巅峰定格（Moving Hold），全面升级猫科刺客多段复合招式并平滑衔接 `idle_loop`；
  4. **豪华样片先行验证（A3）**：先按此全新底层架构完成 5 卡豪华样片（录制舞台带真实站位比例敌方靶子验证真实命中与全屏大招），经 Layer 3 Gate A / Gate B 审核与用户观看 60fps 内录拍板后，再全面铺开全部 38 套专属动作 + 23 套常驻状态特效。

### D-021：Module B-3 哈基米剧场版 v2 审美定调（机制即演出边界 × 纯 2D 炫彩玻璃片三灵龙 × 折光星夜棱镜斗篷 × 「月下星幕·极光谢幕终章」）
- **状态**：`CONFIRMED`（`2026-12-14` 用户检阅 D-020 豪华样片后逐卡共创拍板，正式取代旧版鲤鱼旗龙头、单线条倒毒水柱、技能牌误射攻击与廉价歌剧红帘方案）
- **核心底层审美新铁律**：
  1. **机制意图决定动作边界**：攻击牌向敌方打出斩击/投刃/全屏终结互动；**纯防御 / 产牌 / 过牌技能牌**（如 `斗篷与匕首`）专注护体、隐蔽、唤刃入怀与流光余韵，**严禁对零伤害技能牌强行塞入飞向敌人的假攻击**；毒/压制与常驻能力牌可向前大范围席卷敌方半场并沉淀为己方常驻光环。
  2. **`群蛇形态`（`SERPENT_FORM`）**：对齐 STS2 原版 `vfx_serpent_form_idle_vfx` 的单张 2D 扁平剪影思路，彻底废除 3D 龙头与横向鲤鱼旗，采用经用户定稿的 **纯 2D 扁平无五官炫彩玻璃片拼贴三灵龙剪影**（`vfx_hd_09_serpent_2d_glass_trio.png`，零 3D 螺旋翻折、零写实五官），叠加柔和 2D UV 流动扭曲 + **2–3 层实时青/粉/紫错位漂移全息幻影轮廓重影** + 脉冲星环与飞散 2D 彩玻碎片。
  3. **`毒雾`（`NOXIOUS_FUMES`）**：彻底删除单线条倒水柱；施放时放大既有星云毒雾（`vfx_hd_04` + `vfx_hd_10` + GLSL 翻涌雾浪），大片翠青×蓝紫星云毒雾向前蔓延笼罩整个敌方半场，随后收束沉淀为**哈基米脚底一小片持续翻涌的星云毒雾海**作为常驻光环。
  4. **`幽魂形态`（`WRAITH_FORM`）**：强化以**实时姿态绚彩重影（2–3 层青蓝/紫粉/星金哈基米全息叠影随呼吸与出招同步错位飘曳）**为核心视觉，大幅加浓身周量子星云虚空氛围、星光羽屑、精致星环与角色虹彩轮廓光。
  5. **`斗篷与匕首`（`CLOAK_AND_DAGGER`，纯技能牌）**：采用**折光星夜棱镜斗篷**（`vfx_hd_11_refractive_prism_cloak.png`）+ 独立**星晶小刀**（`vfx_hd_12_star_crystal_shiv.png`）；哈基米侧身甩臂唤出半透明光学折光斗篷严密遮盖身前，随即斗篷碎散成紫蓝光菱轻拂散开，两把冰蓝星晶小刀自折光中凭空析出悬停身侧待命（绝不外射攻击敌人）。
  6. **`华丽收场`（`GRAND_FINALE`，2.35s「月下星幕·极光谢幕终章」）**：彻底废除廉价塑料红帘与贴图竖插剑；以宏大终结感打造全屏剧场级大招——**第一幕**全屏切入深空极光海 + 一束通透宏大的天顶银紫月华圣柱与双子幻影现身；**第二幕**双子月华疾驰交错划出**横贯 100% 屏幕的巨型弯月彩虹星弧斩**劈穿敌阵 → `0.15s` 高对比终结冲击帧 → 星弧轰然引爆成**全屏绚彩四芒星超新星（✦）+ 双重彩虹极光冲击波 + 漫天爆散星晶与流光花瓣雨**（带可逆阻尼微震与 `hurt`/`die` 单帧瞬时熔断）；**第三幕**星尘雪落中优雅欠身挽刀花无声落地。

### D-022：里程碑 #11 全量实装上线 — Module B-3 哈基米剧场版全栈部署（`55` 动画 + `23` 常驻状态/`26` `*_POWER` + `92` 路由跨场/零误伤引擎 + C# 零竞态实时同步，Steam `mods/` 1:1 实装！）
- **状态**：`CONFIRMED / SEALED`（`2026-12-14` 用户正式批准 `D-021 v2.2` 5 卡终审样片并确立 `P-006` 十大准则宪法后，经 Layer 1 全量总蓝图 → Layer 3 Gate A `✅ APPROVE` → 双路并行沙盒与 C# 实装 → Layer 3 Gate B `✅ APPROVE` → `tools/build_and_deploy.ps1` 官方打包与 3/3 真 PCK 独载冒烟全绿后完成 1:1 Steam `mods/` 实装与 GitHub 同步）
- **全量核心交付**：
  1. **统一 `55` 动画 Spine 4.2.43 剧场骨架（`hakimi.spine-json` = `82518c3e80a1ec8b`，`2.83 MiB`）**：`17/17` 封版基础动画逐字节冻结、`5/5` 用户拍板 `v2.2` 先锋动画逐字节晋升、其余 `33/33` B-2 专属动画全面按 `P-006` 三档分级（Tier S/A/B）扩幅重构并求解 `38/38` 二级物理惯性链；全 55 动画 60fps 实检 **`9,542,848` 三角形 `0` 翻转**；
  2. **模块化 Godot 4.5.1 剧场版 VFX 引擎（`0` 图集重排、`0` 负 `z_index`、`0` GLSL `TIME`、`0` `draw_rect`、`0` 相机改写）**：晋升 `4` 份脚本（`hakimi_director.gd` / `hakimi_cinema_auras.gd` / `hakimi_cinema_stage_vfx.gd` / `hakimi_cinema_fullscreen_ult.gd`）、`12` 个全新纯 `u_time` `vfx_*.gdshader`、`12` 枚过审无损 RGBA8 `vfx_hd/` 精绘透明组件（`0` 禁用旧文件）与 `card_action_routes.json`（`schema_version=2`，`92` 路由 + `3` 别名）；实测 `50/50` 纯防御/产牌/过牌技能 `enemy_hit == 0`、`42/42` 敌方互动卡真实命中、`23/23` 常驻（`26/26` `*_POWER` ID）精准启灭、`6/6` Zone A 脚下星盘严格 `parent_rotation == 0 & pos_y_drift == 0`、8 态并发自动柔化 `0.0%` 遮脸、`30/60/144fps` 偏差 **`0.0%`**、`_exit_tree()` `0` 节点泄漏；
  3. **100% 只读 C# 运行期桥接（`"affects_gameplay": false`，`.NET 9 Release` `0` Warning / `0` Error，`16/16` Harmony 2.4.2 补丁通过 `sts2.dll v0.114.0` 反射实检）**：新增 `PowerStatusSyncPatch.cs`（挂接同步 `Creature.ApplyPowerInternal` / `RemovePowerInternal` / `InvokePowerModified` 零竞态同步全部 26 `*_POWER` 并过滤幽魂负敏捷；IL 验真 null-safe 前置静默本地哈基米原版 `NSerpentFormVfx` 绿蛇防视觉冲突）、升级 `CardActionPatch.cs`（补全类级 `[HarmonyPatch]` 并只读采集 `VfxSpawnPosition` / `HittableEnemies`）、升级 `GeminiSilentConfig.cs` 新增 3 项热刷新开关（`EnableFullScreenFinisherEffects` / `EnablePersistentStatusAuras` / `EnableExtendedCombatVfx`，默认全开）。
- **里程碑 #11 生产实装指纹（`verify_pck.py staging` `4/4 OK`，`17/17` 受保护文件 `0` 字节漂移，Steam `mods/` `9/9` 文件 SHA-256 1:1 匹配）**：
  - **运行期四包与 DLL**：`GeminiSilent.pck` = `0af3b124115c1bfd`（`21.32 MiB` / `22,355,092 B`，`80` 文件）、`GeminiSilent.dll` = `f8b0878976485f83`（`32,256 B`）、`GeminiSilentCards.pck` = `b2ef31064394d590`（`105.95 MiB`，比特级不变）、`GeminiSilentIcons.pck` = `961bc600219d7b9c`（比特级不变）、`GeminiSilentText.pck` = `f1ff074894c8e4a6`（比特级不变）；
  - **三套真 PCK 独载无头 Godot `4.5.1` 冒烟全绿（`3/3 EXIT=0`）**：`smoke_b2_55anims_pck.gd`、`smoke_cards_batch07_92cards.gd` 与全新 `smoke_b3_full_rollout_pck.gd`（直读 `staging/GeminiSilent/GeminiSilent.pck` 实测全部 12 贴图、14 战斗 Shader、55 动画、92+3 路由、26 能力、6 水平星盘、8 态满载、全屏大招熔断与 0 节点泄漏全绿）。

### D-023：Module C + Module D 两段并行推进拍板（多人联机手势/彩圈剪影 + 5 层能量球 + 10 静默遗物 + 160 条全量中文二创文案 + 三套星夜幻彩 P5 斩杀大片 + 14 格 Cut-in）
- **状态**：`CONFIRMED`（`2026-12-14` 用户正式拍板 A1–A4 并确认渲染与音效方案，同时保留 Module B-3 全部动作的随时微调空间）
- **核心架构与参数锁定**：
  1. **Wave 1 优先快交付（Module C-1 + Module D）**：
     - **Module C-1**：多人组队 4 套竖向手臂手势（`multiplayer_hand_silent_{point,rock,scissors,paper}` `422×1200` 竖直向上 `-Y`，精确对齐 `NHandImage` 枢轴）、顶栏/联机头像与精确轮廓描边（`character_icon_silent` + `_outline` `85×85`）、地图投票标（`49×64` & `46×60`）、选人按钮头像与未解锁剪影（`132×195`，全 `CompressedTexture2D` 无损 `.ctex`）、5 层星夜双子能量球（`256×256` × 5 + `74×74`/`24×24` 能量标 + 皇家星夜紫数字描边）及全部 **10 件静默专属遗物**（`SilentRelicPool` 8 件 + `RING_OF_THE_DRAKE` + `YUMMY_COOKIE` 静默版，含 `256×256` `BigIcon`、`85×85` `Icon` 与精确 `IconOutline`）；
     - **Module D**：基于《Character Bible v1.0》完成全部 **6 张表 `160` 条静默中文二创文案**（`characters` / `ancients` / `epochs` / `relics` 仅重写 `.flavor` 且 100% 不碰机制 `.description` / `achievements` / `events`），将 `LocalizationPatch.cs` 泛化为多表热开关与原版快照回退架构，并同步草拟合规 Steam 创意工坊双语介绍（显式署名 ZipZipPipe 及非官方免费声明）。
  2. **Wave 2 重磅精磨（Module C-2）**：
     - **三套致死斩杀动画（严格仅在“结束整场战斗”触发 + `星夜幻彩 P5 变奏` 实时矢量结算）**：
       - ① **小刀连击终结**：稀有尊享默认 **`ShivKillChainThreshold = 4`**（基于 `STS2-AI-Advisor` 120 局 `2,518` 场实测约 `18.8%` 飞刀杀局）；
       - ② **高额毒伤结算终结**：默认 **`PoisonLethalDamageThreshold = 25`**（严格累计单次中毒结算周期总毒伤，完整涵盖 `Accelerant` 触媒多次触发连跳，约 `18.7%` 毒杀局）；
       - ③ **《华丽收场》终结整场战斗**：**`100%` 触发**（严格挂接 `Hook.AfterCombatVictory` 零误触）；
       - 全部提供 BaseLib 配置滑块 + `EnableKillShow` 开关；渲染采用 **1080p `.ogv`（Godot 原生 `VideoStreamTheora`）+ 无损 PNG 哈基米主立绘与眼神切片 + 顶层实时矢量 P5 斜切结算（动态回显连刀数/毒伤值，点击随时跳过）+ 纯原创合成 `.wav` 音效（预留人声槽位）**。
     - **14 格战斗 Cut-in 表情包**（对齐 `docs/character-bible.md` §6.2）+ **选人背景 / 篝火休息（映射 `overgrowth/hive/glory_loop`）/ 商店（复用已封版 `relaxed_loop`）**。

### D-024：里程碑 #12 全量实装上线 — Wave 1（Module C-1 全 47 枚无损 UI/联机四手/五层能量球/10 遗物 + Module D 全 6 表 107 键汉化 + 两张先古牌竖版 `5:7` 比例修复，Steam `mods/` 1:1 实装！）
- **状态**：`CONFIRMED / SEALED`（`2026-12-14` 经 Layer 3 `ultimate_auditor` Gate A R02 + Gate B R02 纯白 `#FFFFFF` 法医 0 黑晕终验全票 `✅ APPROVE`、`.NET 9 Release` `0W/0E`、`37/37` 实机 `sts2.dll` Harmony 反射验真、4/4 `verify_pck.py OK`、4/4 真 PCK 独载 Godot `4.5.1` 冒烟 `EXIT=0` 与 Steam `mods/` `9/9` SHA-256 1:1 实装上线）
- **核心交付与生产指纹**：
  1. **2 张静默先古牌原生竖版 `5:7` 全画幅修复（`GeminiSilentCards.pck` = `4BC3856832533C25`）**：实测 `SlayTheSpire2.pck` & `scenes/cards/card.tscn` 确认 92 张活跃静默卡中仅 `Suppress`（压制）与 `Wraith Form`（幽魂形态）走 `AncientPortrait`（`598×842` 拉伸填满整卡），官方原图精确尺寸为 **`606×852`（HD）** / **`250×351`（Atlas，我方 2× 无损 `500×702`）**；已完成原生竖幅重构并避让顶部先古横幅（`Wraith Form` 双猫耳与呆毛 0 裁切），`smoke_cards_batch07_92cards.gd` 双尺寸断言 `92/92 PASS`；
  2. **Module C-1 全套 `47 / 47` 无损 `CompressedTexture2D`（`GeminiSilentIcons.pck` = `6FDEF3BFF8BE0A2B`，`96` 文件，`0` 付费 API，`0%` RealESRGAN）**：4 套统一右手 5 指解剖与星夜宽袖联机四手（`422×1200`，枢轴死锁 `point(163,14)` / `rock(197,127)` / `scissors(197,18)` / `paper(197,16)`，无缝续延平齐 `y=1200`）、6 枚 UI 图标及 `0.0px` 同源轮廓/锁定剪影（顶栏 `85×85` 过 `art_qc.py` `H=236.5°` + `3.5px` 轮廓、地图双尺寸 `49×64`/`46×60`、选人 `132×195` + `alpha_diff=0` 锁定剪影）、5 层同心能量球（`256×256` × 5，圆心误差 `< 0.25px`，L3 0 伪符文，L4 中心 `0.000`，L5 12 点猫耳冠镂空 `hole_a=0`，数字描边 `#1A1044FF`）+ `74×74`/`24×24` 能量图标，以及全部 10 枚静默专属遗物（`30` PNG，纯白 `#FFFFFF` 法医 0 黑晕、`0.0px` 轮廓漂移、`yummy_cookie_silent` 金星严格仅落 `左耳`）；
  3. **Module D 全 6 表 `107` 键简体中文人设汉化（`GeminiSilentText.pck` = `21F38070657E5EA9`，`6` 文件）+ 双语创意工坊发布页 `docs/steam-workshop-description.md`**：覆盖 `characters(12)` / `ancients(53)` / `epochs(26, 省略8条TODO)` / `relics(9静默独占+1动态YUMMY_COOKIE.SILENT.flavor, 物理省略全局YUMMY_COOKIE.flavor与22枚机制/标题键)` / `achievements(4)` / `events(2)`；
  4. **Wave 1 全量只读 C# 补丁（`GeminiSilent.dll` = `F2AE567A49939C6D`，`.NET 9 Release` `0W/0E`，`37/37` 实机 Harmony 目标验真）**：新增 `CharacterUiPatch.cs`、`EnergyOrbPatch.cs`（精确分离 `74×74` 与 `24×24` 内联图标及绿粒子 `SelfModulate` 改色）、`RelicIconPatch.cs`（`!IsCanonical` 防 `AssertMutable`），泛化 `LocalizationPatch.cs` 至 6 表热切换 + 静默限定 `YummyCookieFlavorPatch`，新增 `EnableIcons` BaseLib 开关。

### D-025：里程碑 #13 体验版全量实装上线 — Wave 2 场景/Cut-in/图腾标/92卡零信息丢失主体比例重构 + 斩杀 v3.0 抢先体验窗（Steam `mods/` 1:1 实装 & GitHub 同步！）
- **状态**：`CONFIRMED / SEALED`（`2026-12-14` 经 Layer 3 `ultimate_auditor` Gate B R02 `✅ APPROVE`、`.NET 9 Release` `0W/0E`、`VerifyWave2Harmony` `62/62 PASS`、RTX 4070 Ti 实机 Vulkan GPU 3 联校验 `0` 报错/`0` RGB 平方暗化、`verify_pck.py staging` `4/4 OK`、`5/5` 真 PCK 独载 Godot `4.5.1` 冒烟 `EXIT=0` 与 Steam `mods/` `9/9` SHA-256 1:1 实装上线；同步保留 Stage 2 斩杀动画 v4.0 最终填充窗口）
- **核心交付与生产指纹**：
  1. **地图图腾标 Concept D（用户选定 `D`）**：星云药瓶 × 交叉双晶刃 × 猫耳星冠图腾替换 `map_marker_silent_{49x64,46x60}.png`（纯白 `#FFFFFF` 0 黑晕、0 裁边）；
  2. **14 格无损战斗 Cut-in 表情包（`640×480` RGBA8，`art_qc.py` `14/14 PASS`，`std(H)=0.86° / std(V)=0.59%`）+ `hakimi_cutin_overlay.gd`**：修复 `#11 twin_holo` 零重叠（`0px`），全量接入 `CutInPatch.cs` 只读触发；
  3. **选人星夜观星台（`char_select_bg_hakimi.tscn/.gd` + `2561×1201` + `0.835` 抬升活体 Spine `idle_loop` + `2560×1200` `silent_transition.png` 红通道渐变转场）**：完美对齐原版 `AnimatedBg` 布局且零遮挡左侧信息板；
  4. **独立非战斗篝火休息双睡姿（`50% / 50%` 无偏随机，彻底废除并清理旧 `#2`）+ 动态公转双子星 + 满周梦境炫彩特效**：
     - 睡姿 #1（`rest_site_hakimi.png` `1024×1024`，SHA `3398845a5cca`）：最小化精准修袖版折叠倚腕熟睡（双手与左右两袖自然衔接、零重叠荷叶边、零睫毛孔洞、纯白 0 黑晕）；
     - 睡姿 #3（`rest_site_hakimi_sleep3.png` `1024×1024`，SHA `30bc68f0f6c2`）：俯身猫团翘尾埋脸睡姿；
     - `hakimi_rest_site_sprite.gd` + `hakimi_campfire_life.gdshader`（`varying v_modulate`，Vulkan 实测亮度比 `1.0143×` / `1.0165×` 零暗化）：双睡姿统一由 Godot 实时公转渲染双颗四芒星带星尘尾迹、4 层极光梦境环、抬升不遮脸 `Zzz`、虹彩梦泡与三路粒子；
  5. **独立非战斗商店立绘（`merchant_hakimi.png` `1024×1024`，SHA `a8807656d0e6`）+ 全周双星炫彩特效**：3/4 侧颜下蹲探身端详遗物（0 武器、非正面站桩），配 `hakimi_merchant_sprite.gd` + `hakimi_merchant_life.gdshader`（Vulkan 实测 `1.0145×` 零暗化）与动态双子星、3 层地面棱镜环、双全周极光带、8 颗星芒与指尖涟漪；
  6. **全 92 卡主体比例重平衡（`v1.1-zero-loss`）**：`89/89` 横版卡完成零机制信息丢失主体放大/精保重构（`43 ZOOM / 35 KEEP / 11 zero-loss-fallback REDRAW` 候选留档；最小原生裁剪 `1144×870 > 1000×760` 纯 Lanczos 降采样；`Suppress` / `Wraith Form` / `Shiv` 零触碰，`GeminiSilentCards.pck` = `74495A7DD76683EB`）；
  7. **斩杀 v3.0 抢先体验版占位（`gemini-omni-1.2-flash` `5s` + 3 套 Atlus P5/P3R/Metaphor 实时结算）**：已实装 `GeminiSilentIcons.pck`（`EFD2C188EFB5DA73`，`184` 文件，`0` `sleep2` 残留）与 `GeminiSilent.dll`（`752966A3CF065473`，`62/62` Harmony PASS）；Stage 2 将以 **10 秒带敌人实打互动的斩杀 v4.0 + Overkill/斩杀伤害/小刀连招分档回传** 完成最终填充（Milestone #14）。

### D-026：`v0.9.1` 实机体验热修复工程边界 + Steam 创意工坊离线套件 + 斩杀动画 `v4.2 / v4.3` 运镜与满特效规范（Teamwork 2 → Teamwork 3 交接基线）
- **状态**：`CONFIRMED`（`2026-12-14` `v0.9.1` 全 6 项实机修复 + BaseLib `17/17` 静态配置已通过 `.NET 9 Release` `0W/0E`、`VerifyWave2Harmony` `72/72 PASS`、RTX 4070 Ti GPU 实测、`5/5` 真 PCK 独载冒烟 `EXIT=0` 与 Layer 3 Gate B `✅ APPROVE` [`work/qa/audit_v0_9_1_hotfix_gate_b_r01.md`]；Steam 创意工坊套件已就绪且零上传；斩杀 `v4.2/v4.3` 三支 10s 1080p 母带已生成目验，整体交接至 `mode 制作的 teamwork 3` 立即发布 `v0.9.1` 并收口 `v1.0.0`）
- **持久技术决策与架构不变量**：
  1. **对抗 `.NET 9 RyuJIT` 跨 Mod 内联（`RelicIconPatch.cs`）**：因 `BaseLib.dll` 先于本 Mod 加载并对 `NRelic.Reload()` 挂接 Harmony 补丁，.NET 9 会内联短小的非虚 Getter（`RelicModel.get_Icon/IconOutline/BigIcon`）；永久改为直接 Patch 四个 `virtual` 路径属性（`PackedIconPath` / `PackedIconOutlinePath` / `BigIconPath` / `ResolvedBigIconPath`），并加 `LocalContext.NetId.HasValue` + `IsCanonical` 历史局防护、移除空结果负缓存并在 `ModEntry` 热开关触发 `RelicIconChanged()` 刷新；
  2. **`BaseLib 3.4.7` `SimpleModConfig` 强静态约定（`GeminiSilentConfig.cs`）**：BaseLib 反射器仅挂载 `public static` 配置属性；永久保持全部 17 项配置为 `public static` 并对 `Instance` 标注 `[ConfigIgnore]`；
  3. **图鉴筛选图标与实机比例锚点（`CharacterUiPatch.cs` / `CreatureVisualsPatch.cs` / `hakimi_rest_site_sprite.gd`）**：全库仅 `silent_icon.tscn` 与 `card_library.tscn`（`%SilentPool/Image` 与 `Image/Shadow`）硬编码静默圆头；战斗 Spine 统一以幂等 Meta 锁死 `CombatVisualScaleMultiplier = 1.16f`（`282.6 px` 对齐原版 `284.3 px` 误差 `<0.6%`，保持 `NCreatureVisuals` 自身 `(1,1)` 不偏 `Bounds/VfxSpawnPosition`）；篝火双睡姿标定为 Pose #1 `0.45 @ (-32,52)`、Pose #3 `0.46 @ (-30,64)` 严格匹配原版 `154 px` 碰撞盒与篝火柴堆；Cut-in 标题栏统一精简为 `★ 哈基米`（去除表情说明、避开 Windows `msyhbd.ttc` 缺失 `✦` 豆腐块）；
  4. **`sts2.dll` `DamageResult.TotalDamage` 排除溢出伤（`KillShowPatch.cs`）**：计算致死毒爆与结算遥测时永久采用 `FullHitDamage = Blocked + Unblocked + Overkill`，避免低血敌人被高额毒伤斩杀时漏判或少报；
  5. **STS2 `v0.114.0` Steam 创意工坊离线构建规范（`release/steam_workshop/`）**：实证 `ModManager` 原生支持 `"extra_pcks"` 数组（4 包合并单条目加载 + `mod_image.png`），但游戏内无上传器，须用 `steamcmd +workshop_build_item` 投递 AppID `2868840`（默认 `visibility = 2` 私密草稿）；Windows PowerShell 5.1 脚本永久保持纯 ASCII，UTF-8 中文清单独立存放 `manifest_template.json`，且 `release/steam_workshop/content/` 产出的重二进制严禁入 Git；
  6. **斩杀动画 `v4.2 / v4.3` 运镜、身材与满特效标准**：彻底废除居中锁死运镜、幼态短腿头大比例、无版权实体盔甲怪、素白肥皂泡与无收尾简动作；永久锁定「游走三分法构图不居中死锁 + 5.8–6.0 头身修长少女比例 + 模糊发光眼镜黑雾敌方且明确呈现碎散/消融 + 全程人物足底星芒光波/全息幻影/流萤 + 武器道具满特效（小刀满刃星轨、毒爆星云星环彩泡、华丽收场 4 段连击明确击碎收尾）」。

### D-027：`v0.9.2` 体验版热修复上线 — 全部静默遗物/图鉴圆头/地图标/选人标原版同尺幅标定 + 永久解除所有游戏/依赖版本硬限制
- **状态**：`CONFIRMED / SEALED`（`2026-12-14` 经独立测量 `SlayTheSpire2.pck` 原版全职业贴图、纯 32-bit 浮点预乘 LANCZOS 重导出并完整继承 Wave 1 R02 光学融合零白底黑晕管线、`5/5` 实机 `sts2.dll` `ModManifest.ReadFromStream` 反序列化验真、`verify_pck.py staging` `4/4 OK`、`5/5` 真 PCK 独载 Godot `4.5.1` 冒烟 `EXIT=0`、`72/72` `VerifyWave2Harmony` PASS 与 Layer 3 `ultimate_auditor` Gate B `✅ APPROVE` [`work/qa/audit_v0_9_2_icons_noversion_gate_b_r01.md`] 后 1:1 部署至 Steam `mods/` 并发布公开 GitHub Release `v0.9.2`）
- **核心决策与生产指纹**：
  1. **全量 UI / 遗物 / 地图标对齐原版 STS2 像素占比（`38 / 38` PNG 无损重导出，0 付费 API，0% RealESRGAN）**：
     - 全部 **10 件静默专属遗物（`30` 枚 PNG）**：`big/` `256×256` 统一标定至 **`248 px`（`96.9%`）**（原版 `244–254 px`）、`icon/` `85×85` 统一标定至 **`79 px`（`92.9%`）**（原版 `75–79 px`）、`outline/` `85×85` 纯白 `#FFFFFF`（`non_white=0`、`cov=100.0%`、`drift=0.0 px`、`ol_bdr=0`），并保留 R02 混合抠图纯白 `0` 黑晕；
     - **顶栏 & 卡牌图鉴左上角静默圆头（`85×85`）**：放大至 **`72×79`（`84.7%×92.9%`）** 对齐原版 `75–77×62–80`，配套 `_outline` `ol_bdr=0`、`drift=0.0 px`；
     - **地图标记 Concept D**：紧缩边距至 **`49×56`（`36.8%` 面积）** & **`46×53`（`37.4%`）**，对齐原版 5 职业均值 `36.6%`，`soot=0/0/0/0`；
     - **能量标 & 选人按钮标**：`energy_silent.png` `70×72`（`67.7%` vs 原版 `67.0%`）、`silent_energy_icon.png` `22×22`（原版精确 `22×22`）、`char_select_silent.png` `130×191`（`98.5%×97.9%`）+ `_locked` `alpha_diff=0`；
  2. **永久移除一切游戏与依赖版本硬限制**：经实测 `sts2.dll` `ModManager.TryLoadMod` 与 `ModManifest.ReadFromStream` 验证，省略 `"min_game_version"` 与对象式依赖中的 `"min_version"` 可实现 `0` 报错 `0` 迁移警告加载；已从全部 4 份模块清单（`godot/*/*.json`）、`release/steam_workshop/manifest_template.json` 与 `release/steam_workshop/workshop_item.vdf` 永久移除 `0.114.0` / `3.4.7` 硬版本锁，避免未来游戏更新导致加载阻断；
  3. **`v0.9.2` 生产实装指纹（Steam `mods/` `9/9` SHA-256 1:1 匹配）**：`GeminiSilent.dll` `86E350B20D502822`（`86,528 B`）、`GeminiSilent.pck` `F20BC30AF7C1589B`（`22,358,708 B`）、`GeminiSilentCards.pck` `74495A7DD76683EB`（`111,133,828 B`）、`GeminiSilentIcons.pck` `01B47CE827212C18`（`71,440,488 B`, `184` 文件, `38/38` 新导入 `GST2` `.ctex` 逐字节验证）、`GeminiSilentText.pck` `21F38070657E5EA9`（`15,428 B`）。

### D-028：`v0.9.3` 全栈测试版实装与公开上线 — Boss 战 5 FPS `TrackEntry.mixingFrom` 根治 + 中英双语（`哈基米`/`Hakimi`）+ 假商人统一 + 选人大幅悬浮动态立绘 v3 + 死亡永久双彗星 v3 + 斩杀 `v4.7` 异色瞳与厚底短靴全统一
- **状态**：`CONFIRMED / SEALED`（`2026-12-14` 经 Layer 3 `ultimate_auditor` 6 大支柱法医 Gate B 全票 `✅ APPROVE` [`work/qa/audit_v1_0_0_rc3_gate_b_r01.md`]、`.NET 9 Release` `0W/0E`、`VerifyWave2Harmony` `77/77 PASS`、`verify_pck.py` `4/4 OK`、`5/5` 真 PCK 独载 Godot `4.5.1` 冒烟 `EXIT=0` 与 Steam `mods/` `9/9` SHA-256 1:1 实装并发布公开 GitHub Release `v0.9.3`；严守零 Steam 创意工坊上传直至用户就 `v1.0.0` 正式授权）
- **核心技术修复与视觉升级**：
  1. **根治 Boss 战越打越卡掉至 `5–7 FPS` 的 C++ 内存与骨骼链泄漏（`hakimi_cinema_auras.gd` / `hakimi_director.gd`）**：定位 RTX 5070 Ti 实机长战暴跌真凶并非贴图缓存，而是 `time_scale = 0.0` 残影克隆体（余像 2 影 / 幽魂形态 3 影 / 鬼影池 4 影）每帧对 `default_mix = 0.06` 骨架重复调用 `set_animation()` 叠加 `update_skeleton(0.0)`，导致 `spine-cpp` `TrackEntry.mixingFrom` 链表无限挂接（`+300` 节点/秒、`+1.5 MB/s` C++ 堆增长），Boss 击杀后 `clear_active_powers()` 清空残影即刻恢复满帧。改为稳态同动画仅同步 `set_track_time()`，切换/生成快照前强制 `clear_track(0)` + `set_to_setup_pose()` + `set_mix_duration(0.0)`，隐藏/淡出即刻清空轨道；RTX 4070 Ti 1080p Vulkan 9 能力并发从 6 秒内 `114.7 → 16.1 FPS` 提升至连续 960 帧稳锁 **`142–146 FPS`（`0.0 MB` 泄漏）**，Layer 3 独立 600 帧压测确认 **`max_mixingFrom_depth = 0`**；
  2. **假商人（`NFakeMerchant`）同模等比例缩放统一（`SceneCharacterPatch.cs`）**：新增 `FakeMerchantCharacterPatch`（`77/77` Harmony 实机 `sts2.dll` 反射验真 `_players` / `_characterContainer`），统一挂载与真商人一致的 `HakimiMerchantVisual` 并动态按 `1.0 / container.Scale`（`1 / 1.75`）等比例逆缩放；
  3. **完整中/英双语适配（`GeminiSilentText.pck` 12 表 / `214` 键 + `LocalizationPatch.cs` + 双语 Overlay）**：新增完整 6 张 `eng/*.json`（`107` 键，角色名 `Hakimi` 罗马音、遗物/先古/历史节点/成就/事件全英化且严格隔离 `YUMMY_COOKIE.SILENT.flavor`），`LocalizationPatch.cs` 与 `YummyCookieFlavorPatch` 支持 `zhs`/`eng` 双语热切，`KillShowPatch` / `CutInPatch` 向 `hakimi_killshow_overlay.gd` 与 `hakimi_cutin_overlay.gd` 动态注入语言码实现纯中（`哈基米`）/纯英（`Hakimi`）零溢出零串码切换；
  4. **Track A `v3` 选人界面大幅悬浮动态立绘（`char_select_bg_hakimi.gd` + `hakimi_char_select_life.gdshader`）**：全新俏皮「猫爪+小虎牙歪头坏笑」立绘（`1024×1280` 无损 RGBA8，`white_soot=0`、`border_max_alpha=0`），通过 `AnimatedBg` 精确 `affine_inverse()` 放大至 `124%` 视口高度铺满右半屏且零裁耳、零遮挡左侧信息板，实装 **11 处跟随浮动的局部特效锚点**（左耳星发夹闪耀、双色异色瞳高光微闪、猫耳周期微颤、左腰星云毒瓶冒泡、指尖迷你旋转星盘、裙摆星坠微光、猫尾星尘尾迹 + 极光丝带），`aspect_ratio_err < 1e-7`；
  5. **Track B `v3` 死亡退场动画与败北双刃永久双彗星（`hakimi_death_visual.gd` + `DeathVisualPatch.cs`）**：全路径覆盖战斗/商店/营火/事件/放弃与复活复原 `restore_for_revive()`；消散期扩充至 5 道后景 + 6 道前景三通道炫彩拉丝丝带 + `120` 枚贴带星晶/火花微粒 + `110` 枚轮廓星尘；严格保留原版星晶双匕首模型配色并以非对称不规则角度交错插地（`-19.5° @ (+28,-14)` × `+42.5° @ (-42,+14)`）；远端青蓝星 `(-96,-40)` 与近端香槟金星 `(+108,+34)` **永久保留于双刃前后不再消失**，持续伴随循环星辉波纹、环绕微星萤火与 `44` 枚上升星尘；
  6. **Track C 斩杀动画 `v4.7` 终极原设统一三部曲**：`kill_shiv`（`7.00s / 210f`，裁除静态平移开场直入 `f13` 飞刀爆发 + 瞬影分身/拉丝光带 + 非对称逐一飞刺 + 结局双瞳睁开）、`kill_poison`（`7.00s / 210f`，裁除僵直滑步直入 `f36` 跃空翻腾 + 彩虹星云拖尾 + 毒爆超新星）、`kill_grand_finale`（`7.333s / 220f`，保留原版帷幕跃落与华丽分镜 + 满动作斩击星芒特效）；全三支统一为原设**白堆堆星饰短袜 + 紫蓝幻彩厚底玛丽珍短靴**，并通过 1080p 模板追踪精确锁定全三支**右粉左金异色瞳（`#D84EA8` / `#E8B242`）**与无裁切 `eye_slice.png`（`seam/wrap MAE < 3.5`、`-14.0 LUFS` 立体声、60fps 演示 `0` 黑帧）；
  7. **`v0.9.3` 生产实装指纹（Steam `mods/` `9/9` SHA-256 1:1 匹配，`GeminiSilent-v0.9.3.zip` `201.43 MB` SHA `CDDF48105963C4F0`）**：`GeminiSilent.dll` `F2402CEF95E70E1B`（`93,696 B`）、`GeminiSilent.pck` `8AD8AC3A6CF98C76`（`22,361,364 B`）、`GeminiSilentCards.pck` `74495A7DD76683EB`（`111,133,828 B`）、`GeminiSilentIcons.pck` `5F19FED2A6C9B90F`（`84,074,336 B`, `196` 文件）、`GeminiSilentText.pck` `D61DC71242D82903`（`30,596 B`, `12` 文件 `zhs+eng`）。

### D-029：Milestone #14 — `v1.0.0` 正式版全球上线（Steam 创意工坊 `3856169758` + GitHub Release `v1.0.0` + 全套零复用原创宣传视觉与隐藏彩蛋留白）
- **状态**：`CONFIRMED / SEALED`（`2026-12-14` 经用户正式签署确认发版并明确授权上传 Steam 创意工坊，全 5 份清单 + `GeminiSilent.dll` `FileVersion=1.0.0.0` + 7 张全新手绘零复用创意工坊配图/宣传图 + 对标 `ClaudeFool` 结构重写且严格隐藏第三斩杀的中英双语文案全部通过 Layer 3 `ultimate_auditor` Gate B R02 `✅ APPROVE` [`work/qa/audit_v1_0_0_ga_workshop_gate_b_r02.md`] 后，完成本地 Steam `mods/` `9/9` SHA-256 1:1 部署、Steam 创意工坊 `AppID 2868840` 正式公开发布与 GitHub Release `v1.0.0` 同步上线）
- **核心发布成果与指纹**：
  1. **Steam 创意工坊正式上线（AppID `2868840`）**：条目 ID **`3856169758`**（`https://steamcommunity.com/sharedfiles/filedetails/?id=3856169758`），通过 Valve 官方 `Steamworks.NET` `ISteamUGC` 接口一次性完成公开上线、上传 `208.14 MB` 单条目 `extra_pcks` 载荷（`7/7` SHA-256 匹配）、上传全新封面与全部 **5 张全新 `1920×1080` 宣传画廊图**、设置 `Cosmetics / Simplified Chinese / English` 标签并自动关联前置依赖 **BaseLib (`3737335127`)**；
  2. **100% 零复用全新重绘宣传视觉（`0` 付费 API）**：全部 7 份创意工坊视觉产物（`preview_cover.jpg` `1280×720` `337.1 KB`、`mod_image.png` `512×512`、`gallery/01..05*.jpg` 5 张 `1920×1080`）均基于 9 张全新原创手绘插画合成（严格零复用 Mod 内既有卡面/立绘/截图，且删除旧 6 张画廊图），严格保持粉金异色瞳、左耳单四芒星发夹与厚底玛丽珍短靴设定；
  3. **公开文案规范与彩蛋留白**：对标 `ClaudeFool` 创意工坊结构重写中英双语文案（`< 8000` UTF-8 字节），完整包含 AI 第一人称自我介绍、1.0 特性、BaseLib 17 项设置、功能摘要、报错指引、订阅指南、原作者 **ZipZipPipe（胖次狐）** 致谢、免费非官方声明与署名 `Gemini（Antigravity · Google DeepMind） × yuxixi311`；公开文案与宣传图仅介绍**小刀斩杀**与**毒爆斩杀**，第三支斩杀保持 100% 游戏内隐藏留白；
  4. **`v1.0.0` 正式版生产指纹（Steam `mods/` `9/9` 匹配、`GeminiSilent-v1.0.0.zip` `201.43 MB` SHA `1B09AADBDE151068`）**：`GeminiSilent.dll` `7611176698530148`（`FileVersion=1.0.0.0`、`93,696 B`）、`GeminiSilent.pck` `8AD8AC3A6CF98C76`、`GeminiSilentCards.pck` `74495A7DD76683EB`、`GeminiSilentIcons.pck` `5F19FED2A6C9B90F`、`GeminiSilentText.pck` `D61DC71242D82903`（`verify_pck.py 4/4 OK`、`VerifyWave2Harmony 77/77 PASS`、`5/5` 真 PCK 独载冒烟 `EXIT=0`、`5/5` 实机 `sts2.dll` `ModManifest.ReadFromStream` `0` 报错）。

### D-030：`v1.0.1` 实机热修复上线 — 根治全部 3 套致死斩杀动画结算时序 Bug + 静默地图亮紫作画线条（Steam 创意工坊 `3856169758` SteamPipe 增量推送 & GitHub Release `v1.0.1`）
- **状态**：`CONFIRMED / SEALED`（`2026-12-15` 经实机 `sts2.dll` IL 溯源修复、`VerifyWave2Harmony` `82/82 PASS`、`9/9` 全路径斩杀状态机实测、`4/4` 主题色切换/回退实测、`verify_pck.py 4/4 OK` 及 Layer 3 `ultimate_auditor` Gate B R01 `✅ APPROVE` [`work/qa/audit_v1_0_1_hotfix_gate_b_r01.md`] 后，全渠道同步上线）
- **核心修复**：
  1. **根治全部 3 套致死斩杀动画被提前清空无法触发的 IL 时序 Bug（`KillShowPatch.cs`）**：经实机 `sts2.dll` IL 实测确认真实执行顺序为 `AfterCardPlayed` / `PoisonPower.Trigger 结束` → `CheckWinCondition` → `EndCombatInternal` → `AfterCombatEnd (@410)` → `AfterCombatVictory (@635)`；移除 `AfterCardPlayed`、`WrapPoisonTriggerTask.finally` 与 `AfterCombatEnd` 的提前清空，改由 `BeforeCardPlayed` / `BeforeSideTurnStart` / `BeforeSideTurnEnd` / 非合格 `AfterDamageReceived` 四重边界精准防跨怪误触，新增多敌同回合毒杀清场保留与直接匹配自动打出/爆发复制的 `GrandFinale`；
  2. **静默地图作画亮紫线条与联机紫系主题色（`CharacterUiPatch.cs`）**：新增 `SilentThemeColorPatches`，将 `Silent.MapDrawingColor` 从原版暗绿 `#2F6729` 升级为鲜明亮紫 **`#7E3BFF`**，同步将 `Silent.NameColor` 改为 `#C59BFF`、`Silent.RemoteTargetingLineColor` 改为 `#9B6BFF`，受 `EnableMod && EnableIcons` 控制关闭即刻回退原版；
  3. **纯 DLL 增量发布指纹**：4 枚 `.pck` 保持 100% 比特级不变（SteamPipe 仅推送 ~100 KB 增量），`GeminiSilent.dll` `FileVersion=1.0.1.0`（`95,232 B`, SHA `9DC2878D8B036D0D`），`GeminiSilent-v1.0.1.zip`（`201.43 MB`, SHA `8E295B517D2ED366`）。

### D-031：`v1.0.2` 交互控制与双语设置面板升级 — 左侧 Cut-in `0%–100%` 概率滑块 + 毒爆溢出伤害默认 `40`（`10–120`）+ BaseLib 全 17 项中英双语标签与悬停说明
- **状态**：`CONFIRMED`（`2026-12-15` 应用户交互精细化需求完成实现，经 `.NET 9 Release` `0W/0E`、`VerifyWave2Harmony` `82/82 PASS`、`VerifyV102` `21/21 PASS`、`verify_pck.py 4/4 OK` 及 Layer 3 `ultimate_auditor` Gate B 终审后全渠道增量推送）
- **核心架构升级**：
  1. **左侧猫娘对话弹窗改为 `0%–100%` 独立视觉概率滑块（`GeminiSilentConfig.CutInTriggerChance` + `CutInPatch.cs`）**：移除生硬的布尔开关 `EnableCutIn`，新增 `[ConfigSlider(0, 100, 5, Format = "{0:0}%")]`（默认 `100%`）；`0%` 零开销完全关闭，`100%` 全触发，中间值在通过冷却检查后以 `Random.Shared.Next(100)` 独立掷骰（绝不触碰局内确定性 `Rng`，且未抽中不触发虚假冷却惩罚）；实证 `BaseLib.ModConfig.LoadInternal` 自动平滑迁移旧 `.cfg` 零报错；
  2. **致死斩杀动画一键开关 + 滑块微调 + 单次毒爆未截断理论毒伤默认 `40`（`GeminiSilentConfig.cs` + `KillShowPatch.cs`）**：保留一键关闭开关 `EnableKillShow` 与小刀门槛滑块 `ShivKillChainThreshold`（`2–8`, 默认 `4`）；`PoisonLethalDamageThreshold` 升级为 `10–120` 步长 `5` 默认 **`40`**，并以 `Math.Max(FullHitDamage(r), Math.Max(0, r.IntendedHpLoss))` 双重锁死单次毒爆结算按未截断理论毒伤（含溢出伤）计算（实证 36 血上限小怪挂 50 毒准确按 `50 ≥ 40` 触发）；华丽收场 100% 无条件终结逻辑与公开不剧透规范完全不变；
  3. **BaseLib Mod 设置面板全 17 项中英双语化（`LocalizationPatch.cs` + `[ConfigHoverTipsByDefault]`）**：在 `LoadTablePostfix` 与 `RefreshActiveTable` 中无条件向 `settings_ui` 注入 `GEMINISILENT-*` 专属前缀全部 40 键中/英标签与悬停说明（0 触碰原版键、0 隐藏彩蛋剧透、0 `.pck` 改动），关闭 `EnableMod` 或 `EnableTextOverride` 时设置界面依旧清晰可读；
  4. **纯 DLL 增量发布指纹**：4 枚 `.pck` 保持 100% 比特级不变（SteamPipe 增量 ~109 KB），`GeminiSilent.dll` `FileVersion=1.0.2.0`（`108,544 B`, SHA `274EA1C43B33E17A`），`GeminiSilent-v1.0.2.zip`（`201.43 MB`, SHA `7ADF66F24C1CE2DB`）。

### D-032：`v1.1.0` 社区评价驱动标准里程碑 — 方案三通透水彩卡面首波（6 张）+ 柔化 `v10` 四段式斩杀整合（已由 `D-033` 暂缓出货）+ 七分区常驻光环 + 受击/格挡反馈 + 图标/篝火/双语打磨
- **状态**：`CONFIRMED`（`2026-12-15` 回应 Steam 创意工坊 9 条实机评价与 AI 味/演出戏剧性反馈，按用户确认的标准路线图 `v1.1.0` 推进；**`v1.2.0` 延后项**：`card_backflip` IK 僵硬修复、轻/重/连击/毒/格挡 5 动作拆分 + 卡面 Wave 1B/1C 12 张）
- **核心决策与落地**：
  1. **锁定卡面新主画风 = 方案三（米山舞 / *Granblue Fantasy* 通透冷压水彩厚涂）**：全面替代生硬黑边与高对比度平涂，采用柔彩手绘线稿 + 满血非白非城堡通透水彩背景 + 视线锁动作（0 盯镜头）；Wave 1A 使用内置 `image-generator`（0 付费 API Token）完成 **6 张核心卡**（`strike_silent`、`defend_silent`、`neutralize`、`survivor`、`shiv` + 复用已验金锚点 `deadly_poison`），纯 Lanczos 导出 `1000×760` HD + `500×380` Atlas（保留全部 `.png.import` 不变），原版备份于 `work/backups/cards_v1_0_2/`；
  2. **Direction A `v10` 四段式剧场斩杀演出整合（包体大幅瘦身）**：将 9 段已验本地 3s `v10` 片段经 FFmpeg 0-Usage 柔化对比度（`eq=brightness=0.024:contrast=0.90:saturation=0.98` + 轻微暖纸偏移）转码为 `1280×720 30fps` Theora `.ogv`（`lockin/vfx/turn` × 3）+ `-14 LUFS` 立体声 `.wav` + `shatter_frame/poster/stamp.png`；重写 `hakimi_killshow_overlay.gd`（实机视口黑白网点定格 `p5_manga_freeze.gdshader` → 斜切侧颜锁定 `p5_diagonal_cutin.gdshader` → 纯手绘 2D 特效爆裂 → 21 块 UV 映射倒角碎玻璃爆炸 → 回眸直视 `turn.ogv` + 无缝 `poster.png` 定格 → `p5_brush_reveal.gdshader` 干笔印章 → 斜切退场，0.35s 防误触跳过）；移除旧 `v4.7` 冗余视频与 12 枚孤立 `.ctex`，`GeminiSilentIcons.pck` 从 `80.18 MiB` 骤降至 **`34.44 MiB`（`-45.74 MiB` / `-57.0%`）**；公开文案严格对隐藏演出留白；
  3. **常驻状态光环七分区防重叠重排（`hakimi_cinema_auras.gd`）**：在完整保留 `serpent_form`、`wraith_form`、`noxious_fumes` 三大旗舰光环基础上，将 23 种光环映射至 7 个身体锚定分区，次级多 Buff 柔化下限从 `0.58` 提至 `0.76`；`well_laid_plans` 迁至左翼高位 `(-325, -488)`（距 `serpent_form` `357px` 零重叠）+ 双卡签轮廓；`tracking` 升级为右眼平视 `(335, -525)` 星盘准星；`shadowmeld` 新增角色本体 `SpineSprite` 半透明潜行相位（退场/`clear_active_powers` 即刻恢复 `alpha=1.0`）；`afterimage` 升至 3 道速度滞后零泄漏实时残影；`blur` 新增双侧 3 组冰蓝风痕弧线；
  4. **受击/满格挡实时反馈与跨职业/无色卡兜底（`CutInPatch.cs` / `CardActionPatch.cs` / `hakimi_director.gd`）**：`OnAfterDamageReceived` 独立于 `CutInTriggerChance` 转发满格挡（六角星晶护盾波纹 + 火花 + 可逆架盾震动）与掉血（绯紫冲击波 + 碎晶 + 闪光 + 可逆后仰震动，重击 `≥15`/低血强化）；`_card_action_lock_timer` 改为动态读取 Spine 真实动画时长 `clampf(dur - 0.08, 0.30, 1.35)`（受击/死亡即时清零）；为无色与跨职业牌按攻击/技能/能力提供纯视觉语义兜底路由（`enemy_hit_allowed=false` 严格守护）；
  5. **零消耗体验打磨**：`LocalizationPatch.cs` 补齐 `GEMINISILENT.mod_title`（`41/41` 键）并同步刷新 `docs/steam-workshop-description.md` 与 `release/steam_workshop/workshop_item.vdf`；`map_marker_silent_49x64/46x60.png` 加深紫罗兰高对比度外描边与暖奶油内亮边（`a>10` 填充满度 `40.3% → 53.0%`，`a>0` `58.3%`，`a>127` `46.3%`）；`hakimi_rest_site_sprite.gd` 篝火双睡姿比例由 `0.45/0.46` 升至 `0.62/0.63` 并同步重锚双子星/极光环/`Zzz` 符文（脚底稳贴原地面高度）；全仓库版本号同步升至 `1.1.0`（永久零版本硬锁）。

---

### D-033：`v1.1.0` 斩杀动画暂不替换 — 保留 `v1.0.2`（`v4.7`），`v10` 四段式仅作讨论方案归档
- **状态**：`CONFIRMED`（`2026-12-15` 用户审阅 `v1.1.0` RC2 实机录屏后明确拍板：「斩杀动画暂时不予以替换，这是我们一个讨论方案，不再新版本中替换」）
- **核心决策与落地**：
  1. **完整归档 `v10` 讨论方案（零丢失）**：将此前合入的 49 份 `v10` 资产（`kill_show/` 下 `lockin/vfx/turn.ogv`、`shatter_frame/poster/stamp.png`、2-pass `.wav`、`.import/.uid`、`hakimi_killshow_overlay.gd` 与 3 枚 `p5_*.gdshader`）全部归档至 `work/backups/kill_show_v10_proposal/` 备后续继续打磨；
  2. **100% 恢复 `v1.0.2`（`v4.7`）斩杀资产与脚本**：从 `work/backups/kill_show_v4_7/` 恢复全部 30 份原版 `v4.7` 文件（含 gitignored `action.ogv` / `loop.ogv`），并通过 `git checkout HEAD` 逐字节核验 `hakimi_killshow_overlay.gd` 及全部受追踪 `kill_show/` 文件；清理 6 枚 `p5_*.gdshader*` 与 `.godot/imported/` 中的 `v10` 缓存，仅保留 `v1.1.0` 地图角标、篝火 `0.62×/0.63×` 双睡姿与 `1.1.0` 清单版本号；
  3. **公开文案同步**：同步更新 `docs/steam-workshop-description.md` 与 `release/steam_workshop/workshop_item.vdf`，移除 `v10` 四段式与包体瘦身表述，明确 `v1.1.0` 沿用既有 `v1.0.2` 斩杀大片（保持零剧透、零 `U+2726`）；`GeminiSilentIcons.pck` 重新导入打包并通过 `verify_pck.py` 与 `5/5` True PCK-Only 冒烟复验。

---

### D-034：24 种常驻能力特效全语义重塑（废除 5 个重复脚底圆环 + 新增「触媒 / Accelerant」）& 大更新合并发布策略
- **状态**：`IN_PROGRESS — REDO`（`2026-12-15` **初版已遭用户打回**：初版违规用纯色 `draw_colored_polygon` / `draw_polyline` 线条凑合核心特效，与既有 `vfx_hd/` 手绘星夜彩玻精绘零部件画风严重割裂，直接违反 `AGENTS.md` §4 `D-020` 铁律；现全面推翻初版纯代码几何图形，改为严格走 **手绘 `image-generator` 独立透明 RGBA8 `vfx_hd/*.png` 精绘零部件 + GLSL Shader（零 `draw_polygon` 主体图形）**，先出 4 件旗舰零部件打桩并配 Godot 实机 Shader 渲染供用户验收，通过后再补齐其余全部能力）
- **核心决策与落地**：
  1. **合并大更新策略**：暂停零散小版本发布（线上 Steam 创意工坊、GitHub 与本地 `mods/` 继续维持 `v1.0.2`），先完成全部特效重塑验收，再按用户后续拍板的卡面范围推进水彩 × `P-004` 卡面，齐活后一次性发布完整大版本；
  2. **彻底废除 5 个重复脚底换色圆环（全游戏仅保留 `wraith_form` 唯一水平脚底星盘）**：
     - `footwork`（灵动步法 / 敏捷）：实时锚定 `leg_l/r_foot` 骨骼，改为翠青双踝三羽轻风翼 + 螺旋上升气流缎带 + 上升 `^` 箭簇；
     - `abrasive`（磨蚀 / +1 敏捷 +4 荆棘）：移至周身外廓（Zone B），改为光滑曲线荆棘藤弧 + 12 枚炽橙/柠绿朝外锯齿结晶棘刺 + 暖色发光晕；
     - `sneaky`（鬼祟 / 联机队友攻击获格挡）：移至前下侧（`292, -142`），改为暗石板×暖金斜切结晶掩体棱壁 + 探头眨眼异色瞳小猫耳；
     - `shadow_step`（暗影步 / 下回合攻击双倍伤）：改为脚底分层紫黑/霓虹洋红影焰触须 + 双刃尖 `dagger_l/r` 绯红双裂 `×2` 蓄力印记（配深紫衬底）；
     - `dodge_and_roll`（闪躲翻滚 / 下回合获格挡）：移至右前防区（`372, -430`），改为游动虚线冰蓝预约菱盾 + 6 格暖金旋转倒计时弧；
  3. **9 项偏弱/意义不明能力语义重塑**：`noxious_fumes`（加宽深翠紫雾池，严格 `u_alpha_scale ≤ 0.45` + 14 枚上升毒泡）、`corrosive_wave`（酸黄绿×焦橙沸腾前涌波纹 + 酸滴）、`envenom`（实时锚定 `dagger_l/r` 双刃翠绿淬毒 + 滴落摔散液珠）、`accuracy`（实时锚定 `dagger_l/r` 刃尖炽金十字星芒 + 刃缘流光 + 前指瞄准线）、`fan_of_knives`（7 把冰青晶刃 150° 折扇弧 + 扫射扇骨）、`infinite_blades`（左腰 `(-342, -365)` 竖直星蓝空间刀匣裂隙 + `∞` 符文 + 常驻吞吐出鞘晶刃）、`tools_of_the_trade`（右上 `(315, -720)` 亮金 `+` 抽 / 幽紫 `-` 弃循环转轮）、`master_planner`（头顶 `(52, -870)` 高空暗紫金蓝图拱 + 4 枚迷你巧具徽章）、`nightmare`（左上 `(-275, -730)` 猩红幽影爪月蚀茧 `1→3` 裂变幽绿分身牌）；
  4. **新增第 24 种常驻能力 `#24 触媒 / Accelerant`**（`sts2.dll` 实证 `AccelerantPower` → `accelerant_power` / `accelerantpower` / `accelerant` / `catalyst_power` / `catalyst`，零 C# DLL 改动）：右腰前侧 `(362, -270)` 悬浮金框六面晶砂漏毒瓶（呼应原卡），内含翻涌翠绿毒液、顶部周期滴落金液与扩散涟漪，以及随层数提速的金/翠双色 `>>` 反向加速环；
  5. **纯手绘 `vfx_hd/` + 纯 `u_time` GLSL Shader 返工架构（2026-12-15）**：彻底删除初版 `A_EX_MIX` / `B_EX_MIX` / `C_EX_MIX` 与 4 个几何道具绘制函数（`_draw_teardrop` / `_draw_chevron` / `_draw_dashed_poly` / `_draw_hex_badge`），严守 `AGENTS.md` §4 `D-020`（零纯色 `draw_polygon` / `draw_polyline` 主体特效）；在 v2 被指出「扁平 2D 纸带转角消失、发箍意义不明、刀扇飞刀墙、腐蚀波过大、精准缩过头」后，按用户拍板的 4 项方向 + 3 项微调推进至 **`v3`（`2.3-3d-volume-pilot`）**：① **`毒雾` 与 `鬼祟`** 按用户认可保持现状不动；② **`触媒`** 保留腰间 `potion_flask_hip` 玻璃球心锚点与 `1/2/3/4+` 层递进（独立 `flask` 通道、4 枚直数晶粒、双反旋环、色温与毒雾联动火花），整体尺寸与亮度微幅提清晰；③ **`磨蚀`** 保留 `+0.36 rad` 斜向旋转，撤掉扁平 A4 纸带，改为 **`normal_extrude` 法线拉伸 + `u_tube_mode=1` 3D 圆柱明暗古铜绞藤/薄荷脉络细管（带有机起伏，拐角绝不折扁消失）+ 10 枚独立外凸 3D 切面晶刺（`vfx_hd_14c/14d`，重度叠层减半为 5 枚）**；④ **`灵动步法`** 启用 `normal_extrude` + 三段幻彩渐变（冰青 → 薄荷翠 → 星紫/淡金）+ 阵风强弱律动与彩色晶屑/星点；⑤ **`闪躲翻滚`** 撤掉发箍纸带，改为复用零泄漏 `_update_live_clone_group` 的**单道极淡冰蓝垫步轻残影**（`alpha=0.46`、`-0.055 rad` 微倾，与 `残影` 3 道亮粉青明显区分）+ 8 枚细碎微风尘；⑥ **`腐蚀波`** 回调浪高与宽幅至 `v1`/`v2` 之间的贴地翻涌（主浪 `0.92×0.58`）；⑦ **`刀扇` 双端联动**——常驻撤掉飞刀墙，改为在哈基米**手持双匕首**直接叠加 8 枚源自自身 `dagger_l` 的半透明扇形残刃影（`vfx_hd_12b_blade_echo.png`，重度叠层保留内层 4 枚）+ 寒光微星；实机打出 `shiv` 时，`hakimi_cinema_stage_vfx.gd` 检测 `is_aura_active("fan_of_knives")` 自动升级为 **`shiv_fan_aoe`** 柔边渐变新月扇斩 + 6 刃扇形散射横扫全体敌人（零 C# DLL 改动）；⑧ **`精准`** 恢复 `v1` 饱满金色 `vfx_hd_08a` 星芒与 4 枚金晶，将左侧外移至头发外暗区与右侧等高对齐并附极细淡金锐光连回刃尖。*注：因 `gemini-nano-banana-3` 先前连续 2 次 `HTTP 503`，本次新增的 `vfx_hd_14c/14d/12b` 同样由既有自研手绘母版（`vfx_hd_14b` 与只读 `hakimi.png`）经 32 位浮点预乘光学提取制得，零付费 API 调用；并保留 9 项已过审光环（`wraith_form` 唯一脚底星盘）与 6 项 Wave 2 轻量占位（待用户签收 `v3` 后再按同一规范重做 Wave 2）。* `smoke_b3_full_rollout_pck.gd` 与 180 帧 Vulkan 实机压测均 `0` 报错（`27/27` Power、`Adv#2 PASS`、`Sole Floor Ring = 1/1`、`neg_z=0`、`leaked=0`）。
  6. **卡面打桩记录（仍维持「卡面稍后」，待特效签收后推进）**：`2026-12-15` 用户对 `v1_1_pilot_p004_3way_compare.jpg` 反馈——**新版 `致命毒药`（方案 A）**与 **新版 `生存者`** 可采纳；**新版 `打击 v2` 驳回**，主因是原设星晶短匕被画成**巨刃/巨剑**且用户更偏爱中间 RC2 水彩版的清透质感与短匕比例。后续重启卡面须追加硬性武器尺幅检查（短匕刃长约等于 `1.0–1.3×` 前臂，严禁膨胀为阔剑/巨剑）。

---

### P-001：发布范围与免费非商业同人合规边界
- **状态**：`CONFIRMED`
- **最终决定**：**公开发布至 Steam 创意工坊，定位为 100% 免费、非商业同人 Mod**（对标《杀戮尖塔 2》`Claude大小姐（愚者全替换皮肤）`）。
- **已核查的公开设定来源与合规底线**：
  - **原设基准与作者**：B 站创作者 **ZipZipPipe（胖次狐）**《大AI和小AI们》系列 Gemini 娘（B 站主页 `https://space.bilibili.com/4168597`，原版立绘 Pixiv `https://www.pixiv.net/artworks/148186519` P5；公开社区档案仓库：`https://github.com/shuaizenge/ai-girls` 与 `https://github.com/lmy414/ai-chan-sheets`）。
  - **公开授权口径**：据 `shuaizenge/ai-girls/NOTICE.md` 核查，原作者在 B 站《“上万”身家的她们》（`BV1bARXBYEZz`）简介中明确说明图片**开放分享、允许用于再创作**，并在 `2026-09-12` 动态（`opus/1247156596114456581`）强调**形象不可商业化**。
  - **必须严格遵守的 4 条红线**：
    1. **严格免费与非商业化**：绝不以任何形式收费、售卖周边或用于商业宣传；
    2. **显式署名与非官方声明**：在 Steam 创意工坊简介页、仓库 `README.md` 与 Mod 内说明中清晰署名原作者 **ZipZipPipe（胖次狐）** 及来源，并声明**「非 Google、非 Mega Crit 官方，仅为免费同人再创作」**；
    3. **全部资产与代码独立制作**：公开原图与社区三视图仅存放于远程 PC `.gitignore` 忽略的 `work/refs/` 作为视觉基准参照；严禁直接搬运/打包他人原图作为 Mod 资产，更严禁从 `ClaudeFool` 或任何第三方 Mod 复制贴图、骨骼、Shader、代码、音频或视频；外部音效/字体限定自制或 CC0/可商用许可；
    4. **版权方响应机制**：若原作者或权利方提出异议或下架要求，立即配合整改或下架。

---

### P-002：画风、哈基米核心造型、中文称谓与二创自由化设计总纲
- **状态**：`CONFIRMED`（视觉基准已通过 [docs/approved-previews/standing_preview.jpg](docs/approved-previews/standing_preview.jpg) 与 [docs/approved-previews/blade_dance_card_preview.jpg](docs/approved-previews/blade_dance_card_preview.jpg) 本地验收通过）

#### 1. 游戏内中文角色名与文本包（`GeminiSilentText`）
- **游戏内角色名**：**「哈基米」**（完全替换原名「静默猎手」）。
- **Steam 创意工坊展示标题建议**（对标 `Claude大小姐（愚者全替换皮肤） Claude the Saintess - Fool skin`）：
  `哈基米 / Gemini猫娘（静默猎手全替换皮肤） Gemini the Starlit Cat - Silent Skin`
- **文本包风格**：`GeminiSilentText` 在角色简介、选人台词、时间线与事件文本中融入贴合中文互联网口碑的**哈基米 / Gemini 猫娘二创口癖与反差萌吐槽**（元气夸夸、猫系傲娇哈气、健忘天然呆、偶尔破防自责反差）。

#### 2. 主画风规范
- **锁定画风**：**明快清透日系萌系赛璐璐**（忠实还原 ZipZipPipe 原版视觉与全网高人气二创观感）。
- **核心渲染要点**：
  - 纤细深紫红/深褐线稿 + 暖白清透肤色 + 高明度天蓝/淡紫/粉紫/星金幻彩渐变；
  - 在尖塔深蓝紫/哥特暗夜背景中，角色主体必须保持**高明度与清脆轮廓光（Rim Light）**，确保手牌缩略图下一眼就能认出是哈基米，绝不画成暗沉发脏的厚重暗黑风；
  - 线条干净、色块层次清晰，天然适配 Illustrious-XL / Flux 角色 LoRA 118 张批产与 Spine `4.2.43` 拆件抠图。

#### 3. 角色外观唯一真相源（Visual Bible — 忠实还原 ZipZipPipe 原版）
- **发色与发型**：**清透浓郁三层冷暖渐变长卷发**——头顶与内层为**矢车菊蓝紫（Sapphire-Periwinkle `#8C94E0` 带清透亮蓝高光）** → 中段过渡为**薰衣草紫** → 发尾大波浪卷发为**亮玫粉紫**（严禁画成单调全粉、灰暗发闷或丢失三层渐变）+ **双侧小丸子头** + 头顶**右弯呆毛** + 左耳侧**大号金边幻彩四芒星发饰与小星耳坠**。
- **猫耳与猫尾（不可丢失的灵魂锚点）**：头顶一对**毛茸茸浓郁蓝紫渐变真猫耳**（粉色内耳绒毛）+ 身后一条**大蓬松蓝紫→薰衣草紫→粉紫渐变毛绒猫尾**。
- **瞳色与表情**：**右眼亮玫粉/桃红 + 左眼金琥珀色**（粉金异色瞳）；常态灵动小猫嘴微笑（`:3`），Cut-in 与卡面支持丰富情绪差分（自然微笑、认真、惊讶、害羞、鼓腮飞机耳哈气、闭眼轻笑、委屈、抱头破防“我是耻辱”等）。
- **招牌服饰 + 静默要素自然融合**：
  - 完整保留原版招牌穿搭：**深蓝紫金边高领露肩露脐上衣（胸口四芒星镂空）** + **白色紫金边分体大宽袖** + **多层白色荷叶边衬裙** + **蓝金燕尾星纹长飘带（尾端挂四芒星）** + **细金星链腰饰** + **右大腿深色星环腿环** + **左右不对称长袜（右腿纯白泡泡袜带星链与深蓝蝴蝶结；左腿露出黑紫短袜配白堆堆袜）** + **幻彩蓝紫厚底鞋** + 周围可点缀**悬浮金边幻彩四芒星**；
  - 静默猎手武器融合与正面立绘定稿（**已于 2026-12-06 最终锁定**）：**直接沿用 [docs/approved-previews/standing_preview.jpg](docs/approved-previews/standing_preview.jpg) 作为唯一正面立绘定稿母版与 Spine 2D 拆件底图**（不改握姿、不降精细度）——舒展微张实战站姿、**右手抬至胸前反握（刃尖斜指左下外侧）+ 左手垂于身侧正握（刃尖斜指右上外侧）**两把 100% 笔直同模冰蓝星晶短匕，**发光蓝星云圆形毒药瓶固定挂在左腰间金链上**。后续三视图、8 格表情表及全部卡面统一采用 **路线 A（直连 `standing_preview.jpg` 视觉参考管线 + 局部手术精修）** 生产，对齐 `standing_preview.jpg` 与 `blade_dance_card_preview.jpg` 的精细度与内容丰富度（已停用 `GeminiSilent_Hakimi_v2.safetensors`）。

#### 4. 功能优先・四类非居中构图分级与人格化设计总纲（对标 `Claude大小姐`）
- **核心理念（2026-12-05 构图纠偏锁定；2026-12-06 Phase 1 v2 视觉复验升级）**：**卡牌功能辨识度优先于“每张牌都画居中全身角色”**，同时全套 118 张卡面严禁整张画满刺眼纯大红或荧光嫩绿纯色墙。正式确立**「统一深星夜/压暗氛围底 × 局部流派高光特效色相编码」**背景铁律（底层锚定深星夜/暗紫蓝/暗墨青/暗酒红统一宇宙基调，仅借武器光弧、护盾、毒雾、星轨速度线与局部聚光承载流派色彩：攻击=暗夜底+炽红金/冰青锐斩、剧毒=暗墨青底+荧光翠绿、防御=深蓝底+冰蓝金盾、过牌杂技=深蓝紫/深青靛星夜底+亮绿金/粉紫卡轨），并叠加 `docs/color-and-style-spec.md` §5 人体头身比（~5–5.5 头身）与 0.5 秒动作语义硬门禁、实装满血 `1000×760` 详情卡 + `500×380` 2× 图集导出。全量 118 张卡面按功能属性强制分配到以下 **4 类构图范式**：
  1. **Type 1 — 纯道具 / 武器 / 特效微距主导（约 30–35%，无人脸或仅露手指/袖口/猫尾边缘）**：适用于小刀、致命毒药、涂毒、淬毒、铁蒺藜、弹跳药瓶等强功能牌——武器/毒瓶/陷阱本身占画面绝对焦点，实现 0.2 秒手牌缩略图秒认。
  2. **Type 2 — 机制 / 场景主视觉 + 角色局部非对称互动（约 30–35%）**：适用于防御（巨型四芒星盾占 70%、盾后探出飞机耳与警惕半脸）、杂技（满屏旋风星纹手牌为主、边缘倒挂猫尾与手指轻弹）、毒雾（迷雾尖塔为主、暗处亮起粉金异瞳）、残影（重重虚幻光影残迹为主）——功能视觉占绝对主导，角色作为标志性萌点巧设穿插。
  3. **Type 3 — 情绪大特写 / 喜剧分镜 / 破防名场面（约 20%，半身大头特写或情景反差）**：围绕中文互联网哈基米二创人格（“家里有矿/香蕉画笔”、夸夸乐天猫猫、飞机耳傲娇哈气、健忘丢错牌/“我是耻辱”瞬间破防反差萌）放大表情包与戏剧张力。
  4. **Type 4 — 完整人物高光演出（仅限约 15–20% 标志性核心 / 稀有 / 能力牌）**：如刀刃之舞、幽魂形态、千刀万剐、爆发、精准、夜魇等——保留高规格完整角色动作大片，且强制多样化机位（仰视、俯视、侧冲、三分法非对称构图）与多变尖塔场景。

#### 5. Phase 1 首批 10 张高频核心卡面清单与功能优先构图基线
> 约束：全部 4:3 卡面须确保**核心功能主体（或角色面部/动作）位于画面中上部 2/3 防遮挡安全区**，并严格按 Type 1–4 错开景别与主色倾向，彻底避免缩略图“长一样”。

| 序号 | 卡牌名称 | 流派 | 构图类型 | 功能优先构图与哈基米二创融合方向 |
| :---: | :--- | :--- | :---: | :--- |
| 1 | **打击（Strike）** | 基础攻击 | Type 2/4 | 强透视斜冲斩击（三分法非居中），星刃斩弧横贯画面上半区，元气前扑神情锐利灵动。 |
| 2 | **防御（Defend）** | 基础防御 | Type 2 | **巨型立体四芒星晶盾占 70% 主视觉**硬架暗红爪击火星；哈基米缩小躲在盾侧后，只探出压平飞机耳、警惕异色瞳与鼓腮半脸。 |
| 3 | **中和（Neutralize）** | 初始弱化 | Type 2 | 近景反手短匕刃尖精准点碎敌方红紫气场核心（冲击波占主视觉），侧景带出狡黠“不许动哦”猫猫半脸。 |
| 4 | **生存者（Survivor）** | 防御/弃牌 | Type 3 | **表情喜剧反差特写**：光盾弧线挡住外侧攻击的同时，大特写慌张垂耳泪眼哈基米伸手抓不住化成星尘飞走的手牌。 |
| 5 | **小刀（Shiv）** | 衍生飞刃 | Type 1 | **武器速度线极致特写（无全身）**：3–4 枚金柄四芒星晶刃破空直冲前景右方，仅远景角落虚化露出打响指宽袖手与小金色月牙香蕉星光彩蛋。 |
| 6 | **刀刃之舞（Blade Dance）** | 飞刀核心 | Type 4 | 标志性核心卡保留高光人物演出：月夜尖塔大殿旋身起舞，4 枚幻彩四芒星飞刃环绕待发（以 [blade_dance_card_preview.jpg](docs/approved-previews/blade_dance_card_preview.jpg) 为视觉基准）。 |
| 7 | **致命毒药（Deadly Poison）** | 剧毒核心 | Type 1 | **道具/液体微距特写（零人脸）**：斜倾的星云玻璃毒瓶占焦点，倾泻荧光翠绿×蓝紫星尘剧毒涡流淋在斜切星晶短匕上，仅边缘露指尖与袖口。 |
| 8 | **杂技（Acrobatics）** | 弃牌过牌 | Type 2 | **旋风卡牌动势为主**：10+ 张星纹手牌呈 S 形鱼眼漩涡席卷画面（抽入蓝金卡+边缘牌化星尘），右上角斜切入倒挂猫尾、宽袖与轻弹牌面的俏皮半脸。 |
| 9 | **后空翻（Backflip）** | 过牌防御 | Type 2/4 | 大仰角凌空后跃剪影感构图，幻彩厚底鞋轻踏星轨残影拉开身位，防卫微盾与飘飞抽牌轨线占主视觉。 |
| 10 | **残影（After Image）** | 残影/双子 | Type 2/4 | 双子多模态主题代表卡：斜构图多重半透明幻彩星光猫影分身错位拖尾横贯画面，仅前景一角实焦回眸。 |

---

---

### P-003：远程 N 卡 PC 硬件与软件环境摸底
- **状态**：`CONFIRMED`（已于 `2026-12-05` 完成实机探测）
- **硬件与存储**：
  - **GPU**：`NVIDIA GeForce RTX 4070 Ti`（`12,282 MiB` ≈ 12 GB 显存，Compute Capability `8.9`，驱动 `610.88`，CUDA UMD `13.3`）。
    - *注意*：探测时有一项本机后台 PyTorch 训练进程占用 `~9,346 MiB` 显存（剩余 `~2,649 MiB`）；启动 ComfyUI 生图或 LoRA 训练前需先暂停/错峰释放显存，完整 12 GB 显存足以流畅运行 **Illustrious-XL (SDXL)** 推理（~6–8 GB）与 LoRA 训练（bf16 + gradient checkpointing + 8-bit AdamW，~8–10 GB），亦支持量化版 Flux（FP8/NF4）。
  - **CPU / 内存**：`Intel Core i5-13600KF`（14 核 20 线程） / `31.77 GB RAM`。
  - **可用磁盘空间与单盘落位（已确认）**：全 4 阶段工程加 AI 工具、底模与中间素材总计约 **42–55 GB**。经用户确认，**全工程单盘统一建档在 `E:\WorkSpace\GeminiSilent`**（迁移后 `E:` 仍剩余 `185.7 GB`，远超需求且与用户既有工作目录统一；全部大体积工具/权重/缓存均在 `.gitignore` 忽略的 `work/` 内，绝不提交进 Git）。
- **游戏与 Mod 运行环境（已就位）**：
  - **《杀戮尖塔 2》**：已确认安装 **`v0.114.0`**（commit `a7b9a9c0`，`release_info.json` 校验通过），位于 `D:\SteamLibrary\steamapps\common\Slay the Spire 2\`：
    - `SlayTheSpire2.pck`（`2,056.94 MB`）
    - `data_sts2_windows_x86_64\sts2.dll`（`10.20 MB`，同目录含 `GodotSharp.dll` 与 `0Harmony.dll`）
    - `libspine_godot.windows.template_release.x86_64.dll`（`1.37 MB`，确认游戏通过 GDExtension 加载 `spine-godot 4.2`）
  - **BaseLib**：已通过 Steam 创意工坊安装 **`BaseLib v3.4.9`**（满足 `>= 3.4.7`），位于 `D:\SteamLibrary\steamapps\workshop\content\2868840\3737335127\BaseLib\`（含 `BaseLib.dll` / `BaseLib.pck` / `BaseLib.json`）。
- **工程与 AI 工具链状态**：
  - **Python / 包管理**：已安装 `uv` 与托管 Python `3.11.15` / `3.12.13` / `3.13.14`（后续统一使用 `uv` 创建独立 Python `3.12` CUDA `.venv`）。
  - **`.NET 9 SDK`（已就位）**：已通过官方 `dotnet-install.ps1` 安装便携版 **`9.0.321`** 至 `E:\WorkSpace\GeminiSilent\work\tools\dotnet-9\`。
  - **`FFmpeg`（已就位）**：已通过 `winget` 安装 **`Gyan.FFmpeg 9.1`**。
  - **`Godot 4.5.1` + `spine-godot 4.2`（已就位）**：已下载官方 **`Godot_v4.5.1-stable_mono_win64`** 至 `E:\WorkSpace\GeminiSilent\work\tools\godot-4.5.1\`（不影响 Steam 上的 Godot 4.7.2），并利用本机 **VS 2022 Build Tools + `godot-cpp` `4.5`** 成功编出 **`libspine_godot.windows.editor.x86_64.dll`**（`77 MB`，位于 `work/tools/spine-runtimes/spine-godot/bin/windows/`）。
  - **ComfyUI / 主力底模（已实机 A/B 定选）**：已于 `E:\WorkSpace\GeminiSilent\work\ComfyUI` 部署 `ComfyUI` + `PyTorch 2.11.0+cu128`（RTX 4070 Ti 单张 `1152×864` 仅 8.1 秒），经 `WAI-Illustrious v14` (`eps`) vs `NoobAI-XL v-pred 1.0` 实机同题 A/B 对比并经用户确认，正式锁定 **`waiNSFWIllustrious_v140.safetensors`（`eps` 体系，严格 SFW 提示词管线）** 为主力底模；接下来立即基于 `sd-scripts` 训练专属 `GeminiSilent_Hakimi` 角色 LoRA 锁定 100% 原版哈基米造型与配色。
- **视觉参考基线**：已拉取 `shuaizenge/ai-girls`（`characters/gemini/` + `NOTICE.md`）与 `lmy414/ai-chan-sheets`（`参考原图/10_Gemini娘` + `设定图/10_Gemini娘`）共 62 个参考文件至 `.gitignore` 忽略的 `work/refs/`，并已完成与 `docs/approved-previews/` 两张验收图的视觉锚点核对。

---

### P-004：永久强制新规 — 头部偏向视角 × 身体转向姿态 × 情绪微表情强制丰富化宪法（2026-12-13 用户追加）
- **状态**：`CONFIRMED / PERMANENT CONSTITUTION`（同步固化于 `AGENTS.md` §4，自 Batch 07 及此后所有模块卡面/插画/Cut-in 全面强制执行；Batch 06 处置方式待用户明确拍板）
- **用户核心问题定位**：
  - 即便已禁止“看镜头微笑”，既有多批次人物卡仍普遍受制于“为了同时露齐双眼与正面胸衣，机械套用 20°–35° 正面朝屏幕立绘角”的惯性，导致**头部偏向视角过于单一、身体朝向过于集中于面向屏幕前方、微表情仍偏窄**。
- **4 条永久强制约束（Layer 1 导演层 + Layer 3 Gate A / Gate B 双门禁一票否决）**：
  1. **正面朝屏硬性上限 `≤ 25%`**：单批全部出镜人物卡中，传统正面/微侧（`0°–35°` 朝屏）姿态至多占 `≤ 25%`（1–2 张），强制打散为 **≥ 4 种截然不同的头身视角原型**：深侧颜/侧冲（`60°–90°`）、背身/侧背越肩回眸（`back-3/4`，对齐封版背面图）、高机位斜俯拍/压身低头、昂首俯睨/大幅后仰失衡、大幅歪头侧倾（`15°–35° roll`）、极近景半脸/情绪压迫特写。
  2. **3D 真实解剖手性解禁**：彻底废除“一律禁止 `90°` 纯侧脸/背身”的旧机械样板；允许深侧脸与侧背回眸仅自然露出单侧眼睛或耳朵，但可见侧必须严格锁死解剖手性（仅露右脸 = 玫粉红眼 `#D84EA8` + 右耳零发卡零耳坠；仅露左脸 = 暖金琥珀眼 `#E8B242` + 左耳单枚四角星发卡与小星耳坠；背面/侧背严格还原三层渐变卷发背流、大猫尾、燕尾星纹飘带与零走光安全短裤）。
  3. **情绪光谱跨区强制扩容**：严禁全批缩在“微笑/坏笑/微皱眉”窄区间，强制按牌面语义全面拉开情绪张力（冷血缩瞳空洞死寂、狂喜星星眼大欢呼、热血怒喊嘶吼、咬牙暴走哈气、阴险腹黑算计、极度专注咬唇、惊愕冷汗、破防泪目、鼓腮飞机耳、威严冷傲俯睨等），同批 0 重复。
  4. **四维量化矩阵审验**：Layer 1 必须在每批 Spec 顶部给出《头角偏向 × 躯干转向 × 机位 × 情绪四维分布表》；Layer 3 Gate A 审剧本分布、Gate B 横向复核全批成图是否被生图模型“偷偷拉回正面朝屏”，凡拉回趋同即直接 `❌ REJECT`。

---

### P-005：永久强制新规 — 动画大范围动作台 × 远距巨型华丽特效 × 全帧率无关适配 × 持续状态常驻演出宪法（2026-12-13 用户审阅动态内录后确立）
- **状态**：`CONFIRMED / PERMANENT CONSTITUTION`（同步固化于 `AGENTS.md` §4，自 Module B-3 5 卡样片及后续全部动画/特效/大招全面强制执行）
- **5 条永久强制红线（Layer 1 导演层 + Layer 2 制作层 + Layer 3 双门禁一票否决）**：
  1. **扩大动作台空间与可读三段式节拍**：严禁原地小幅度快抽动；核心卡必须具备显著舞台位移（大跨步 `120–240px` / 跃空 `80–160px` / 大后仰 / 滑铲）与完整三段式节拍（前摇蓄力 → 峰值 `0.20s–0.35s` 可读定格/慢放张力 → 舒展收势），高频卡 `1.05s–1.35s`、重型金卡 `1.40s–1.90s`，全网格严格保持 `0` 翻转三角形与 `arm_r_upper ∈ [-28°, +30°]`。
  2. **扩大特效尺寸、抬高施放高度并拉开距离**：彻底消除贴身、过低、局促的小特效；起盾类放大 `1.6×–2.2×`、抬高至胸肩～头顶高度并推离身前 `1.5–2.2` 个身位；毒瓶/毒浪抬高抛掷弧线并向敌阵前方延伸 `2.5–5.5` 个身位；刀雨/爆发/大招结合 Godot 侧高清 Shader/程序化跨屏层实现 `3–6` 个身位远距宏大展开（`0` 图集重排、`0` 放大发糊）。
  3. **全帧率无关驱动**：彻底废除任何 `60fps` 固定帧步长与线性 `minf(1.0, delta * k)`，强制改用精确指数平滑 `1.0 - exp(-k * clampf(delta, 0.0, 0.10))` 与纯秒数时间轴驱动，实测验证 `30fps` / `60fps` / `144fps` 视觉进度、位移与特效速度误差 `< 2%`。
  4. **持续状态常驻特效三层分区（23 卡全覆盖）**：覆盖 15 张永久能力牌 + 8 张回合持续技能牌，通过只读同步 `Creature.Powers`（`"affects_gameplay": false`）实现生效即常驻、失效即优雅消散；按 **Zone A 脚底地阵 / Zone B 身周侧翼（避开面部）/ Zone C 身后高空远景** 三层分区并在 `≥ 4` 层并发时自动柔化亮度，确保 0 遮脸。
  5. **60fps 动态 MP4 必验门禁**：所有动作与特效交付必须附真实 Godot 4.5.1 引擎实录的 60fps 动态内录 MP4（支持 Before vs After 同屏对比）供 Layer 3 审验与用户直接点播确认。

---

### P-006：永久强制新规 — 动画与特效十大核心审美准则 × 三档华丽度分级 × 防返工宪法（2026-12-14 用户签收 `D-021 v2.2` 后正式确立）
- **状态**：`CONFIRMED / PERMANENT CONSTITUTION`（同步固化于 [docs/animation-and-vfx-constitution.md](file:///E:/WorkSpace/GeminiSilent/docs/animation-and-vfx-constitution.md) 与 `AGENTS.md` §4 第 7 款，全面管辖剩余 33 套专属动作、20 套持续状态光环及后续全部动画/VFX 制作）
- **核心立意**：系统提炼五张先锋卡从 `v0 → v2.2` 全部纠偏经验，确立**“其余动画不必每张都极度堆料，但 10 条核心审美与物理准则 100% 不可降格”**的防返工宪法：
  1. **机制意图决定演出边界**：攻击牌才打向敌方；**纯防御 / 产牌 / 过牌 / 蓄力技能牌必须 `enemy_hit_count == 0`**，绝不对零伤害牌硬塞假攻击；毒/减益牌可席卷敌方半场并收束回自身分区。
  2. **动作驱动特效**：Spine 双臂/手腕必须给出清晰肉眼可见的发力引导动作，光效仅落在武器近身短弧或完全独立的敌阵爆发区，严禁从躯干/腹部拉出连体长光带。
  3. **立体角色空间纵深**：背后召唤物与常驻意象服从哈基米 3/4 朝右面对敌人的立体角色坐标系，采用近大远小/大气景深透明度/错位视差呼吸呈现空间层次，严禁正面平面轮盘与平行横条。
  4. **纯 2D 意象彩玻美学（去塑料去 3D 怪物）**：首选纯 2D 扁平无五官炫彩玻璃片拼贴、折光棱镜、星夜极光与全息残影，严禁廉价塑料舞台道具、3D 螺旋翻折立体阴影与突兀写实五官。
  5. **气体/毒雾通透朦胧虚幻**：施放雾浪峰值 Alpha `≤ 0.54`、常驻雾池 `≤ 0.46`，叠加 FBM 柔和雾霭与虚焦微光粒子让敌影清晰隐现，严禁不透明硬边绿贴纸与单线条泼水柱。
  6. **地面法阵纯水平物理**：所有 Zone A 脚下轮盘采用双层父子节点锁死 `parent.rotation = 0.0` 与 `pos_y_drift_max = 0.0`（纵向纹丝不动），仅在水平地面内绕中心自转并允许外圈 `±6%–8%` 呼吸律动。
  7. **大动作舒展可读 × 38 骨二级物理 × 全帧率无关**：三段式舒展节拍 + 动态巅峰定格 + `38/38` 二级物理 + `0` 翻转三角 + 纯 `u_time` Shader 与指数阻尼（30/60/144fps 偏差 `< 2%`）。
  8. **华丽度三档克制分级**：**Tier S**（先锋 5 卡 + 极少数标志金卡，仅 `华丽收场` 独享全屏暗场大招）/ **Tier A**（其余金卡与主力高频卡：复用精品 `vfx_hd/` + 1–2 层克制通透特效）/ **Tier B**（轻量高频与通用路由：极简流畅猫科身法 + 清脆短光弧与星芒）。
  9. **三分区常驻防遮脸 + 多 Buff 自动柔化**：单态或多态叠加严格保持 **`0.0%` 遮脸**，`≥ 4` 层并发自动平滑柔化次要光环亮度。
  10. **零侵入与双门禁闭环**：`"affects_gameplay": false`、0 负 `z_index`、0 `draw_rect`、0 `Viewport.canvas_transform` 改写、0 图集重排、`hurt`/`die` 单帧瞬时熔断、0 节点泄漏；Layer 1 逐卡自检 → Layer 3 Gate A → 沙盒实测与 60fps 内录 → Layer 3 Gate B 全绿后方可入库。

---

## Teamwork 3 后半程新增持久决策（`2026-12-23 ~ 2026-12-24`，交接至 Teamwork 4）

### D-035：Gemini × Codex Dot（Astra Ultra 子代理群）双代理协同架构 — `CONFIRMED (2026-12-23)`
- **Decision**: 确立 **Gemini（Antigravity 总控/审美/原画与音效创作/独立视听质检/GitHub 备份与发版把关）× Codex Dot（纯调度层，永远称呼为 Dot，不直接写代码或跑分析，全程分派无限数量 `>= gpt-6.2-astra ultra` 独立子代理并行完成工程实现、Shader、冷缓存回归与实录）** 协同规范，详见 [docs/workflow/GEMINI_CODEX_DOT_WORKFLOW.md](docs/workflow/GEMINI_CODEX_DOT_WORKFLOW.md)。
- **Rationale**: 结合 Gemini 的多模态审美、原画/音频创作与直觉质检优势，以及 Astra Ultra 多代理在复杂 C#/GDScript/数学网格与严苛自动化冷缓存验证上的工程稳定性。
- **Consequences**: 所有 Dot 产出的工单回执须经 Gemini 亲自 `read_file` 审片并重跑核心编译/测试后，归档至 `docs/workflow/` 并实时推送备份至 GitHub `wip/*` 分支；未经用户显式签收严禁触碰 `origin/main` 或 Steam `mods/`。
- **Alternatives considered**: 单一 Agent 兼任全部骨骼/Shader 工程与视觉创作（在 Teamwork 3 复杂动作与长回归链上返工成本过高）。

### D-036：`WO-001R` BaseLib 清单软依赖与任意加载顺序弹性注册 — `CONFIRMED (2026-12-23)`
- **Decision**: 移除 `godot/GeminiSilent/GeminiSilent.json` 与 `release/steam_workshop/manifest_template.json` 对 `BaseLib` 的硬依赖（`dependencies: []`）；重构 `ModEntry.cs` 与 `BaseLibConfigBridge.cs`，先监听宿主模组就绪通知再扫描已加载态，支持**物理无 BaseLib / BaseLib 先加载 / BaseLib 晚加载**三态安全运行并保留原 `mod_configs/GeminiSilent.cfg` 17 项旧键。
- **Rationale**: 解决 Steam 评论区反馈的“未启用或排查冲突误关 BaseLib 时模组被宿主阻断导致全外观不生效”痛点；只读审计确认宿主 `ModDependency` 无 optional 字段。
- **Consequences**: 缺失 BaseLib 时全外观/骨骼/音效以默认配置照常加载，仅跳过设置页注册；`tests/SettingsUi` 扩至 `140/140 PASS`（回执 [docs/workflow/WO-001R-receipt.md](docs/workflow/WO-001R-receipt.md)）。真机三态回归纳入轨 4 `WO-006`。

### D-037：`WO-002R1–R10` 全部 11 项实时营火互动动画与真实 STS2 场景标定 — `CONFIRMED / USER SIGNED OFF (2026-12-24)`
- **Decision**: 在 `hakimi_rest_site_sprite.gd`、`hakimi_campfire_reaction.gdshader` 与 `b06_camp_*` / `b06_sfx_camp_*` 资产中完成全 11 项实时渲染营火互动（10 套零复用大胆立绘姿势 + 2 套睡姿、多段破壳+翼猫 `HATCH`、三幕作画 `EVOLVE`、动漫漫画特写 `MEND`、双语统一黑魂 3 `BONFIRE LIT` 金字横幅、11 份 44.1kHz 真立体声重制 WAV），并按只读实测的真实 `NRestSiteRoom` 坐标系（`0.380003×` 实机倍率）落地接地 `ReactionStage` 缩放（站姿 `1.345×` 对齐原版静默 `264.1px` 标尺、`COOK` `1.40×`、后排 3/4 席 `0.93×` 景深）、高清原生 `44/72px` 世界补偿字号、四席防撞与视口/顶栏钳位、纯 `u_time` 篝火暖光闪烁着色器与落地阴影。
- **Rationale**: 早期独立 `0.82×` 夹具掩盖了实机 `0.38×` 下站姿矮于蜷睡、气泡缩至 `7.2px` 不可读、4 席气泡撞车及缺少洞穴暖光融合的实机硬伤；统一接地舞台缩放兼顾零脚滑（`0.000px` 误差）与 R9 全部精调锚点零回归。
- **Consequences**: 5 套测试 `2,347 / 2,347 PASS`、10 轮×11 动作 `0` 泄漏、51,120 对四席气泡 `0` 重叠、24 段立体声 `L/R ≥ 0.9969`（回执 [docs/workflow/WO-002R10-receipt.md](docs/workflow/WO-002R10-receipt.md)，提交 `309a403`）。已获用户正式签收，作为冻结基线保留。
- **Alternatives considered**: 插入式预渲染播片动画（用户明确要求实时渲染，不走大招式播片路线）；逐项改写内部像素坐标（容易破坏 R9 精调锚点与护头遮罩）。

### D-038：`v1.1.0` 返工主线排期（轨 1→2→3→4）、轨 1 精准返工边界与水彩卡面 `档 D` 全 92 张锁定 — `CONFIRMED (2026-12-24)`
- **Decision**:
  1. 跳过营火临时本地测试包，严格按 **轨 1（常驻能力 VFX `WO-003B`）→ 轨 2（水彩卡面 `WO-004`）→ 轨 3（常规无色卡演出 + 首帧长帧/退出资源债 `WO-005`）→ 轨 4（真机终验与 `v1.1.0` 合并发布 `WO-006`）** 推进；斩杀动画维持 `v4.7` 不替换（沿用 `D-033`）。
  2. 基于 `WO-003A` 对 `v1.0.6` `hakimi_constellation.gd`（5,247 行）全 35 静默状态真实 GPU 实录，**保留 10 项高辨识度精品**，仅精准重塑紫布撞脸 5 项、蚂蚁微粒/叠加消失项与高价值脚底水洼态（先过 [docs/workflow/WO-003A-metaphor-gate.md](docs/workflow/WO-003A-metaphor-gate.md) 意象门），同步执行六模块零回归拆分、清理 `3.34 MB` 零引用死资产（4 PNG + 5 Shader）及补齐 2 项临时 Buff 别名。
  3. 轨 2 水彩卡面范围正式拍板为 **`档 D`（全 92 张活跃卡分批重绘，10–12 张/批）**：复用 `E:\WorkSpace\GeminiSilent` 中已获认可的新版水彩《致命毒药 A》与《生存者》，首张优先返工《打击》（硬锁短匕 `1.0–1.3×` 前臂），全批严守 `P-004` 反正面锁死与冷压水彩去 AI 味规范。
- **Rationale**: `WO-003A` 实拍证明 `v1.0.6` 已实现 `0.00%` 遮脸与 10 项优质绘本风常驻效果，推倒重做得不偿失；用户明确要求统一全 92 张卡面画风消除双画风割裂。
- **Consequences**: Teamwork 4 首步先请用户拍板 `WO-003A-metaphor-gate.md` 后即启动 `WO-003B` 两切片实施；轨 2 需妥善保留 `E:\WorkSpace\GeminiSilent` 的 65 份 WIP 直到已认可水彩《致命毒药》《生存者》提取入库。

### D-039：轨 1 `WO-003B` 正式签收（`4898ab8`）与「鬼祟 (`sneaky`)」后续版本延后清单 — `CONFIRMED / USER SIGNED OFF (2026-12-25)`
- **Decision**:
  1. 轨 1 `WO-003B`（S1 `bfd8d5a` 六模块单向 DAG 拆分 + `3.35 MB` 死资产清理 + 2 项临时 Buff 别名；S2 `15c5391` Option A 重做与 3 相位本体 Shader；R2 `c45b919` 3 张原生比例高清手绘素材 + 10 动作 60Hz 双匕首零丢失底座；R3 `4898ab8` 6 项精准构图与剑脊双步贴合收口）于 `2026-12-25` 获用户正式签收（`其他没问题了`），全 5 组回归 `2,356 / 2,356 PASS`、`.NET 9 Release` `0W/0E`、29 冻结态 174 对逐像素 `0 px` 漂移、实持双刀 `2,082 / 2,082` 零丢失，已备份至 `origin/wip/b06-next @ 4898ab8`（回执归档 `docs/workflow/WO-003B-{S1,S2,R2,R3}-receipt.md`）。
  2. **下一版本待办（用户明确指示）**：用户表示 **`鬼祟 (sneaky)` 仍不太满意，明确要求将其记入下一版本（`v1.1.1+` / post-`v1.1.0`）继续重塑**，当前 `v1.1.0` 保留 R2/R3 暗影灵猫版本并立即转入轨 2（`WO-004` 档 D 全 92 卡冷压水彩重绘）。
- **Rationale**: 其余 34/35 项状态能力、六模块重构、双刃全角度贴合与零遮脸门禁均已彻底过关；将单卡 `sneaky` 进一步概念重构排入下一版本可在不卡死 `v1.1.0` 轨 2/3/4 主线的前提下确保不遗漏。
- **Consequences**: `ROADMAP.md` 与 `HANDOFF.md` 同步登记 `sneaky` 为 post-`v1.1.0` 高优视觉返工项；轨 1 冻结，立刻启动轨 2 `WO-004`（先过 Batch 1 预生成文字构思与 `P-004` 四维矩阵确认门）。

### D-040：轨 2 `WO-004`「一魂六媒」美学宪法、零敌方躯甲红线、手牌 5 类卡框微分化（方案 B）与 Batch 1（12/92）封版 — `CONFIRMED / USER SIGNED OFF (2026-12-25)`
- **Decision**:
  1. **全 92 卡升级为「一魂六媒 · 彩墨绘本画集」**：保持哈基米统一原设与“真人手作画感（去 AI 塑料平涂）”灵魂，按牌义自由调用 6 种传统手作媒材与高对比色域（冷压透水彩、浓墨枯笔朱砂金箔、鎏金钢笔淡彩星图、暗夜童话不透明水粉厚涂、颗粒彩铅色粉撞色手绘本、极光彩玻胶彩），彻底根治统一灰蓝云底造成的同质化。
  2. **新增两条卡面永久构图红线**：① **全 92 卡严禁出现明显的敌方躯体、盔甲或怪物部位**（以此重绘并过审 `poisoned_stab v2`）；② **视觉焦点必须直接聚焦卡牌核心机制本身**，严禁核心元素画小导致实战误判牌意。
  3. **手牌快速辨识辅助拍板为「方案 B · 实战 5 类卡框色相微分化」（排入轨 3 `WO-005` 工程实装，原画 PNG 100% 保持纯净，BaseLib 可一键开关）**：不新增任何凌乱角标图标，仅在保持哈基米星夜框质感的前提下，让卡框流光/边缘按实战 5 类微分化——**攻击（暖绯金/玫红）**、**防御格挡（清透冰钴蓝）**、**剧毒（翡翠幽绿）**、**过牌与通用技能（幻彩紫罗兰）**、**能力（典雅鎏金）**，实现余光 80ms 零负担分组。
  4. **Batch 1（12 / 92 卡）正式签收入库**：`strike_silent`、`defend_silent`、`neutralize`、`survivor`、`deadly_poison`、`shiv`、`blade_dance`、`backflip`、`dagger_throw`、`poisoned_stab`（v2 无敌甲）、`cloak_and_dagger`、`acrobatics` 全部以 32-bit 浮点线性光 Lanczos 无损导出至 `1000×760` HD + `500×380` Atlas（0 `.import` 改动），备份至 `origin/wip/b06-next`。
- **Rationale**: 兼顾 92 张收藏级手作插画的丰富观赏性与高难实战 0.15 秒极速算牌需求；将辅助辨识放在运行时卡框着色而非焊死在原画里，既零噪音又可自由开关。
- **Consequences**: 轨 2 剩余 7 批（Batch 2–8，80 卡）全部强制执行「一魂六媒 + 零敌方部位 + 机制焦点直击 + `P-004` 正面 ≤ 25% + 短匕 `1.0–1.3×` 前臂」；轨 3 `WO-005` 增加「方案 B 实战 5 类星夜卡框着色器与 BaseLib 开关」工程任务。

### D-041：轨 3 `WO-005` 实战 5 类卡框辅助视觉最终拍板 — **方案 B3（克制融合，100% 统一星夜紫底）+ 保留原版 3 类牌匾文字** — `CONFIRMED / USER SIGNED OFF (2026-12-25)`
- **Decision**: 经 Godot 4.5.1 GPU 挂载官方 `SlayTheSpire2.pck` 真实 `card.tscn`（`300×422`）对比实录（`wo004_real_game_hand_fan_compare.png` 与 `wo004_cohesive_frame_options_b1_b2_b3.png`），用户正式否决“整张卡面底色 5 色染色”方案（手牌花花绿绿杂乱），正式锁定 **方案 B3 + 原版 3 类文字** 作为轨 3 `WO-005` 的工程实现规格：
  1. **100% 统一星夜蓝紫卡面底色**：整张卡牌主体框架与说明底板严格维持统一优雅的星夜蓝紫收藏套牌质感，零杂色污染；
  2. **三处同色克制呼应（覆盖实战 5 类：攻击=暖绯玫红 / 格挡=清透冰蓝 / 剧毒=翡翠幽绿 / 通用技能=星夜紫罗兰 / 能力=典雅鎏金）**：
     - 最外圈 `5px` 浮雕边极细微光（约 B1 强度的 60%）；
     - 正中 `TypePlaque` 升级为对应色系深宝石质感底色；
     - `PortraitBorder` 原画下沿 `4px` 细光带（正式 Shader 按贴图 Alpha 轮廓像素级贴合：攻击 V 字斜边 / 技能平直边 / 能力弧形边，零穿帮）；
  3. **保留原版 3 类牌匾文字（`攻击 / 技能 / 能力`）**：零文字覆写、零多语言词条篡改风险，仅靠深宝石牌匾底色与外沿/下沿细光带区分格挡（冰蓝）与剧毒（翠绿）；
  4. **纯视觉可选开关**：在 BaseLib 中提供独立开关，严格保持 `"affects_gameplay": false`。
- **Rationale**: 在不破坏整手星夜套牌高级统一感的前提下，在扇形叠压手牌中仍能凭正中宝石牌匾与 `4px` 原画下沿细光带实现 0.1 秒余光分清攻/防/毒/过牌/能力，且不增任何多余图标与文字复杂度。
- **Consequences**: 轨 3 `WO-005` 派单给 Dot 时严格按 B3 + 原版 3 类文字规格实现，取代此前 `D-040` 中“整卡框变色”的草案实现细节。

### D-042：轨 2 `WO-004` Batch 2（12 卡，累计 `24 / 92`）正式签收入库 — `CONFIRMED / USER SIGNED OFF (2026-12-25)`
- **Decision**: Batch 2 全部 12 张新卡面（`dagger_spray`、`flick_flack`、`leading_strike`、`predator`、`ricochet`、`slice`、`sucker_punch`、`anticipate`、`deflect`、`dodge_and_roll`、`piercing_wail` [按用户建议重绘为可爱「圆头耄耋飞机耳哈气」v2]、`prepared`）获用户正式签收（`approve`），全部以 32-bit 浮点线性光 Lanczos 无损导出至 `1000×760` HD + `500×380` Atlas（`24` 枚 RGB PNG，`0` Alpha，`0` `.import` 改动），并备份至 `origin/wip/b06-next`。
- **Rationale**: 全批达成 `0 / 12` 敌方躯甲、`0%` 正面朝屏、`100%` 手性/5 指/短匕尺幅校验与六大传统媒材丰富色域，`#23 尖啸 v2` 精准融合社区热梗“圆头耄耋飞机耳哈气”大幅提升角色萌点与 0.05 秒辨识度。
- **Consequences**: 轨 2 累计封版 `24 / 92`（Batch 1 + Batch 2），立即进入 Batch 3（`#25–#36`，12 卡）预生成构思确认门。

### D-043：轨 2 `WO-004` 唯一人物水彩标尺（`#34 猛扑`）、`gpt-image-2.6-sunburst` 轻降噪管线与 Batch 3（`36 / 92`）封版 — `CONFIRMED / USER SIGNED OFF (2026-12-25)`
- **Decision**:
  1. **永久锁定唯一人物与水彩墨韵标尺**：以 **`#34 猛扑 (pounce)`**（及微提亮 +10% 的 `#29 回响斩击`）确立为全套 92 卡唯一人物设计、细墨线、手绘冷压水彩与飞白干笔标尺；后续不再摇摆于六种互搏画风，**多样性完全靠各卡独立场景、丰富配色、动态动作与表情实现**；
  2. **接入用户提供的 OpenAI `gpt-image-2.6-sunburst`（硬预算上限 `\$50`，本地仓外 `.openai_local.env` 只读零入库）+ 轻度保边微降噪管线**：原生 `1408×1072`（`quality=high, complexity=high`）生成，并以经 1:1 像素实测标定的 **5×5 轻度保边双边滤波（`sigma_s=1.45, sigma_r=0.078, blend=0.72`）** 仅温和柔化人物皮肤/发丝上的高频 GPT 噪点（100% 保留墨线与水彩纸韵、零失真发糊），随后做 32-bit 浮点线性光 Lanczos 导出；
  3. **取消预生成纯文字确认门**：按用户指示此后直接出图并呈上拼板检阅，提升迭代效率；
  4. **Batch 3（`#25–#36`，累计 `36 / 92`）正式签收入库**，并获用户批准立即将 **Batch 1 + Batch 2** 中此前已入库的 14 张人物卡保留原构图/梗与丰富背景、统一拉齐至 `#34 猛扑` 画风，随后一口气按此标尺画完 **Batch 4–8（余下 56 卡）**。
- **Rationale**: 彻底根治多画风混搭导致的割裂感、道具卡“过华丽 AI 味 vs 过灰哑光脱节”的两极摇摆以及 GPT 原生微噪点；全 92 卡总 API 支出预计低于 \$8（远低于 \$50 上限）。
- **Consequences**: `scratch/style_master_pounce_clean.png` 作为全套剩余批次与 Batch 1+2 人物拉齐的唯一画风母版；每批均公开累计 API 实测费用并实时备份至 `origin/wip/b06-next`。

### D-044：轨 2 `WO-004` 档 D 全 92 / 92 卡（含 2 张 5:7 先古竖卡 + 小刀 Token）重绘与画风统一完工 — `COMPLETED / AWAITING USER SIGN-OFF (2026-12-25)`
- **Decision**:
  1. **完成全部 92 / 92 张活跃静默卡（`91` 张 `SilentCardPool` + `1` 张 `TokenCardPool/shiv`，共计 `184` 枚无损 RGB PNG、`0` 处 `.import` 改动）的统一重绘、6 区手眼左右镜像/五指/短匕尺幅复验与温和微降噪导出**：
     - Batch 1 + Batch 2 既有 14 张人物卡全部保留用户认可构图与热梗（含 `#23 尖啸` 圆头耄耋飞机耳哈气）并统一拉齐至 `#34 猛扑` 人物线稿与冷压水彩标尺（提交 `593ca2a`）；
     - 连续完成 Batch 4（`#37–#48`，提交 `aac371b`）、Batch 5（`#49–#60`，提交 `58ea3da`）、Batch 6（`#61–#71`，提交 `569255c`）、Batch 7（`#72–#82`，提交 `6e8a684`）与收官批 Batch 8（`#83–#92`，含 2 张原生 `1072×1504` → `606×852` HD / `500×702` Atlas 5:7 竖构图先古卡 `#91 压制` 与 `#92 幽魂形态`，顶部预留 `20%–25%` 净空防先古标题栏裁切猫耳与呆毛）；
  2. **全量质量与预算账本**：
     - 全套 `92 / 92` 校验 `0` 缺图、`0` 尺寸/色彩模式偏差、`0` 敌方躯甲部件、`0` 审核阻断；
     - OpenAI `gpt-image-2.6-sunburst` 全程实测总支出 **`\$6.90 / \$50.00`**（预算占比 **`13.8%`**），全部以 `5×5` 温和双边微去噪（`sigma_s=1.45, sigma_r=0.078, blend=0.72`）+ 32-bit 浮点线性光 Lanczos 导出；
  3. **准备进入轨 3 `WO-005`**：待用户终审全 92 张总览画廊并签收轨 2（或指定个别微调卡面）后，立即派单 Dot（`>= gpt-6.2-astra ultra` 子代理群）推进轨 3 `WO-005`（常规无色卡演出、起手长帧/退出债、`B3 + 原版 3 类` 实战卡框辅助着色器 + Steam 创意工坊 3 项高优修复）。
- **Rationale**: 彻底兑现用户要求“统一至 `#34 猛扑` 人物画风、温和去除人物噪点、丰富每卡场景配色与构图意象、全 92 张一口气重绘到位”的终极标准。
- **Consequences**: `origin/wip/b06-next` 已全量备份全 92 卡 184 枚 PNG；严守红线，未经用户显式签收绝不合并 `origin/main` 或写入 Steam `mods/`。

### D-045：轨 2 `WO-004` 终极审美升维与自审封版 — 47 卡（42+5）「大主体突出 × 克制留白 × 解放面部朝向 × 5.6 头身原画比例」全量精修封存 — `CONFIRMED / SEALED (2026-12-26)`
- **Decision**:
  1. **回应用户终审三项一针见血的反馈**：① 消除 Batch 4–8 背景塞满巴洛克雕花与全屏碎光的“过花 AI 味”，但不删成空底；② 彻底打破 81% 人物卡强行扭回同款 3/4 正脸看镜头的固定朝向；③ 严格修正卡牌缩略图下“人物过小不明显”的构图短板，并全面对齐 `standing_preview.jpg` 原画自然修长的 `5.6` 头身比例；
  2. **完成 42 张问题卡（Wave A–D）+ 终审自查揪出的最后 5 张短板卡（`#43 幻影之刃` 深雾高对比、`#44 速行者` 纯右侧颜、`#64 刺杀` 与 `#66 谋杀` 彻底消除撞姿、`#92 幽魂形态` 5:7 先古竖卡升级为大气膝上闭眼升灵特写）共计 47 张全量重绘与逐张 6 区+比例+物理手性复验**（含手术修正 `#76 跟踪` 右耳发夹）：
     - **大主体法则**：默认腰上/膝上特写或满幅斜角动势（主体+核心牌义占画幅 `65%–82%`），在 `250px` 实机手牌尺寸下 0.05 秒一眼识别；
     - **全 92 卡黄金留白量化封版**：全套 92 卡缩略图杂乱度均值 **`11.17`**（精准对齐 `#01 打击 11.15`）、呼吸留白 `Quiet%` 均值 **`39.3%`**、背景/主体比 `Bg/Ctr` **`0.78`**、亮部碎光 `Glitter%` 均值 **`5.9%`**；
     - **朝向与表情彻底解放**：覆盖纯左/右侧颜（严格锁死左金瞳+星夹 / 右粉瞳+光洁耳物理手性）、3/4 背影回眸、低头专注盯武器/棋子/爪印、闭眼微笑鞠躬/冥想/升灵、`><`/`^^` 欢笑、惊慌躲雷与柱后斜眼偷瞄；
  3. **完整校验与总费用**：`92 / 92` 活跃卡（`184 / 184` PNG，`0` `.import` 改动）校验 `0` 报错；全轨 2（首轮 92 卡 + B1-2 14 卡拉齐 + 4 卡标定 + 47 卡精修 + `#76` 手术微修）OpenAI `gpt-image-2.6-sunburst` 总支出 **`\$10.59 / \$50.00`（`21.2%`）**。
- **Rationale**: 将整套 92 卡从“壁纸式过密 AI 华丽风”升维为真正适配《杀戮尖塔 2》250px 手牌可读性、充满角色鲜活演技与呼吸感的收藏级手绘卡池；用户表示比较满意并授权 Gemini 完成最终自审封版。
- **Consequences**: Track 2（`WO-004` 全 92 卡）正式封存并全量备份至 `origin/wip/b06-next`，准备无缝启动 Track 3（`WO-005`，经 Dot 派发 `>= gpt-6.2-astra ultra` 子代理群实施）。

### D-046：轨 2 `WO-004` 终极收官与用户签收 — 极净 2 色精修 + 全 92 卡 `M1` 边缘保护净肤 + 先古卡 `#91 压制` 电影级贴地仰望重构 — `CONFIRMED / USER SIGNED OFF (2026-12-26)`
- **Decision**:
  1. **回应用户四项终极精雕意见**：以用户点名认可的 **`#49 刀刃交响曲`** 为简练标杆、以 **`#88 暗影步`** 为多色元素过载反例，完成全部 **19 张卡** 的解剖、头身比、去撞姿与去杂色重绘（含 `#37` 换耳微修）：
     - **彻底修正躯干/脊柱扭曲**：`#52 逃脱计划`、`#87 毒性爆发`、`#60 本能反应` 全部改为头颈脊柱髋部完全顺畅对齐的自然运动弧线；
     - **彻底修正头身比偏幼**：`#19 突然一拳`、`#36 串刺`、`#79 墨之刃`、`#81 爆发`、`#91 压制` 全部拉回对齐 `standing_preview.jpg` 的自然修长 `5.6` 头身比例；
     - **彻底拆离全部 6 组构图/表情撞车**：`#37 紧勒` vs `#38 触媒`、`#41 无尽刀刃` vs `#49 刀刃交响曲`、`#72 磨蚀` vs `#45 残影`、`#89 融入暗影` vs `#55 消影`、`#53 独门技术` vs `#80 子弹时间`、`#73 谋划专家` vs `#77 计划妥当`；
     - **彻底剥离多色繁杂背景 AI 感**：`#88 暗影步`、`#69 涂毒`、`#79 墨之刃`、`#84 刀刃陷阱`、`#46 弹跳药瓶` 全部收束至极净 2–3 色 + 唯一视觉主焦点；
  2. **全套 92 卡（`184 / 184` PNG）统一升级 `M1` Sobel 边缘保护双边净肤降噪**：经 1:1 面部放大图实测标定（`radius=2, sigma_s=1.8, sigma_r=0.095, edge_thresh=0.12, flat_blend=0.88, edge_blend=0.10`），仅在低梯度肤色/背景平滑区清扫中高频 GPT 噪点，同时 100% 保护睫毛、瞳孔高光与手绘墨线锐利零糊边（获用户实测肯定“人物噪点完全改善，非常好”）；
  3. **高张力回补 11 卡 + 全 92 卡四卷五维深审 5 卡 + 撞姿拆离与柔雅水彩道具 9 卡 + `#91 压制` 先古神话电影级非对称重构（方案 F v2）**：依次修正 `#19` 双拳错位并补强 11 张高张力动作卡；修复 `#64/#26/#30/#61/#83` 最后 5 处脊柱/比例/背景细微瑕疵；彻底拆离全部 3 组撞姿（`#45 残影` / `#72 磨蚀` / `#82 腐蚀波`）并将 6 张道具卡（`#50/#75/#46/#02/#38/#17`）重构为对标 `#24 早有准备` 的柔雅手绘水彩质感；最后按用户对先古神话进化卡 `#91 压制 (Suppress)` 的高帅要求与反正面站桩定式指正，选定 **方案 F（贴地仰望·侧倚执裁，地坑左下仰拍右上侧倚冷眸俯视 + 局部精修右腿星环袜圈/蝴蝶结与左腿紫短袜完全对齐原设）** 导出入库（`HD b5aaac651b48b8d4` / `AT 969954a8e73a9695`，`FlatN = 0.99`），正式获用户签收并进入轨 3 `WO-005`；
  4. **终版全 92 卡实测指标与费用账本**：`92 / 92` 活跃卡（`184 / 184` PNG、`0` `.import` 改动、`0` 报错），全套均值 `Score 9.96 / Quiet 46.4% / Bg/Ctr 0.76 / Glit 5.7%`，1:1 平滑区噪点极净（`M1` 后中位 `FlatN = 1.34`，全 92 卡最大值仅 `2.29`）；全轨 2 OpenAI `gpt-image-2.6-sunburst` 累计实测总支出 **`\$15.01 / \$50.00`（`30.0%`）**。
- **Rationale**: 从解剖自然度、头身比一致性、卡间零撞姿、电影级偏轴机位、极简 2–3 色高级感与 1:1 丝滑净肤六个维度彻底抹平 AI 味，达到收藏级画集水准并正式获用户签收。
- **Consequences**: 轨 2（`WO-004`）全 92 卡正式封存并推送备份至 `origin/wip/b06-next`；立即启动轨 3（`WO-005`），通过 Dot 调度 `>= gpt-6.2-astra ultra` 子代理群实施。
