# Project State

## Project Goal
为《杀戮尖塔 2》（*Slay the Spire 2* `v0.114.0`）的静默猎手（The Silent）制作对标 `Claude大小姐（愚者皮肤）` 体验的全套二次元外观与高燃演出 Mod（免费非商业 Steam 创意工坊同人项目），游戏内角色名替换为「哈基米」，忠实还原 ZipZipPipe（胖次狐）原版「四角星猫耳」Gemini 娘设定，零玩法侵入（`affects_gameplay: false`）。

## Current Status
- **阶段**：Phase 0 环境摸底与零显存工程工具链（`.NET 9.0.321`、`FFmpeg 9.1`、`Godot 4.5.1 Mono`、`spine-godot 4.2` GDExtension）均已就绪并统一单盘落位至 `E:\WorkSpace\GeminiSilent`；已确立**「功能优先・四类非居中构图分级规范」**，待用户确认新版功能优先样图与本地 ComfyUI 底模后部署生图与 LoRA 训练。
- **决策状态**：`D-001 ~ D-005`、`P-001 ~ P-003` **全部 `CONFIRMED`**。

## Architecture / Structure
- 四包解耦架构：`GeminiSilent`（核心 DLL + PCK）、`GeminiSilentCards`（118+ 张静默卡面 PCK）、`GeminiSilentIcons`（遗物/能量/处决大招 PCK）、`GeminiSilentText`（简体中文「哈基米」二创文本包 PCK）。
- 核心文档：`README.md`、`AGENTS.md`、`DECISIONS.md`、`docs/feasibility-and-architecture.md`、`REMOTE_PC_PROMPT.md`、`docs/approved-previews/`（两张本地定稿视觉预览基准图）。

## Important Decisions
- **`P-001`（`CONFIRMED`）**：Steam 创意工坊免费非商业同人 Mod；忠实还原 ZipZipPipe（胖次狐）公开允许非商业再创作的 Gemini 娘原设，显式署名原作者并声明非 Google / 非 Mega Crit 官方，全部 Mod 资产与代码独立制作。
- **`P-002`（`CONFIRMED`）**：角色名「哈基米」；明快清透日系萌系赛璐璐画风；保留约 95% 原版猫耳/猫尾/双丸子头/呆毛/粉金异瞳/蓝紫白金露肩宽袖+白荷叶裙+白堆堆袜+幻彩厚底鞋并融入双星匕与星云毒瓶；全部卡面/动作/Cut-in 围绕「中文互联网 Gemini 评价与社区二创人格 × 静默猎手实战打牌体感」自由化设计。
- **`D-003` / `D-004`（`CONFIRMED`）**：远程 N 卡 PC 本地 ComfyUI + Illustrious-XL/Flux + 专属角色 LoRA 批产；AI 主导 Python 程序化分层拆件 + Spine `4.2.43` 骨骼生成 + 12–16 组动作原型 + Godot `4.5.1` Shader 参数化演出。

## Recently Completed
- 将完整仓库、参考图与工具链单盘迁移至 `E:\WorkSpace\GeminiSilent`（`E:` 剩余 `185.7 GB`），完成便携版 `.NET 9.0.321 SDK`、`FFmpeg 9.1`、`Godot 4.5.1-stable Mono` 与本地编译 `libspine_godot.windows.editor.x86_64.dll`（`spine-godot 4.2` GDExtension）。
- 根据用户对卡面功能性的关键反馈，在 `DECISIONS.md` 中正式确立「功能优先・四类非居中构图分级规范」（Type 1 纯道具/武器微距 30–35%、Type 2 机制主视觉+局部角色穿插 30–35%、Type 3 表情喜剧特写 20%、Type 4 完整人物高光仅限 15–20% 核心/稀有/能力牌），并生成新版功能优先参考样图。

## Current Problems
- **GPU 显存协调**：与后台 `STS2-AI-Advisor` PPO 训练交替使用 RTX 4070 Ti（12 GB）；零显存工程侧可随时推进，生图与 LoRA 训练在用户选定底模并空出显存时段运行。
- **待部署美术工具**：`ComfyUI` + 用户选定底模（`WAI-Illustrious-SDXL` 或 `NoobAI-XL v-pred`）+ `sd-scripts`（全部统一装在 `E:\WorkSpace\GeminiSilent\work\`）。

## Next Steps
1. 用户验收新版「功能优先・非居中构图」参考样图，并最终拍板本地 ComfyUI 底模。
2. 在 `E:\WorkSpace\GeminiSilent\work\` 安装 ComfyUI、下载选定底模与 `sd-scripts`，先用选定底模本地实测产出主题样例设计。
3. 并行推进 Phase 1B（四包骨架、蓝紫幻彩卡框 Shader、Python 程序化 Spine `4.2.43` 生成器）与 Phase 1C/1D（`GeminiSilent_Hakimi` LoRA + 首批 10 张功能优先核心卡面 + 进游戏 0 报错联调）。

## Important Constraints
- 零玩法侵入（`affects_gameplay: false`）；严禁抄袭 `ClaudeFool` 或任何第三方 Mod 资产/代码；严禁将 Mega Crit 版权文件、大模型权重、下载的参考原图（`work/`）提交至 Git。
- Godot 4 Release 防闪退 `is_instance_valid` 铁律；联机本地玩家归属隔离；BaseLib 全开关回退；Steam Deck 3 档画质预设。
- 未经用户验收专属 LoRA 三视图与 Phase 1 首批 10 张核心卡面效果前，不得启动 118 张全量卡面批产。

## Development Notes
- 公开视觉参考归档：`https://github.com/shuaizenge/ai-girls`（`characters/gemini/`）、`https://github.com/lmy414/ai-chan-sheets`（`参考原图/10_Gemini娘` 与 `设定图/10_Gemini娘`），仅本地下载至 `work/refs/` 对齐使用。
