# AGENTS.md — GeminiSilent 项目工程与协作规范

本文件约束所有在 `yuxixi311/GeminiSilent`（本机笔记本与远程 N 卡 PC）上工作的 AI 代理。

## 1. 不可违反的硬性不变量（Hard Invariants）
1. **零玩法侵入**：所有模组清单必须声明 `"affects_gameplay": false`。禁止修改任何卡牌数值、抽牌顺序、随机种子、伤害结算或多人联机同步逻辑。
2. **免费非商业同人合规与零资产/代码抄袭**：
   - 本项目定位为 **Steam 创意工坊免费、非商业同人 Mod**；角色视觉设定忠实还原 B 站创作者 **ZipZipPipe（胖次狐）** 公开允许非商业再创作的 Gemini 娘形象，必须在仓库文档、Steam 创意工坊简介与 Mod 说明中清晰署名原作者并声明**非 Google / 非 Mega Crit 官方**，严禁任何商业用途。
   - 公开参考图与社区三视图（如 `shuaizenge/ai-girls`、`lmy414/ai-chan-sheets`）仅可下载到 `.gitignore` 忽略的 `work/refs/` 作为视觉对齐参考，**严禁直接将他人原图或社区补全图拼贴打包进 Mod 成品或提交至本仓库**。
   - 严禁从 `ClaudeFool` 或其他第三方皮肤 Mod 复制任何贴图、骨骼、Shader、GDScript、C# 源码、音效或视频。
   - 严禁将 Mega Crit 受版权保护的文件（`sts2.dll`、`SlayTheSpire2.pck`、原版美术/音频、反编译源码）提交至 Git。
   - 外部音效/字体仅限自制、CC0 或明确允许免费再分发的授权资源。
3. **版本与运行环境对齐**：
   - 目标游戏：*Slay the Spire 2* `v0.114.0`（Godot `4.5.1` + .NET 9 + Spine `4.2.43` + `BaseLib >= 3.4.7`）。
   - 战斗/场景骨骼必须兼容 Spine `4.2.43` 运行时；`.pck` 必须以 Godot `4.5.1`（含 `spine-godot 4.2` 扩展）打包为 PCK v3。
4. **Godot 4 Release 防闪退守则（`is_instance_valid` 铁律）**：
   - 任何跨帧持有、缓存或对象池化（例如放在 `CombatVfxContainer` 中）的 Godot `Node` 引用，在**每次访问/复用前（尤其在 `SpineSprite.animation_started` 等同步原生信号回调中）**必须检查 `is_instance_valid(node)`，失效则安全重建，绝不允许出现 Release 版 Use-After-Free (`0xc0000005`)。
5. **联机隔离与全开关回退**：
   - 必须通过 `NCreature._Ready` 区分本地玩家与队友的静默猎手：悬停 Cut-in、斩杀预测、专属卡面演出仅响应本地玩家或按归属隔离。
   - 每个主要视觉模块（骨骼、卡框配色、卡面、单卡演出、Cut-in、处决大招、特效档位）都必须在 `BaseLib` 设置面板提供独立开关，关闭即可干净回退原版。
6. **Steam Deck 兼容**：
   - 必须提供 3 档画质/特效预设（低/中/高），在 Steam Deck 1280×800（核显 + Linux 原生 SteamOS）下不爆显存、首帧预热不卡死。

## 2. 四包解耦架构
- `GeminiSilent`（核心 DLL + PCK）：C# Harmony Hook、Spine `4.2.43` 骨骼与场景、GDScript 演出子系统（`director/fx/act/hit/cutin/kill`）、蓝紫幻彩卡框 Shader、静默机制 VFX（飞刀/毒雾/拖尾/能量球）、SFX。
- `GeminiSilentCards`（纯 PCK）：118+ 张静默猎手卡面及衍生牌（小刀等）。
- `GeminiSilentIcons`（纯 PCK）：静默专属遗物图标+描边、能量图标、处决大招 `.ogv`/`.wav`。
- `GeminiSilentText`（纯 PCK）：简体中文角色名（「哈基米」）、简介、时间线与事件二创文本替换。

## 3. 多机协作与 Git 卫生
- 每次开工前必须先执行 `git pull --ff-only origin main`，禁止在旧提交上盲目覆盖推送。
- 严禁把大模型权重（`.safetensors`/`.ckpt`）、大体积原始 PSD/视频/中间生图缓存、下载的第三方参考图库、超过 50 MiB 的二进制大文件提交进 Git（一律放入 `.gitignore` 覆盖的 `work/` 或外部 Release/网盘）。
- 本地决策 `P-001`、`P-002` 已全部 `CONFIRMED`，远程 N 卡 PC 可立即开展 **Phase 0 环境摸底（补写 `P-003`）** 与 **Phase 1 MVP 切片**；但**未经用户验收专属 LoRA 三视图与 Phase 1 首批 10 张核心卡面效果前，不得启动 118 张全量卡面批产**。

