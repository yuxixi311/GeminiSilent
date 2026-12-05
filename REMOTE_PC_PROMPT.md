# 远程 N 卡 PC 交接开工 Prompt

> 使用方式：在本地新对话敲定 `DECISIONS.md` 中的 `P-001`（自用/公开发布）与 `P-002`（画风与造型细节）并推送到 GitHub 后，把下面这段完整 Prompt 复制发给远程 N 卡台式机上的 AI 助手即可。

```text
请帮我在这台配备 NVIDIA 显卡的电脑上接手新项目 GeminiSilent（《杀戮尖塔 2》v0.114.0 静默猎手 × 中文互联网二次元「Gemini 娘」全套视觉与演出 Mod）。

请严格按以下步骤执行：
1. 克隆私有仓库 https://github.com/yuxixi311/GeminiSilent.git（如果本地已存在则先 `git pull --ff-only origin main`），完整阅读以下四个文件：
   - README.md
   - AGENTS.md（必须严格遵守所有硬性工程不变量，尤其是零玩法侵入、严格原创不抄袭第三方 Mod、禁止提交 Mega Crit 版权文件、以及 Godot 4 Release 防闪退的 `is_instance_valid` 铁律）
   - DECISIONS.md（重点核对已确认的 D-001~D-005 与最终定稿的 P-001/P-002 风格与造型要求）
   - docs/feasibility-and-architecture.md

2. 先做 Phase 0 环境摸底（不要直接开始大批量生图），检查并向我汇报本机可用资源：
   - NVIDIA GPU 型号、显存大小、可用磁盘空间（优先使用大空间数据盘存放 `work/` 缓存与模型权重）；
   - 本地是否已安装 ComfyUI、Flux / Illustrious-XL / SDXL 底模、Kohya_ss / ai-toolkit（LoRA 训练）、Python、FFmpeg、.NET 9 SDK；
   - 本机是否已安装《杀戮尖塔 2》v0.114.0（确认 `SlayTheSpire2.pck`、`sts2.dll`、`BaseLib` 路径）以及 Godot 4.5.1（含 `spine-godot 4.2` 扩展，如未安装请列出最稳妥的获取/构建方案）。

3. 将环境摸底结果补写到 `DECISIONS.md` 的 `P-003` 中并提交推送，然后制定 **Phase 1 MVP 切片** 的具体执行计划向我确认后开工：
   - 目标 1（视觉定稿）：在 ComfyUI 上生成 Gemini 静默三视图与造型候选供我挑选定稿，并整理 15–25 张训练集训练专属角色 LoRA；
   - 目标 2（10 张核心卡面）：产出并后处理静默 10 张高频核心卡面（打击/防御/中和/生存者/小刀/刀刃之舞/致命毒药/杂技/后空翻/残影）+ 蓝紫星夜卡框 Shader；
   - 目标 3（程序化 Spine 4.2.43 骨骼）：按 D-004 路线，由你设计并编写 Python 程序化分层拆件与 Spine `4.2.43` 骨骼/基础 5 动作（idle_loop/attack/cast/hurt/die）生成器；
   - 目标 4（可运行四包骨架）：搭建 `GeminiSilent.dll`（.NET 9 + Harmony + BaseLib 设置开关）与 Godot 4.5.1 PCK v3 打包脚本，在游戏内实测选静默猎手 0 报错跑通 MVP。

注意：
- 未经我验收三视图与 10 张核心卡面风格前，不要启动全量 118 张卡面批量生成；
- 所有大模型权重、原始生图缓存、PSD、视频中间文件统一放入 `.gitignore` 忽略的 `work/` 目录，绝不提交进 Git 仓库。
```
