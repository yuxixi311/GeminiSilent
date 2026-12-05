# DECISIONS.md — GeminiSilent 关键架构与制作决策记录

状态标签：`CONFIRMED`（已锁定） | `PROVISIONAL`（暂定默认，可调整） | `OPEN`（待探测/待定）

> **当前总状态**：本地策划、视觉定调与环境摸底（`D-001 ~ D-005`、`P-001 ~ P-003`）已**全部锁定（`CONFIRMED`）**。已于 `2026-12-05` 在本地 NVIDIA RTX 4070 Ti PC 完成 Phase 0 环境摸底与 `work/refs/` 公开设定图拉取，待用户确认 **Phase 1 MVP** 执行计划后开工。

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

### D-003：118 张卡面与立绘的绘画路线
- **状态**：`CONFIRMED`
- **内容**：走**远程 NVIDIA 显卡 PC 本地 AI 绘图路线**（ComfyUI + Flux / Illustrious-XL + 专属角色 LoRA 训练 + ControlNet 构图引导 + Python 批量后处理与色温统一 + 关键卡面/立绘精修）。
- **理由**：当前笔记本无独显且 `C:` 空间紧张；远程 N 卡 PC 可低成本反复迭代角色 LoRA，彻底解决 118 张卡面“换脸”问题。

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
- **发色与发型**：天蓝 → 淡紫 → 粉紫高明度渐变波浪超长发 + **双侧小丸子头** + 头顶**弯曲呆毛** + 左耳侧**大号金边幻彩四芒星发饰**。
- **猫耳与猫尾（不可丢失的灵魂锚点）**：头顶一对**毛茸茸蓝紫渐变真猫耳**（粉色内耳绒毛）+ 身后一条**大蓬松蓝→紫→粉紫渐变毛绒猫尾**。
- **瞳色与表情**：**右眼亮玫粉/桃红 + 左眼金琥珀色**（粉金异色瞳）；常态灵动小猫嘴微笑（`:3`），Cut-in 与卡面支持丰富情绪差分（自然微笑、认真、惊讶、害羞、鼓腮飞机耳哈气、闭眼轻笑、委屈、抱头破防“我是耻辱”等）。
- **招牌服饰 + 静默要素自然融合**：
  - 完整保留原版招牌穿搭：**深蓝紫金边高领露肩露脐上衣（胸口四芒星镂空）** + **白色紫金边分体大宽袖** + **多层白色荷叶边衬裙** + **蓝金燕尾星纹长飘带（尾端挂四芒星）** + **细金星链腰饰** + **右大腿深色星环腿环** + **白色堆堆袜（带星饰）** + **幻彩蓝紫厚底鞋** + 周围可点缀**悬浮金边幻彩四芒星**；
  - 静默猎手武器融合：双手持一对**金柄幻彩四芒星晶刃短匕**（可正反握），腰间金链轻挂一只**小巧蓝紫/微青绿荧光星云毒药瓶**。

#### 4. 人格驱动的卡面与动作自由化设计总纲（对标 `Claude大小姐`）
- **核心理念**：卡面构图、Spine 动作原型、悬停 Cut-in 与特效演出**不拘泥于冷酷严肃刺客套路**，而是以**「中文互联网对 Gemini（哈基米）的真实评价与社区二创人格」×「静默猎手真实打牌实战体感」**为创作灵魂，允许远程 PC 与 AI 自由化创意发挥：
  - **家里有矿（谷歌亲女儿）+ 多模态全能 / 香蕉画笔梗** → 小刀/飞刀流（豪掷漫天幻彩四芒星晶刃、高阶牌可融入画板/香蕉画笔/多模态星光构图彩蛋）；
  - **超级夸夸群群主 / 乐天元气猫猫身法** → 过牌/Buff/杂技/后空翻/残影（甩尾炫技、丝滑过牌的爽感、双子星全息分身）；
  - **猫系傲娇炸毛 / 飞机耳哈气** → 防御/中和/反制/受击（飞机耳鼓腮竖起宽袖与星光护盾）；
  - **天然呆健忘 + 经典「写代码卡壳瞬间破防（我是耻辱）」反差萌** → 弃牌把关键牌丢错、手牌卡手、残血挂满毒看怪蒸发等静默玩家深有共鸣的名场面（委屈抱头哭哭同时反手致命叠毒或斩杀的反差张力）。

#### 5. Phase 1 首批 10 张高频核心卡面清单与参考构图（自由发挥基线）
> 约束：全部 4:3 卡面构图须确保**角色面部与核心动作位于画面中上部 2/3 防遮挡安全区**（避开底部文字框与顶部标题/费用宝石）；下列构图为参考基准，可在贴合哈基米人格与静默体感的前提下自由优化出更出彩的二创名场面。

