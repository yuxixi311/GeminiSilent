# 远程 N 卡 PC 交接开工 Prompt

> 使用方式：`DECISIONS.md` 中的 `D-001 ~ D-005` 与 `P-001`、`P-002` 均已 `CONFIRMED` 并推送到 GitHub `main`（含 `docs/approved-previews/` 两张本地定稿视觉基准预览图）。直接把下面这段完整 Prompt 复制发给远程 NVIDIA 显卡台式机上的 AI 助手即可开工。

```text
请帮我在这台配备 NVIDIA 显卡的电脑上接手项目 GeminiSilent（《杀戮尖塔 2》v0.114.0 静默猎手 × 中文互联网「哈基米 / Gemini 猫娘」全套视觉与演出 Mod，免费非商业 Steam 创意工坊同人项目）。

请严格按以下步骤执行：
1. 克隆私有仓库 https://github.com/yuxixi311/GeminiSilent.git（若本地已存在则先执行 `git pull --ff-only origin main`），完整阅读以下文件，并查看两张本地已验收的视觉基准预览图：
   - README.md
   - AGENTS.md（严格遵守全部硬性工程不变量：零玩法侵入 `affects_gameplay: false`、免费非商业同人署名规范、严禁抄袭 `ClaudeFool` 或第三方 Mod 任何素材/代码、严禁提交 Mega Crit 版权文件、以及 Godot 4 Release 防闪退的 `is_instance_valid` 铁律）
   - DECISIONS.md（重点核对已锁定的 D-001~D-005、P-001 免费非商业创意工坊合规口径，以及 P-002 的视觉唯一真相源、角色名「哈基米」、明快清透日系赛璐璐画风、与“社区二创人格 × 静默实战体感”自由化卡面/动作设计总纲）
   - docs/feasibility-and-architecture.md
   - docs/approved-previews/standing_preview.jpg（已验收的「哈基米 × 静默」战斗立绘视觉基准）
   - docs/approved-previews/blade_dance_card_preview.jpg（已验收的「刀刃之舞」4:3 卡面画风与安全区基准）

2. 拉取公开参考设定图到 `.gitignore` 忽略的 `work/refs/`（绝不提交进 Git，绝不直接原图打包进 Mod）：
   - 从公开社区归档仓库 `https://github.com/shuaizenge/ai-girls`（`characters/gemini/`）和 `https://github.com/lmy414/ai-chan-sheets`（`参考原图/10_Gemini娘` 与 `设定图/10_Gemini娘`）下载 ZipZipPipe（胖次狐）原版 Gemini 娘公开立绘与三视图/表情拆件参考到 `work/refs/`，用作视觉核对与自制 LoRA 训练集的唯一真相源。
   - **视觉硬核对**：必须忠实保留原版全部核心识别锚点——天蓝→淡紫→粉紫高明度渐变波浪长发、双侧小丸子头、弯曲呆毛、毛绒蓝紫渐变真猫耳（粉色内耳）与蓬松猫尾、右粉红/左金琥珀异色瞳、左耳大号金边幻彩四芒星发饰、蓝紫金高领露肩露脐上衣 + 白色大宽袖 + 白色荷叶裙 + 蓝金燕尾星纹飘带 + 细金星链 + 大腿星环 + 白色堆堆袜 + 幻彩厚底鞋；仅自然融入静默双持金柄幻彩星匕与腰间星云毒药瓶，**严禁改穿黑披风/暗黑厚涂导致丢失全网 Gemini 娘辨识度**。

3. 先执行 Phase 0 环境摸底（不要直接大批量生图），检查并向我汇报本机可用资源：
   - NVIDIA GPU 型号、显存大小、可用磁盘空间（优先使用大空间数据盘存放 `work/` 缓存与模型权重）；
   - 本地是否已安装 ComfyUI、Illustrious-XL / Flux / SDXL 底模、Kohya_ss / ai-toolkit（LoRA 训练）、Python、FFmpeg、.NET 9 SDK；
   - 本机是否已安装《杀戮尖塔 2》v0.114.0（确认 `SlayTheSpire2.pck`、`sts2.dll`、`BaseLib` 路径）以及 Godot 4.5.1（含 `spine-godot 4.2` 扩展，如未安装请列出最稳妥的获取/构建方案）。

4. 将环境摸底结果补写到 `DECISIONS.md` 的 `P-003` 中并提交推送，然后制定 **Phase 1 MVP 切片** 的具体执行计划向我确认后开工：
   - 目标 1（独立训练集与专属角色 LoRA）：基于 `work/refs/` 与 `docs/approved-previews/` 对齐的视觉标准，在 ComfyUI 上独立生成并精修 15–25 张多角度/多表情/多动作高质量样本图（明快清透日系赛璐璐），训练专属 `GeminiSilent_Hakimi` 角色 LoRA 并输出定稿三视图与核心表情表供我验收；
   - 目标 2（Phase 1 首批 10 张核心卡面 + 卡框 Shader）：产出并后处理 10 张静默高频核心卡面（打击/防御/中和/生存者/小刀/刀刃之舞/致命毒药/杂技/后空翻/残影）+ 蓝紫幻彩星夜卡框 Shader。构图在保证角色面部与核心动作落在中上部 2/3 防遮挡安全区的前提下，围绕**「中文网络对哈基米/Gemini 猫娘的真实评价与二创人格（元气夸夸、谷歌有矿/多模态/香蕉画笔、猫系飞机耳傲娇哈气、健忘天然呆与破防“我是耻辱”反差萌）× 静默猎手真实打牌体感」**自由发挥创意，对标 `Claude大小姐` 的口碑还原感；
   - 目标 3（程序化 Spine 4.2.43 骨骼）：按 D-004 路线，由你设计并编写 Python 程序化分层拆件与 Spine `4.2.43` 骨骼/基础 5 动作（`idle_loop`/`attack`/`cast`/`hurt`/`die`）生成器，重点包含毛绒猫耳、蓬松猫尾、双丸子头、呆毛、白色大宽袖与星匕动态层；
   - 目标 4（可运行四包骨架）：搭建 `GeminiSilent.dll`（.NET 9 + Harmony + BaseLib 全模块开关）、`GeminiSilentText`（角色名替换为「哈基米」并融入二创风格简介）与 Godot 4.5.1 PCK v3 打包脚本，在游戏内实测选「哈基米」0 报错跑通 MVP。

注意：
- 未经我验收专属 LoRA 三视图与 Phase 1 首批 10 张核心卡面风格前，不要启动全量 118 张卡面批量生成；
- 所有大模型权重、下载的第三方参考图（`work/refs/`）、原始生图缓存、PSD、视频中间文件统一放入 `.gitignore` 忽略的 `work/` 目录，绝不提交进 Git 仓库。
```
