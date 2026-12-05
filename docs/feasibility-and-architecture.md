# GeminiSilent（静默猎手 × Gemini 娘）可行性评估、工作流与架构设计 v1

> **Gate 状态**：`HOLD - Continue discovery`（核心技术与算力路线已确定：`D-001 ~ D-005`；待在本地新对话敲定 `P-001` 发布范围与 `P-002` 造型画风后，立即交付远程 N 卡 PC 启动 Phase 1 MVP）  
> **实测依据**：基于《杀戮尖塔 2》`v0.114.0`（`SlayTheSpire2.pck`）与 `Claude大小姐（愚者皮肤）`（Workshop `3841341540`）实测逆向统计。

---

## 1. 可行性总评

| 维度 | 评估结论 | 核心依据 |
| :--- | :--- | :--- |
| **技术可行性** | **100% 可行** | STS2 `v0.114.0` 为 Godot `4.5.1` + .NET 9 + Spine `4.2.43` + `BaseLib`。四包 `.pck` 覆盖 + C# Harmony + GDScript/Shader 演出链路完全透明。 |
| **工程与骨骼自动化** | **高可控（AI 主导）** | C# 模组框架、GDScript 演出子系统、GLSL Shader、Python 程序化 Spine `4.2.43` 骨骼与动画生成器、自动切图打包脚本均由 AI 主导构建与测试。 |
| **美术规模与一致性** | **高挑战，但已选定最优解法** | 静默猎手共 **118 张专属卡面**（比愚者 90 张多 31%）。采用 **远程 N 卡 PC 本地 ComfyUI + Flux/Illustrious-XL + 专属角色 LoRA + ControlNet + 批量色温统一** 解决“118 张卡不换脸”的核心痛点。 |
| **合规边界** | **严格原创** | 禁止复用 `ClaudeFool` 任何代码或素材；禁止提交任何 Mega Crit 版权文件。 |

---

## 2. 实测资产清单：`ClaudeFool`（愚者）vs `GeminiSilent`（静默猎手）

| 模块 | `ClaudeFool` 实测体量 | `GeminiSilent`（静默猎手）目标体量 |
| :--- | :--- | :--- |
| **核心战斗骨骼** | 1 套 `fool.skel`（Spine `4.2.43`，6.46 MB，4096×2063 拆件图集） | 1 套程序化分层 `silent.skel`（Spine `4.2.43`，替换 `scenes/creature_visuals/silent.tscn`） |
| **选人 / 篝火 / 商店** | 3 套轻骨骼（`claude_select`、`shop`、`rest_site`） | 3 套（`char_select_bg_silent.tscn`、`restsite_silent`、`silent_merchant.tscn`） |
| **卡面插画** | 90 张 + Token/古物 | **118 张**（`images/packed/card_portraits/silent/`）+ 衍生牌小刀 `Shiv` 等 |
| **单卡动作与演出** | 89 个 `card/*` + 4 张特效图集 | **12–16 组通用 Spine 动作原型** + Godot Shader/精灵图集参数化覆盖全部 118 张牌 |
| **角色机制专属 VFX** | 旋律王冠 + 扎穿圣光箭 + 牌尾拖尾 | 实测 **12 个**静默场景：`vfx_shiv_throw`、`vfx_dagger_throw`、`vfx_dagger_spray*`、`vfx_poison_skull/impact`、`card_trail_silent`、`silent_energy_vfx_back/front` |
| **悬停表情特写（Cut-in）** | 16 种表情 + 装饰图标 | 12–16 种差分表情（同一高精度半身底图 + 眉眼嘴差分） |
| **处决大招（Kill Show）** | 2 套 `.ogv` 视频 + `.wav` 音频 | 1–2 套（「星轨斩杀」「双子星爆」`.ogv` + `.wav`） |
| **UI / 图标 / 遗物** | 5 层能量球 + 头像 + 联机手势×4 + 10 遗物（含描边） | 多层蓝紫星辉能量球 + 选人/顶栏头像 + 联机手势×4 + 静默全部专属遗物（含描边） |
| **音效与文本** | 21 条 `.wav` + 简中文本包 | 15–20 条 `.wav` + 简中文本包 |

---

## 3. 四包解耦架构

```mermaid
flowchart TB
    subgraph Core["1. GeminiSilent (DLL + PCK)"]
        DLL["GeminiSilent.dll (.NET 9 + Harmony + BaseLib)"]
        Rig["Python 生成 Spine 4.2.43 骨骼 & 场景"]
        Dir["GDScript 演出: director / fx / act / hit / cutin / kill"]
        VFX["蓝紫卡框 Shader / 12 个飞刀与毒雾 VFX / 能量球 / SFX"]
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
        TX["简体中文角色与时间线文案"]
    end

    STS2["Slay the Spire 2 v0.114.0 (Godot 4.5.1)"]
    Core --> STS2
    Cards --> STS2
    Icons --> STS2
    Text --> STS2
```