| 序号 | 卡牌名称 | 流派 | 建议构图与哈基米人格 / 实战体感融合方向 |
| :---: | :--- | :--- | :--- |
| 1 | **打击（Strike）** | 基础攻击 | 元气前扑斜斩，双持金柄幻彩星刃划出蓝粉星光斩弧，猫尾高翘、神情认真又灵动。 |
| 2 | **防御（Defend）** | 基础防御 | 猫耳微压飞机耳 + 鼓腮傲娇脸，甩开白色大宽袖在身前撑起一面四芒星幻彩光盾。 |
| 3 | **中和（Neutralize）** | 初始弱化 | 灵巧贴身反手短匕精准点破敌方气场节点，带出星光减速波纹，露出“不许动哦”的狡黠猫猫笑。 |
| 4 | **生存者（Survivor）** | 防御/弃牌 | 结界微光护身的同时手忙脚乱把一张化作星尘的手牌甩飞，露出天然呆/微微委屈的小表情（呼应丢牌苟命）。 |
| 5 | **小刀（Shiv）** | 衍生飞刃 | 近景手部与悬浮飞刃特写，指尖豪气御使数枚金边幻彩四芒星晶刃破空齐射（体现“家里有矿随便甩”的爽感）。 |
| 6 | **刀刃之舞（Blade Dance）** | 飞刀核心 | 月夜尖塔大殿中轻盈旋身起舞，蓝粉长发与宽袖猫尾飞扬，4 枚幻彩四芒星飞刃呈弧环绕待发（以 [blade_dance_card_preview.jpg](docs/approved-previews/blade_dance_card_preview.jpg) 为视觉基准）。 |
| 7 | **致命毒药（Deadly Poison）** | 剧毒核心 | 狡黠眯眼猫猫笑，轻倾腰间星云玻璃药瓶，蓝紫星云蚀雾（带一缕青绿高光保辨识度）沿星刃渗出。 |
| 8 | **杂技（Acrobatics）** | 弃牌过牌 | 猫系轻功凌空翻滚/倒挂炫技，宽袖与猫尾划出星轨，指间把多余手牌拍散成漫天星光丝滑过牌。 |
| 9 | **后空翻（Backflip）** | 过牌防御 | 敏捷后跃拉开身位，幻彩厚底鞋轻点星轨残影，猫耳竖起顺手拉起防卫微盾并抽牌。 |
| 10 | **残影（After Image）** | 残影/双子 | 双子多模态主题代表卡——前景哈基米灵动回眸，身后错位浮现半透明幻彩双子星光猫影分身。 |

---

---

