# `WO-003A`｜轨 1（常驻能力 VFX 返工）补全审计 & 视觉意象确认门

> **基线**：`wip/b06-next` @ `309a403`（`2026-12-24`）。本文件与 [WO-003A-audit.md](WO-003A-audit.md)（Dot 独立 GPU 35 能力单开/6 组多态叠压实录与 `hakimi_constellation.gd` 5,247 行六模块拆解蓝图）配对使用，作为 **Teamwork 5 启动 `WO-003B` 前的唯一前置确认门**。  
> **本地审片图路径**（gitignored）：`work/dispatch/captures/wo003a_silent_powers_p1.png`、`wo003a_silent_powers_p2.png`、`wo003a_multibuff_combos.png`。

---

## 1. Gemini 只读补全审计（补齐 Dot 真值组因服务重启未完部分）

### 1.1 `sts2.dll` 静默/玩家常驻能力映射缺口（只读元数据核查）
- `sts2.dll` 共检出 `337` 个 `*Power` 符号；`hakimi_cinema_auras.gd`（34 `IDS` + `bullet_time` 变体 + 29 `CHARMS`）已直接匹配 **`61` 项核心玩家状态**。
- 仅查出 **2 项玩家侧临时 Buff 别名缺口**（其余候选项如 `PoisonPower`/`StranglePower`/`PiercingWailPower` 为敌方减益或其他职业能力）：
  - `TemporaryDexterityPower` → 映射别名至 `footwork`
  - `TemporaryThornsPower` → 映射别名至 `abrasive`

### 1.2 零引用废弃资产清单（已验证 `prod=False` 且 `test=False`，可于 `WO-003B` 安全清理）
- **4 张零引用 `vfx_hd/` PNG（合计 `3.34 MB`）**：
  - `godot/GeminiSilent/gemini_silent/vfx_hd/hakimi_celestial_accessories.png`（`2,558,803 B`）
  - `godot/GeminiSilent/gemini_silent/vfx_hd/vfx_hd_15_sneaky_barricade.png`（`425,136 B`）
  - `godot/GeminiSilent/gemini_silent/vfx_hd/vfx_hd_14_abrasive_thorn_arc.png`（`309,377 B`）
  - `godot/GeminiSilent/gemini_silent/vfx_hd/vfx_hd_14d_crystal_thorn_b.png`（`42,984 B`）
- **5 份零引用 `.gdshader`（合计 `14.8 KB`，含 `.uid`）**：
  - `hakimi_celestial.gdshader`、`vfx_glass_serpent_2d.gdshader`、`vfx_ribbon_25d.gdshader`、`vfx_wraith_outer_ring.gdshader`、`vfx_wraith_prism_clone.gdshader`。

---

## 2. 35 项真实 GPU 实录分类结论

- **直接保留的 10 项精品（延续 `v1.0.6` 绘本星夜风，12 态并发 `0.00%` 遮脸、零白曝）**：
  `serpent_form`（群蛇形态）、`noxious_fumes`（毒雾）、`tools_of_the_trade`（星光纸船）、`well_laid_plans`（星图古籍）、`nightmare`（梦魇猫影）、`bullet_time`（复古沙漏）、`afterimage`（双星流光披帛）、`footwork`（极光风尾+步迹）、`phantom_blades`（腰后蓝粉双刃）、`tracking`（弯月星幕）。
- **需精准返工的 3 类缺陷**：
  - **组 A（紫布撞脸 5 项）**：`wraith_form`、`abrasive`、`sneaky`、`speedster`、`master_planner` 遮字后全像同一张大紫山川布（`master_planner` 撤除 cosine `-0.1046`、`wraith_form` `-0.0417`）。
  - **组 B（蚂蚁微粒 / 叠加即消失）**：`anticipate`（3 态撤除仅 `26 px` 近乎隐形）、`burst`（`945 px` 刀尖小白点）、`fan_of_knives`（`837 px`）/`infinite_blades`（`1,001 px`）/`accuracy`（`1,020 px`）、`accelerant`（`1,287 px`）/`corrosive_wave`（`1,177 px`）/`envenom`（`1,236 px`）；另 4 项轻量回合提示（`no_draw` / `draw_cards_next_turn` / `free_skill` / `energy_next_turn`）仅温和提清晰度。
  - **组 C（脚底同款紫水洼高价值态）**：`intangible`（无实体）、`shadowmeld`（融入暗影）、`double_damage`（双倍伤害）。