---

## 4. 工具链与生产工作流（远程 N 卡 PC 为主力）

### 4.1 绘图与 118 张卡面一致性管线（远程 N 卡 PC）
1. **标准人设三视图 & 16 表情表**：用 ComfyUI（Flux / Illustrious-XL）或 Gemini 图像模型生成多候选，人工敲定 1 套唯一真相源（发色渐变、四芒星发饰、瞳色、刺客星纱服装、双子星晶刃）。
2. **专属角色 LoRA 训练**：准备 15–25 张多角度/多表情/多动作高质量精修图，在远程 N 卡 PC 用 **Kohya_ss / ai-toolkit** 训练专属 `GeminiSilent` 角色 LoRA。
3. **118 张卡面分批生成**：按静默四大流派（小刀飞刃、剧毒、弃牌过牌、诡计防御）分 4 批，配合 **ControlNet（OpenPose/Depth/Lineart）** 控制构图与防遮挡安全区，再用 **Python (`Pillow`/`numpy`)** 统一色调、暗角、尺寸与 `.tpsheet` 打包，关键 RARE/核心卡由 **CSP/PS/Krita** 人工微调细节。

### 4.2 AI 主导的 Spine `4.2.43` 程序化骨骼与动作管线
1. **分层拆件资产**：生成/精修透明底分层部件（Phase 1 先拆 18–25 个核心部件跑通，Phase 2 细化到 60–80 层含双马尾/披风/多手型/多表情/星刃/`+refl` 反射层），Python 自动打包为 `silent.png` + `silent.atlas`（`4096×2048` 级）。
2. **Python 程序化 Spine `4.2.43` 构建器**：
   - 以声明式 Python 骨架定义（骨骼层级、长度、挂槽、附件偏移、Mesh 网格权重）+ 数学曲线动画模板（呼吸正弦波、挥刃加速/缓冲贝塞尔、长发与披风延迟跟随二级运动）直接编译输出 STS2 原生兼容的 Spine `4.2.43` `.skel` / `.json`。
   - **12–16 组通用动作原型**覆盖全部 118 张静默牌，避免手 K 118 套骨骼动画。
   - 如后期希望进一步提升细节，生成的标准 Spine JSON 也可直接用 Spine 4.2 编辑器打开微调。

### 4.3 特效、处决动画、音效与 Godot 打包
- **实时 VFX**：Godot `4.5.1` 原生 GLSL Shader + `GPUParticles2D` + 精灵图集（小刀→四芒星晶刃、毒→蓝紫星云蚀雾、残影→双子镜像分身）。
- **处决大招（Phase 4）**：远程 N 卡 PC 本地视频模型（Wan / CogVideo / Seedance API）或 Blender/AE 合成 → **FFmpeg** 转码 Ogg Theora `.ogv` + `.wav`。
- **音效（Phase 4）**：CC0 音效库 + Audacity / AI SFX 制作 15–20 条 `.wav`。
- **程序与打包**：.NET 9 SDK 编译 `GeminiSilent.dll` + **Godot `4.5.1`（`spine-godot 4.2` 扩展）** 导出四包 PCK v3 + Python 自动化冒烟与双端（PC / Steam Deck）部署脚本。

---

## 5. 四阶段垂直切片路线图

1. **Phase 1 — 视觉定稿 & 可玩 MVP 切片（1–2 周）**
   - 交付：定稿三视图与风格卡、四包工程与 `GeminiSilent.dll` 骨架、蓝紫星夜卡框 Shader、18–25 件程序化 Spine `4.2.43` 基础骨骼（5 组核心动作）、10 张静默高频核心卡面（打击/防御/中和/生存者/小刀/刀刃之舞/致命毒药/杂技/后空翻/残影）。
   - 验收：PC & Steam Deck 进游戏选静默 0 报错、BaseLib 设置可开关回退原版、联机不报错。
2. **Phase 2 — 完整 60–80 层骨骼 & 非战斗全场景（2–3 周）**
   - 交付：细拆件 + 网格飘动 Spine `4.2.43` 完整骨骼（12–16 动作原型）、选人背景、篝火、商店、多层蓝紫能量球、顶栏图标、联机手势×4。
3. **Phase 3 — 118 张全卡面 + 表情 Cut-in + 遗物与中文文本（2–4 周）**
   - 交付：LoRA 批产并精修 118 张卡面与衍生牌、12–16 种悬停表情特写、静默专属遗物图标+描边、简中文本包。
4. **Phase 4 — 高燃演出、机制 VFX、处决大招与双端调优（2–4 周）**
   - 交付：12 个飞刀/毒雾/拖尾 VFX 重做、全卡分类专属演出图集、1–2 套处决大招 `.ogv`、15–20 条 `.wav` 音效、3 档画质预设与 Steam Deck 帧率压测。
