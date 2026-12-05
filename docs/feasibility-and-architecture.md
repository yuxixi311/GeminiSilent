# GeminiSilent（静默猎手 × 哈基米 / Gemini 娘）可行性评估、工作流与架构设计 v2

> **Gate 状态**：`GO — Ready for Phase 0/1 Execution on Remote NVIDIA PC`（`D-001 ~ D-005` 及 `P-001`、`P-002` 已全部 `CONFIRMED`；远程 PC 完成 `P-003` 环境摸底并回写 `DECISIONS.md` 后，立即启动 Phase 1 MVP）  
> **实测依据**：基于《杀戮尖塔 2》`v0.114.0`（`SlayTheSpire2.pck`）与 `Claude大小姐（愚者皮肤）`（Workshop `3841341540`）实测逆向统计，并已完成 ZipZipPipe 原版公开 Gemini 娘设定与视觉预览对齐。

---

## 1. 可行性总评

| 维度 | 评估结论 | 核心依据 |
| :--- | :--- | :--- |
| **技术可行性** | **100% 可行** | STS2 `v0.114.0` 为 Godot `4.5.1` + .NET 9 + Spine `4.2.43` + `BaseLib`。四包 `.pck` 覆盖 + C# Harmony + GDScript/Shader 演出链路完全透明。 |
| **工程与骨骼自动化** | **高可控（AI 主导）** | C# 模组框架、GDScript 演出子系统、GLSL Shader、Python 程序化 Spine `4.2.43` 骨骼与动画生成器（含猫耳/猫尾/宽袖/长发飘动层级）、自动切图打包脚本均由 AI 主导构建与测试。 |
| **美术规模与一致性** | **高可控（LoRA + 清透赛璐璐）** | 静默猎手共 **118 张专属卡面**（比愚者 90 张多 31%）。已锁定**忠实还原 ZipZipPipe 原版「四角星猫耳」Gemini 娘 × 明快清透日系赛璐璐画风**，采用 **远程 N 卡 PC 本地 ComfyUI + Illustrious-XL / Flux + 专属角色 LoRA + ControlNet + 批量色温统一** 解决“118 张卡不换脸”的核心痛点。 |
| **合规边界** | **免费非商业同人合规** | 定位 Steam 创意工坊免费非商业同人 Mod：遵循原作者 **ZipZipPipe（胖次狐）** 公开允许非商业再创作原则并显式署名、标注非 Google/Mega Crit 官方；全部 Mod 卡面/立绘/骨骼/代码独立制作，严禁复制 `ClaudeFool` 任何代码或素材，严禁提交 Mega Crit 版权文件。 |

---

## 2. 实测资产清单：`ClaudeFool`（愚者）vs `GeminiSilent`（静默猎手 × 哈基米）

| 模块 | `ClaudeFool` 实测体量 | `GeminiSilent`（静默猎手 × 哈基米）目标体量 |
| :--- | :--- | :--- |
| **核心战斗骨骼** | 1 套 `fool.skel`（Spine `4.2.43`，6.46 MB，4096×2063 拆件图集） | 1 套程序化分层 `silent.skel`（Spine `4.2.43`，含毛绒猫耳/猫尾/宽袖/呆毛与星刃层，替换 `scenes/creature_visuals/silent.tscn`） |
| **选人 / 篝火 / 商店** | 3 套轻骨骼（`claude_select`、`shop`、`rest_site`） | 3 套（`char_select_bg_silent.tscn`、`restsite_silent`、`silent_merchant.tscn`） |
| **卡面插画** | 90 张 + Token/古物 | **118 张**（`images/packed/card_portraits/silent/`）+ 衍生牌小刀 `Shiv` 等 |
| **单卡动作与演出** | 89 个 `card/*` + 4 张特效图集 | **12–16 组通用 Spine 动作原型** + Godot Shader/精灵图集参数化覆盖全部 118 张牌（融入哈基米社区二创人格与静默打牌体感） |
| **角色机制专属 VFX** | 旋律王冠 + 扎穿圣光箭 + 牌尾拖尾 | 实测 **12 个**静默场景：`vfx_shiv_throw`、`vfx_dagger_throw`、`vfx_dagger_spray*`、`vfx_poison_skull/impact`、`card_trail_silent`、`silent_energy_vfx_back/front` |
| **悬停表情特写（Cut-in）** | 16 种表情 + 装饰图标 | 12–16 种猫娘反差表情（微笑、认真、惊讶、害羞、鼓腮飞机耳哈气、委屈、抱头破防“我是耻辱”等） |
| **处决大招（Kill Show）** | 2 套 `.ogv` 视频 + `.wav` 音频 | 1–2 套（「星轨猫影斩杀」「幻彩双子星爆」`.ogv` + `.wav`） |
| **UI / 图标 / 遗物** | 5 层能量球 + 头像 + 联机手势×4 + 10 遗物（含描边） | 多层蓝紫粉幻彩星辉能量球 + 选人/顶栏头像 + 联机手势×4 + 静默全部专属遗物（含描边） |
| **音效与文本** | 21 条 `.wav` + 简中文本包 | 15–20 条 `.wav` + 简中文本包（角色名替换「哈基米」，事件/时间线融入二创口癖与反差吐槽） |