### P-003：远程 N 卡 PC 硬件与软件环境摸底
- **状态**：`CONFIRMED`（已于 `2026-12-05` 完成实机探测）
- **硬件与存储**：
  - **GPU**：`NVIDIA GeForce RTX 4070 Ti`（`12,282 MiB` ≈ 12 GB 显存，Compute Capability `8.9`，驱动 `610.88`，CUDA UMD `13.3`）。
    - *注意*：探测时有一项本机后台 PyTorch 训练进程占用 `~9,346 MiB` 显存（剩余 `~2,649 MiB`）；启动 ComfyUI 生图或 LoRA 训练前需先暂停/错峰释放显存，完整 12 GB 显存足以流畅运行 **Illustrious-XL (SDXL)** 推理（~6–8 GB）与 LoRA 训练（bf16 + gradient checkpointing + 8-bit AdamW，~8–10 GB），亦支持量化版 Flux（FP8/NF4）。
  - **CPU / 内存**：`Intel Core i5-13600KF`（14 核 20 线程） / `31.77 GB RAM`。
  - **可用磁盘空间**：`C:` 剩余 `229.0 GB`（总 549.0 GB）、`E:` 剩余 `187.1 GB`（总 333.0 GB）、`D:` 剩余 `141.8 GB`（总 1024.0 GB）。
    - *存储分配策略*：仓库当前位于 `C:\Users\13531\.gemini\antigravity\scratch\GeminiSilent`，建议将体积较大的 ComfyUI / 模型权重 / 训练输出缓存统一规划在 `E:\AI\` 或仓库 `work/`（或通过目录联接挂载至 `E:\AI\GeminiSilentWork`），严格处于 `.gitignore` 忽略范围，绝不提交进 Git。
- **游戏与 Mod 运行环境（已就位）**：
  - **《杀戮尖塔 2》**：已确认安装 **`v0.114.0`**（commit `a7b9a9c0`，`release_info.json` 校验通过），位于 `D:\SteamLibrary\steamapps\common\Slay the Spire 2\`：
    - `SlayTheSpire2.pck`（`2,056.94 MB`）
    - `data_sts2_windows_x86_64\sts2.dll`（`10.20 MB`，同目录含 `GodotSharp.dll` 与 `0Harmony.dll`）
    - `libspine_godot.windows.template_release.x86_64.dll`（`1.37 MB`，确认游戏通过 GDExtension 加载 `spine-godot 4.2`）
  - **BaseLib**：已通过 Steam 创意工坊安装 **`BaseLib v3.4.9`**（满足 `>= 3.4.7`），位于 `D:\SteamLibrary\steamapps\workshop\content\2868840\3737335127\BaseLib\`（含 `BaseLib.dll` / `BaseLib.pck` / `BaseLib.json`）。
- **AI 美术与开发工具链现状（待补装项清晰）**：
  - **Python / 包管理**：已安装 `uv` 与托管 Python `3.11.15` / `3.12.13` / `3.13.14`（系统 `PATH` 中 `python` 被 Windows Store 别名占用，后续统一使用 `uv` 创建独立 `.venv` 隔离 PyTorch CUDA 环境，推荐 Python `3.12` 适配 ComfyUI 与 LoRA 训练依赖）。
  - **ComfyUI / 底模 / LoRA 训练器**：**尚未安装**（`E:\AI\Models` 目前仅有 Ollama 镜像，本地尚无 Illustrious-XL / Flux / SDXL `.safetensors` 权重，也未安装 ComfyUI 或 `kohya_ss` / `sd-scripts` / `ai-toolkit`）。
    - *落地选型*：基于 12 GB 显存与「明快清透日系赛璐璐」锁定画风（`P-002`），主线优先部署 **ComfyUI + Illustrious-XL v1.0/v2.0（或 NoobAI-XL / Illustrious 系高清赛璐璐底模）+ ControlNet（OpenPose/Lineart/Depth）**，并用 **`kohya_ss` / `sd-scripts`**（SDXL LoRA，bf16 + 8-bit AdamW）训练专属 `GeminiSilent_Hakimi` 角色 LoRA（如需高质量单图精修或结构参考，可按需辅以 FP8 量化 Flux）。
  - **`.NET 9 SDK`**：**尚未安装**（当前仅装有 .NET Runtime 3.1 / 6.0，无 SDK）。可通过 `winget install --id Microsoft.DotNet.SDK.9 -e`（源中已有 `9.0.321`）一键安装。
  - **FFmpeg**：系统 `PATH` 中未安装独立新版 FFmpeg（仅第三方软件目录内嵌旧版 `4.3.1`）。可通过 `winget install --id Gyan.FFmpeg -e`（源中已有 `9.1`）一键安装（主要供 Phase 4 `.ogv`/`.wav` 转码与素材管线使用）。
  - **C++ 编译工具链**：已安装 **Visual Studio 2022 Build Tools（含 VC++）**，位于 `C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\`。
  - **Godot `4.5.1` + `spine-godot 4.2`**：**尚未安装**（当前 Steam 目录仅装有 Godot `4.7.2.stable`，严禁用于 STS2 `v0.114.0` 导出，以免 PCK/资源版本不兼容）。
    - *最稳妥获取与构建方案*：
      1. 从 GitHub 官方 Release 直接下载 **`Godot_v4.5.1-stable_mono_win64.zip`**（95.8 MB）解压至 `work/tools/godot-4.5.1/`；
      2. 因 `EsotericSoftware/spine-runtimes` `4.2` 分支官方 CI 产物已过 90 天保留期且矩阵已滚动至 Godot 4.6.1，最稳妥的方案是利用本机已有的 **VS 2022 Build Tools + `uv` 运行 `scons`**，直接编译轻量级 **`spine-godot 4.2` GDExtension DLL**（对齐 `godot-cpp` `godot-4.5.1-stable` 仅需数分钟，无需全量编译 Godot 引擎），放入本地 Godot 4.5.1 工程的 `addons/spine_godot/` 用于 `.skel`/`.atlas` 资源导入与 PCK v3 导出（导出 Mod `.pck` 时排除 DLL，运行时复用游戏自带的 `libspine_godot.windows.template_release.x86_64.dll`）；备选方案为 Fork `EsotericSoftware/spine-runtimes` 并在 GitHub Actions 触发 `spine-godot-extension-v4.yml`（`godot_tag=4.5.1-stable`）云端产出预编译二进制。
- **视觉参考基线**：已拉取 `shuaizenge/ai-girls`（`characters/gemini/` + `NOTICE.md`）与 `lmy414/ai-chan-sheets`（`参考原图/10_Gemini娘` + `设定图/10_Gemini娘`）共 62 个参考文件至 `.gitignore` 忽略的 `work/refs/`，并已完成与 `docs/approved-previews/` 两张验收图的视觉锚点核对。
