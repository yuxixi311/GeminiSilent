# GeminiSilent

《杀戮尖塔 2》（*Slay the Spire 2* `v0.114.0`）**静默猎手（The Silent）×「Gemini 娘」** 全套二次元外观与高燃演出 Mod（私有开发仓库）。

> 对标《杀戮尖塔 2》`Claude大小姐（愚者皮肤）` 的四包模块化架构与完整视觉体验（骨骼立绘、118 张全卡面、全卡动作与特效、悬停表情特写 Cut-in、处决大招、能量球/遗物/选人/篝火/商店/音效/中文文本），**零玩法侵入（`affects_gameplay: false`）**，全原创实现。

## 仓库文档
- [架构与可行性蓝图](docs/feasibility-and-architecture.md) — 实测静默猎手 118 张卡/9 场景/12 特效体量、工具链、画风方案与 4 阶段路线图
- [决策记录（DECISIONS.md）](DECISIONS.md) — 已确认路线（远程 N 卡 PC 绘图 + AI 主导程序化 Spine 4.2.43 骨骼）与待拍板项
- [Agent 协作规范（AGENTS.md）](AGENTS.md) — 本机与远程 PC 共同遵守的硬性工程不变量与 Git 规范
- [远程 PC 交接 Prompt（REMOTE_PC_PROMPT.md）](REMOTE_PC_PROMPT.md) — 本地敲定人设/画风后直接发给远程 N 卡 PC 的开工提示词

## 双机分工
1. **本机笔记本（策划与架构定调）**：确定人设视觉规范、画风选择、版权范围、验收标准与开发路径，更新 `DECISIONS.md` 并推送到本仓库。
2. **远程 N 卡 PC（重算力美术与构建执行）**：拉取本仓库，运行 ComfyUI + Flux/Illustrious-XL + 专属角色 LoRA 批产与精修卡面、生成 Spine `4.2.43` 程序化骨骼、编译 `.NET 9` `GeminiSilent.dll` 与 Godot `4.5.1` 四包 `.pck`。