---

## 3. 四包解耦架构

```mermaid
flowchart TB
    subgraph Core["1. GeminiSilent (DLL + PCK)"]
        DLL["GeminiSilent.dll (.NET 9 + Harmony + BaseLib)"]
        Rig["Python 生成 Spine 4.2.43 骨骼 & 场景"]
        Dir["GDScript 演出: director / fx / act / hit / cutin / kill"]
        VFX["蓝紫幻彩卡框 Shader / 12 个飞刀与毒雾 VFX / 能量球 / SFX"]
        DLL <--> Dir
        Dir --> Rig
        Dir --> VFX
    end

    subgraph Cards["2. GeminiSilentCards (PCK)"]
        CP["118+ 张静默卡面 (.ctex / .tpsheet)"]
    end

    subgraph Icons["3. GeminiSilentIcons (PCK)"]
        IC["静默遗物图标 + 能量图标 + 处决大招 .ogv/.wav"]
    end

    subgraph Text["4. GeminiSilentText (PCK)"]
        TX["简体中文「哈基米」角色与时间线二创文案"]
    end

    STS2["Slay the Spire 2 v0.114.0 (Godot 4.5.1)"]
    Core --> STS2
    Cards --> STS2
    Icons --> STS2
    Text --> STS2
```

---

## 4. 工具链与生产工作流（远程 N 卡 PC 为主力）

### 4.1 视觉基准对齐、LoRA 训练与 118 张卡面一致性管线（远程 N 卡 PC）
1. **公开视觉参考对齐（仅存本地 `work/refs/`，绝不提交进 Git）**：
   - 参考本地已验收预览图 [docs/approved-previews/standing_preview.jpg](approved-previews/standing_preview.jpg) 与 [docs/approved-previews/blade_dance_card_preview.jpg](approved-previews/blade_dance_card_preview.jpg)；
   - 拉取公开社区档案（`https://github.com/shuaizenge/ai-girls` 与 `https://github.com/lmy414/ai-chan-sheets` 中的 Gemini 娘目录）到 `work/refs/` 核对原版服饰结构、三视图比例、粉金异瞳与 8 种表情基准。
2. **独立生成训练集与专属角色 LoRA**：
   - 基于上述视觉规范，在 ComfyUI（Illustrious-XL / Flux）中独立生成并精修 15–25 张多角度、多表情、多动作的「哈基米 × 静默」明快清透日系赛璐璐样本图（确保不直接搬运打包第三方原图），用 **Kohya_ss / ai-toolkit** 训练专属 `GeminiSilent_Hakimi` 角色 LoRA。
3. **人格驱动的 118 张卡面分批生成**：
   - 按静默四大流派（小刀飞刃、剧毒、弃牌过牌、诡计防御）分 4 批，围绕**中文网络 Gemini 评价/二创人格 × 静默实战体感**自由构图，配合 **ControlNet（OpenPose/Depth/Lineart）** 控制中上部 2/3 防遮挡安全区，再用 **Python (`Pillow`/`numpy`)** 统一清透色温、轮廓光、尺寸与 `.tpsheet` 打包，关键 RARE/核心卡由 **CSP/PS/Krita** 人工微调细节。

