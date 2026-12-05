# GeminiSilent

《杀戮尖塔 2》（*Slay the Spire 2* `v0.114.0`）**静默猎手（The Silent）×「哈基米 / Gemini 猫娘」** 全套二次元外观与高燃演出 Mod（免费非商业同人项目，私有开发仓库）。

> 对标《杀戮尖塔 2》`Claude大小姐（愚者皮肤）` 的四包模块化架构与完整视觉体验（骨骼立绘、118 张全卡面、社区二创人格化全卡动作与特效、猫系反差悬停特写 Cut-in、处决大招、能量球/遗物/选人/篝火/商店/音效/「哈基米」中文文本），**零玩法侵入（`affects_gameplay: false`）**，全部 Mod 资产与代码独立制作。

## 仓库文档与定稿参考
- [决策记录（DECISIONS.md）](DECISIONS.md) — **全部本地策划与视觉规范已 `CONFIRMED`**（`D-001 ~ D-005`、`P-001`、`P-002`），仅余 `P-003` 待远程 N 卡 PC 开工探测
- [架构与可行性蓝图](docs/feasibility-and-architecture.md) — 实测静默猎手 118 张卡/9 场景/12 特效体量、工具链、画风方案与 4 阶段路线图（Gate：`GO`）
- [Agent 协作规范（AGENTS.md）](AGENTS.md) — 本机与远程 PC 共同遵守的硬性工程不变量、合规底线与 Git 规范
- [远程 PC 交接 Prompt（REMOTE_PC_PROMPT.md）](REMOTE_PC_PROMPT.md) — 可直接复制发给远程 N 卡 PC 开工的完整交接指令
- 本地定稿视觉基准预览：[战斗立绘预览](docs/approved-previews/standing_preview.jpg) | [「刀刃之舞」4:3 卡面预览](docs/approved-previews/blade_dance_card_preview.jpg)

## 双机分工
1. **本机笔记本（策划与架构定调 — 已完成）**：已锁定免费非商业 Steam 创意工坊同人定位、游戏内角色名「哈基米」、忠实还原 ZipZipPipe 原版「四角星猫耳」Gemini 娘造型与明快清透日系赛璐璐画风，以及“中文互联网二创口碑 × 静默实战体感”自由化卡面/动作原则。
2. **远程 N 卡 PC（重算力美术与构建执行 — 下一站）**：拉取本仓库，完成 `P-003` 环境摸底，运行 ComfyUI + Illustrious-XL / Flux + 专属「哈基米」角色 LoRA 批产与精修卡面、生成 Spine `4.2.43` 程序化骨骼、编译 `.NET 9` `GeminiSilent.dll` 与 Godot `4.5.1` 四包 `.pck`。

## 署名与免费非商业同人声明
- 本 Mod 角色外观设定基于 B 站创作者 **ZipZipPipe（胖次狐）** 公开的《大AI和小AI们》Gemini 娘形象（[B站主页](https://space.bilibili.com/4168597) / [Pixiv 原作 P5](https://www.pixiv.net/artworks/148186519)），遵循原作者“开放分享、允许非商业再创作、禁止商业化”的公开说明。
- **非 Google 官方、非 Mega Crit 官方**，仅为玩家社区免费非商业同人 Mod；所有卡面、立绘、骨骼、特效、音效与代码均由本项目独立制作，绝不搬运其他第三方 Mod 资产或用于任何商业用途。
