# Project State

## Project Goal
为《杀戮尖塔 2》（*Slay the Spire 2* `v0.114.0`）的静默猎手（The Silent）制作对标 `Claude大小姐（愚者皮肤）` 体验的全套二次元外观与高燃演出 Mod（免费非商业 Steam 创意工坊同人项目），游戏内角色名替换为「哈基米」，忠实还原 ZipZipPipe（胖次狐）原版「四角星猫耳」Gemini 娘设定，零玩法侵入（`affects_gameplay: false`）。

## Current Status
- **阶段**：本地策划、视觉定调与合规边界全部定稿（Gate：`GO`），等待远程 NVIDIA 显卡 PC 接手执行 Phase 0 环境摸底与 Phase 1 MVP。
- **决策状态**：`D-001 ~ D-005`、`P-001`、`P-002` 全部 `CONFIRMED`；仅 `P-003`（远程 PC 硬件与工具链摸底）为 `OPEN`。

## Architecture / Structure
- 四包解耦架构：`GeminiSilent`（核心 DLL + PCK）、`GeminiSilentCards`（118+ 张静默卡面 PCK）、`GeminiSilentIcons`（遗物/能量/处决大招 PCK）、`GeminiSilentText`（简体中文「哈基米」二创文本包 PCK）。
- 核心文档：`README.md`、`AGENTS.md`、`DECISIONS.md`、`docs/feasibility-and-architecture.md`、`REMOTE_PC_PROMPT.md`、`docs/approved-previews/`（两张本地定稿视觉预览基准图）。

## Important Decisions
- **`P-001`（`CONFIRMED`）**：Steam 创意工坊免费非商业同人 Mod；忠实还原 ZipZipPipe（胖次狐）公开允许非商业再创作的 Gemini 娘原设，显式署名原作者并声明非 Google / 非 Mega Crit 官方，全部 Mod 资产与代码独立制作。
- **`P-002`（`CONFIRMED`）**：角色名「哈基米」；明快清透日系萌系赛璐璐画风；保留约 95% 原版猫耳/猫尾/双丸子头/呆毛/粉金异瞳/蓝紫白金露肩宽袖+白荷叶裙+白堆堆袜+幻彩厚底鞋并融入双星匕与星云毒瓶；全部卡面/动作/Cut-in 围绕「中文互联网 Gemini 评价与社区二创人格 × 静默猎手实战打牌体感」自由化设计。
- **`D-003` / `D-004`（`CONFIRMED`）**：远程 N 卡 PC 本地 ComfyUI + Illustrious-XL/Flux + 专属角色 LoRA 批产；AI 主导 Python 程序化分层拆件 + Spine `4.2.43` 骨骼生成 + 12–16 组动作原型 + Godot `4.5.1` Shader 参数化演出。

## Recently Completed
- 核查公开设定库 `shuaizenge/ai-girls` 与 `lmy414/ai-chan-sheets` 中的 ZipZipPipe 原版立绘与非商业授权说明。
- 生成并验收两张忠实还原版静默皮肤视觉预览图（`docs/approved-previews/standing_preview.jpg`、`blade_dance_card_preview.jpg`）。
- 完成 `DECISIONS.md`、`docs/feasibility-and-architecture.md`、`AGENTS.md`、`README.md` 与 `REMOTE_PC_PROMPT.md` 全量定稿更新。

## Current Problems
- 无阻塞；待远程 N 卡 PC 探测实际 GPU 显存、磁盘空间、ComfyUI / LoRA 训练工具、.NET 9 SDK、Godot 4.5.1（含 `spine-godot 4.2`）与本地 STS2 `v0.114.0` 安装路径（`P-003`）。

## Next Steps
1. 在远程 N 卡 PC 上复制执行 `REMOTE_PC_PROMPT.md`，拉取公开参考图到 `.gitignore` 忽略的 `work/refs/`。
2. 完成 Phase 0 环境探测并回写 `DECISIONS.md` 的 `P-003` 后推送。
3. 执行 Phase 1 MVP：训练 `GeminiSilent_Hakimi` LoRA + 定稿三视图 → 10 张核心卡面与蓝紫幻彩卡框 Shader → Python 程序化 Spine `4.2.43` 基础骨骼（5 组动作）→ 四包骨架进 STS2 `v0.114.0` 实测 0 报错。

## Important Constraints
- 零玩法侵入（`affects_gameplay: false`）；严禁抄袭 `ClaudeFool` 或任何第三方 Mod 资产/代码；严禁将 Mega Crit 版权文件、大模型权重、下载的参考原图（`work/`）提交至 Git。
- Godot 4 Release 防闪退 `is_instance_valid` 铁律；联机本地玩家归属隔离；BaseLib 全开关回退；Steam Deck 3 档画质预设。
- 未经用户验收专属 LoRA 三视图与 Phase 1 首批 10 张核心卡面效果前，不得启动 118 张全量卡面批产。

## Development Notes
- 公开视觉参考归档：`https://github.com/shuaizenge/ai-girls`（`characters/gemini/`）、`https://github.com/lmy414/ai-chan-sheets`（`参考原图/10_Gemini娘` 与 `设定图/10_Gemini娘`），仅本地下载至 `work/refs/` 对齐使用。