### 4.2 AI 主导的 Spine `4.2.43` 程序化骨骼与动作管线
1. **分层拆件资产**：生成/精修透明底分层部件（Phase 1 先拆 18–25 个核心部件跑通，重点覆盖猫耳、呆毛、双丸子头、长发前后层、大宽袖、毛绒猫尾、星刃；Phase 2 细化到 60–80 层含多手型/多表情/飞机耳/燕尾飘带/`+refl` 反射层），Python 自动打包为 `silent.png` + `silent.atlas`（`4096×2048` 级）。
2. **Python 程序化 Spine `4.2.43` 构建器**：
   - 以声明式 Python 骨架定义（骨骼层级、长度、挂槽、附件偏移、Mesh 网格权重）+ 数学曲线动画模板（呼吸正弦波、猫耳轻颤、猫尾摆动、挥刃加速/缓冲贝塞尔、长发与宽袖延迟跟随二级运动）直接编译输出 STS2 原生兼容的 Spine `4.2.43` `.skel` / `.json`。
   - **12–16 组通用动作原型**覆盖全部 118 张静默牌，动作气质贴合哈基米灵动猫娘与破防/傲娇反差人格，避免手 K 118 套骨骼动画。
   - 如后期希望进一步提升细节，生成的标准 Spine JSON 也可直接用 Spine 4.2 编辑器打开微调。

### 4.3 特效、处决动画、音效与 Godot 打包
- **实时 VFX**：Godot `4.5.1` 原生 GLSL Shader + `GPUParticles2D` + 精灵图集（小刀→金边幻彩四芒星晶刃、毒→蓝紫星云蚀雾带微青绿高光、残影→双子星光猫影分身）。
- **处决大招（Phase 4）**：远程 N 卡 PC 本地视频模型（Wan / CogVideo / Seedance API）或 Blender/AE 合成 → **FFmpeg** 转码 Ogg Theora `.ogv` + `.wav`。
- **音效（Phase 4）**：CC0 音效库 + Audacity / AI SFX 制作 15–20 条 `.wav`（清脆星晶飞刃、星云气泡毒雾、轻快猫系音效点缀）。
- **程序与打包**：.NET 9 SDK 编译 `GeminiSilent.dll` + **Godot `4.5.1`（`spine-godot 4.2` 扩展）** 导出四包 PCK v3 + Python 自动化冒烟与双端（PC / Steam Deck）部署脚本。

---

## 5. 四阶段垂直切片路线图

1. **Phase 1 — 视觉定稿 & 可玩 MVP 切片（1–2 周）**
   - 交付：专属 `GeminiSilent_Hakimi` LoRA 与定稿三视图、四包工程与 `GeminiSilent.dll` 骨架、蓝紫幻彩星夜卡框 Shader、18–25 件程序化 Spine `4.2.43` 基础骨骼（5 组核心动作，含猫耳猫尾宽袖动态）、10 张静默高频核心卡面（打击/防御/中和/生存者/小刀/刀刃之舞/致命毒药/杂技/后空翻/残影）。
   - 验收：PC & Steam Deck 进游戏选「哈基米」0 报错、BaseLib 设置可开关回退原版、联机不报错、视觉一眼认出是全网 Gemini 猫娘。
2. **Phase 2 — 完整 60–80 层骨骼 & 非战斗全场景（2–3 周）**
   - 交付：细拆件 + 网格飘动 Spine `4.2.43` 完整骨骼（12–16 动作原型）、选人背景、篝火、商店、多层蓝紫粉幻彩能量球、顶栏图标、联机手势×4。
3. **Phase 3 — 118 张全卡面 + 表情 Cut-in + 遗物与中文文本（2–4 周）**
   - 交付：LoRA 批产并精修 118 张卡面与衍生牌、12–16 种猫系反差悬停表情特写、静默专属遗物图标+描边、简中「哈基米」二创文本包。
4. **Phase 4 — 高燃演出、机制 VFX、处决大招与双端调优（2–4 周）**
   - 交付：12 个飞刀/毒雾/拖尾 VFX 重做、全卡分类专属演出图集、1–2 套处决大招 `.ogv`、15–20 条 `.wav` 音效、3 档画质预设与 Steam Deck 帧率压测。