---

## 3. 待用户拍板的「视觉意象确认门」（回复“全选推荐 A”或单挑改项即可开工 `WO-003B`）

| 编号 | 状态名 | 推荐方案 A（绘本星夜统一感 · 默认推荐） | 备选方案 B |
| :--- | :--- | :--- | :--- |
| **A1** | **`幽魂形态` (`wraith_form`)** | 撤掉通用紫布，改为**本体轻度幽蓝半透明灵化 + 脚下唯一水平淡银青月轮星盘 + 幽冥冷火轻烟** | 撤掉通用紫布，身后展开**半透明星界幽影羽翼/纱幕 + 眼眸冷蓝微光** |
| **A2** | **`磨蚀 / 荆棘` (`abrasive`)** | 撤掉通用紫布，改为**2.5D 倾斜纵深环绕的暗金星晶荆棘枝条**（前暗后亮立体厚度，无对称游泳圈） | 脚前/身侧竖起**三簇错落低伏的紫金晶刺簇** |
| **A3** | **`鬼祟` (`sneaky`)** | 撤掉通用紫布，改为**身侧暗影帷幕探出的狡黠微光异色猫眼 + 晃动暗影猫尾剪影** | 脚下影子延伸出**鬼祟探头的暗影小猫剪影** |
| **A4** | **`速行者` (`speedster`)** | 撤掉通用紫布，改为**身侧向后拉出的三道流光青紫残影速度丝带 + 脚跟跃动星尘尾流** | 身后浮现**一帧微淡疾冲残影剪影 + 疾风尾迹** |
| **A5** | **`谋划专家` (`master_planner`)** | 撤掉通用紫布，改为**身侧悬浮的金色星轨怀表/罗盘虚影 + 环绕微光星线**（与古籍彻底区分） | 身后展开**半透明淡金星图网格卷轴** |
| **B1** | **`爆发` (`burst`)** | 左右肩外侧亮起**共振脉动双子星芒蓄能环 + 细金能量弧连双刃** | 匕首周围浮现**半透明重影双刃** |
| **B2** | **`刀扇` / `无尽刀刃` / `精准`** | **刀扇**：主手外侧 3 枚错位扇形冰晶飞刃残影；**无尽刀刃**：左后上方袖珍星夜虚空裂隙持续凝刃；**精准**：主手右刃刃尖暗区锐利金色十字星芒（避左发防白曝） | **刀扇**：腰际折扇光影；**无尽刀刃**：放大腰侧流光双刀鞘；**精准**：双刃镀凝练金线刃锋 |
| **B3** | **`触媒` / `腐蚀波` / `涂毒`** | **触媒**：放大腰侧炼金毒瓶 + 升腾紫绿气泡；**腐蚀波**：脚前贴地低矮深翡翠酸液涟漪（不冲浪）；**涂毒**：双刃缠绕翠绿毒液滴落流光 | 维持小巧挂件体量，提亮饱和度 `1.6×` |
| **B4** | **`预判` (`anticipate`)** | 身前斜立**半透明冰青星晶棱镜微盾虚影 + 脚下星纹印** | 脚前清晰**青金弧形预判步线光带** |
| **C1** | **`无实体` / `融入暗影` / `双倍伤害`** | **无实体**：冰白星纱半透明相位 + 轻微重影；**融入暗影**：深靛紫暗影潜行纱 + 亮异色瞳保留；**双倍伤害**：双刃炽热绯金双倍共鸣光晕 | 仅加深差异色相，维持现有脚下水岸风格 |

---

## 4. `WO-003B` 两切片执行约定
1. **切片 1（纯净零像素回归架构拆分 + 瘦身）**：严格按 [WO-003A-audit.md](WO-003A-audit.md) §3 六模块单向 DAG 拆分 `hakimi_constellation.gd`（保留门面与 `tests/StatusEffects/test_status_effects.py` 硬契约）、删除 4 张死 PNG + 5 份死 Shader、补齐 2 项临时 Buff 别名，A/B 冻结像素对齐后提交备份。
2. **切片 2（审定视觉返工）**：按用户拍板方案由 Gemini 制作所需手绘 `vfx_hd/` 零部件，派发 Dot（`gpt-6.2-astra / ultra`）实施 2.5D/3D 演出、渲染 35 项+6 组多态 60fps 实录（保持 `0.00%` 遮脸与无白曝）、通过全套 5 组回归测试后交用户验收并备份 GitHub。