## 4. 三层治理架构与双门禁红线（Teamwork 1 沉淀，Teamwork 2 永久生效）
> 完整 14 大类踩坑经验与多子代理宏观调度细则见 [docs/teamwork2-optimization-and-governance-plan.md](docs/teamwork2-optimization-and-governance-plan.md)。

1. **三层独立制衡（严禁制作自审）**：所有内容生产必须拆分为 **Layer 1 导演层（剧本/提示词/机制语义）**、**Layer 2 制作层（生图/编骨/编码/打包）** 与 **Layer 3 终极审核层（`ultimate_auditor`，双门禁 Gate A 前置剧本审 + Gate B 成品 6 区零盲区终审）**。
2. **审核模型不可降级与总控目视终验**：`ultimate_auditor` 严禁降级为 `flash` / `flash_lite`（始终 `inherit`/`pro`）；Coordinator 向用户展示任何视觉成品前必须亲自 `read_file` 过目，不得盲转文字结论。
3. **低成本快审门优先**：高成本 4K 精绘、全特效/60fps 渲染或大批量卡面生产前，必须先出低成本 1K 构图拼板或裸动作剪影速览窗，获用户确认后再投入全量算力；未经用户明确确认，严禁启动剩余 108 张卡面批产。
4. **画质与建模硬红线**：
- **唯一主力美术管线升级（`D-009`，2026-12-10 用户成本与背景差异化拍板）**：
   - 暂时禁用消耗 `GEMINI_API_KEY` API Token 的脚本直连生图调用，全面恢复 **Antigravity 内置云端生图路径（`image-generator`）** 作为默认主力生图管线（仅在遇到内置生图经多次迭代仍无法满足的极特殊精细化手术需求时，经用户明确批准后再调用付费 API）；提示词精度、角色视觉锚点、纯 Lanczos 满血导出（`0%` RealESRGAN）与 Layer 3 `ultimate_auditor` 6 区终审标准保持 100% 不变，不惜通过多轮迭代严保画质；
   - **逐卡独立场景与反通用背景铁律**：严禁跨卡复用雷同的“通用哥特教堂拱门背景”或近似站姿/悬浮体态（例如 `幽魂形态` 撞车 `刀刃之舞`）；导演层编排每张卡前必须先查看本地 `.gitignore` 隔离的 `work/refs/sts2_vanilla_cards/` 原版 STS2 卡面构图与意象（严禁搬运/抄袭原画），据此量身定制每张卡独一无二的环境、构图机位与哈基米动态体态；每批出图前必须先将 12 卡文字构图/场景方案表呈交用户确认后再启动生图。
   - **繁复服饰与饰品 1:1 还原铁律 + 敌方统一日系赛璐璐画风**：所有含人物卡面在 Layer 3 `Zone ②` 必须逐件对照 `docs/approved-previews/standing_preview.jpg`（背面图对照封版 `work/previews/gate1_submit/turnaround/03_back_view.png`）核验——严禁简化或丢失高领细金滚边、白菱胸布与星扣、薰衣草宽腰带中央四芒星扣、双层细金腰链、上臂白蕾丝臂环、宽袖金纹星扣与荷叶边、燕尾飘带四芒星坠、左腰金颈星云毒瓶、右大腿星环与不对称长袜（缺项直接 `REJECT`）；所有非哈基米敌方怪物必须统一为锐利日系暗影/晶甲赛璐璐画风，严禁美式卡通怪。
   - 永久停用本地 SDXL 主生图、损坏的 `v2` LoRA 与 RealESRGAN（`0%`）；
   - 永久禁用任何代码/PIL 手绘五官（严守纯净原画双系统面部架构：System 1 13 件原画微拆仅管待机微动，System 2 原生整脸 `expr_01..06` 管大情绪）；
   - Spine 骨骼严禁开启 `include_shoulder` 与宽带 50/50 膝部 LBS，全动画硬断言 `arm_r_upper ∈ [-28°, +30°]`、`0` 翻转网格三角形、攻击/施毒刃尖 `+X` 朝外、14/14 部位含 4 段式腿部全覆盖与真实重心力学。
5. **3-Reject 升级与只读锁保护**：单资产连续 3 次被审核 `REJECT` 必须暂停并向用户上报根因与方案；未经用户明确授权，严禁修改已封版资产（Gate #2A 母版、Phase 1 v2 10 卡、Gate #2B+/#2C v3 锁定拆件与图集）以及受保护规范/门禁脚本（`tools/art_qc.py`、`tools/verify_pck.py`、`docs/color-and-style-spec.md` §§2–4）；严禁打印、记录或提交 `GEMINI_API_KEY`。
