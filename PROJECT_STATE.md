# Project State

## Project Goal
为《杀戮尖塔 2》（*Slay the Spire 2* `v0.114.0`）的静默猎手（The Silent）制作对标 `Claude大小姐（愚者皮肤）` 体验的全套二次元外观与高燃演出 Mod（免费非商业 Steam 创意工坊同人项目），游戏内角色名替换为「哈基米」，忠实还原 ZipZipPipe（胖次狐）原版「四角星猫耳」Gemini 娘设定，零玩法侵入（`affects_gameplay: false`）。

## Current Status
- **阶段**：Phase 1 目标 1（`GeminiSilent_Hakimi_v1` 专属角色 LoRA 与定稿三视图/8 表情表）、目标 3（Python 程序化 Spine `4.2.43` 骨骼生成器）与目标 4（四包 `.NET 9` + Godot `4.5.1` PCK v3 骨架与蓝紫幻彩卡框 Shader）均已就绪；当前停在 **验收闸门 #1**，等待用户审阅 LoRA 三视图与表情表后启动 Phase 1 首批 10 张功能优先核心卡面制作及进游戏实测。
- **决策状态**：`D-001 ~ D-005`、`P-001 ~ P-003` **全部 `CONFIRMED`**；主力底模锁定 `waiNSFWIllustrious_v140.safetensors`（`eps`），推荐 LoRA 检查点为 `GeminiSilent_Hakimi_v1-000010.safetensors`（ep10）。

## Architecture / Structure
- 四包解耦架构：`GeminiSilent`（核心 DLL + PCK）、`GeminiSilentCards`（118+ 张静默卡面 PCK）、`GeminiSilentIcons`（遗物/能量/处决大招 PCK）、`GeminiSilentText`（简体中文「哈基米」二创文本包 PCK）。
- 核心文档：`README.md`、`AGENTS.md`、`DECISIONS.md`、`docs/feasibility-and-architecture.md`、`REMOTE_PC_PROMPT.md`、`docs/approved-previews/`（两张本地定稿视觉预览基准图）。

## Important Decisions
- **`P-001`（`CONFIRMED`）**：Steam 创意工坊免费非商业同人 Mod；忠实还原 ZipZipPipe（胖次狐）公开允许非商业再创作的 Gemini 娘原设，显式署名原作者并声明非 Google / 非 Mega Crit 官方，全部 Mod 资产与代码独立制作。
- **`P-002`（`CONFIRMED`）**：角色名「哈基米」；明快清透日系萌系赛璐璐画风；保留约 95% 原版猫耳/猫尾/双丸子头/呆毛/粉金异瞳/蓝紫白金露肩宽袖+白荷叶裙+白堆堆袜+幻彩厚底鞋并融入双星匕与星云毒瓶；全部卡面/动作/Cut-in 围绕「中文互联网 Gemini 评价与社区二创人格 × 静默猎手实战打牌体感」自由化设计。
- **`D-003` / `D-004`（`CONFIRMED`）**：远程 N 卡 PC 本地 ComfyUI + Illustrious-XL/Flux + 专属角色 LoRA 批产；AI 主导 Python 程序化分层拆件 + Spine `4.2.43` 骨骼生成 + 12–16 组动作原型 + Godot `4.5.1` Shader 参数化演出。

## Recently Completed
- 经 RTX 4070 Ti 本地 ComfyUI 同题 A/B 实测（`WAI-Illustrious v14` vs `NoobAI-XL v-pred 1.0`）并经用户确认，锁定 `waiNSFWIllustrious_v140.safetensors` 为主力底模。
- 独立制作并逐张质检 19 张全视角/多表情/动态哈基米训练集（零第三方原图混入、关闭水平翻转锁死左右不对称），在本地 `sd-scripts` 训练完成 12 轮 `GeminiSilent_Hakimi_v1` SDXL LoRA（`avr_loss=0.0718`），经多轮扫优选定 `ep10`，产出 Gate #1 定稿三视图、8 种核心表情表与色彩编码新构图实测图。
- 并行完成 Phase 1B 工程闭环（`63612b4`）：`.NET 9` `GeminiSilent.dll`（BaseLib 全开关 + `NCreature._Ready` 联机隔离 + 卡框/卡面/骨骼/文本 Harmony 补丁）、蓝紫幻彩卡框 Shader、`is_instance_valid` 演出脚本、22 骨骼 6 动作 Python 程序化 Spine `4.2.43` 生成器，并通过 Godot `4.5.1` + 自编译 `spine-godot 4.2` 导入及四包 PCK v3 打包校验。

## Current Problems
- 无阻塞；等待用户审阅验收闸门 #1（LoRA 定稿三视图与 8 种核心表情表）。

## Next Steps
1. 用户验收通过 Gate #1 后，使用 `WAI-Illustrious v14 + GeminiSilent_Hakimi_v1 (ep10)` 按「四类色彩编码 × 功能优先」构图规范生产并精修 Phase 1 首批 10 张高频核心卡面（验收闸门 #2）。
2. 将首批 10 张卡面打入 `GeminiSilentCards.pck`，运行 `tools/build_and_deploy.ps1` 部署四包至本地《杀戮尖塔 2》`v0.114.0` `mods/` 实测选「哈基米」0 报错跑通 MVP 与 BaseLib 开关回退。

## Important Constraints
- 零玩法侵入（`affects_gameplay: false`）；严禁抄袭 `ClaudeFool` 或任何第三方 Mod 资产/代码；严禁将 Mega Crit 版权文件、大模型权重、下载的参考原图（`work/`）提交至 Git。
- Godot 4 Release 防闪退 `is_instance_valid` 铁律；联机本地玩家归属隔离；BaseLib 全开关回退；Steam Deck 3 档画质预设。
- 未经用户验收专属 LoRA 三视图与 Phase 1 首批 10 张核心卡面效果前，不得启动 118 张全量卡面批产。

## Development Notes
- 公开视觉参考归档：`https://github.com/shuaizenge/ai-girls`（`characters/gemini/`）、`https://github.com/lmy414/ai-chan-sheets`（`参考原图/10_Gemini娘` 与 `设定图/10_Gemini娘`），仅本地下载至 `work/refs/` 对齐使用。
