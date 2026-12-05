# AGENTS.md — GeminiSilent 项目工程与协作规范

本文件约束所有在 `yuxixi311/GeminiSilent`（本机笔记本与远程 N 卡 PC）上工作的 AI 代理。

## 1. 不可违反的硬性不变量（Hard Invariants）
1. **零玩法侵入**：所有模组清单必须声明 `"affects_gameplay": false`。禁止修改任何卡牌数值、抽牌顺序、随机种子、伤害结算或多人联机同步逻辑。
2. **严格原创与零素材/代码抄袭**：
   - 严禁从 `ClaudeFool` 或其他第三方皮肤 Mod 复制任何贴图、骨骼、Shader、GDScript、C# 源码、音效或视频。
   - 严禁将 Mega Crit 受版权保护的文件（`sts2.dll`、`SlayTheSpire2.pck`、原版美术/音频、反编译源码）提交至 Git。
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
- `GeminiSilent`（核心 DLL + PCK）：C# Harmony Hook、Spine `4.2.43` 骨骼与场景、GDScript 演出子系统（`director/fx/act/hit/cutin/kill`）、卡框 Shader、静默机制 VFX（飞刀/毒雾/拖尾/能量球）、SFX。
- `GeminiSilentCards`（纯 PCK）：118+ 张静默猎手卡面及衍生牌（小刀等）。
- `GeminiSilentIcons`（纯 PCK）：静默专属遗物图标+描边、能量图标、处决大招 `.ogv`/`.wav`。
- `GeminiSilentText`（纯 PCK）：简体中文角色名、描述、时间线文本替换。

## 3. 多机协作与 Git 卫生
- 每次开工前必须先执行 `git pull --ff-only origin main`，禁止在旧提交上盲目覆盖推送。
- 严禁把大模型权重（`.safetensors`/`.ckpt`）、大体积原始 PSD/视频/中间生图缓存、超过 50 MiB 的二进制大文件提交进 Git（一律放入 `.gitignore` 覆盖的 `work/` 或外部 Release/网盘）。
- 在 `DECISIONS.md` 中的待拍板项（`P-001`、`P-002`）变为 `CONFIRMED` 之前，不得开始大批量 118 张卡面量产或大规模资产生成（但可以做小规模环境探测与 Phase 0/1 技术 Spike）。
