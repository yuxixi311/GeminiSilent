# Steam 创意工坊正式版发布说明（Slay the Spire 2 · AppID `2868840` · `v1.0.0`）

> ✅ **目标版本：`v1.0.0` 正式版** — 遵循零玩法侵入（`"affects_gameplay": false`）、零游戏/依赖版本硬限制、原作者 **ZipZipPipe（胖次狐）** 署名与免费非商业同人合规规范，并严格保持隐藏演出的游戏内探索留白。

## 1. 单条目原生 `extra_pcks` 打包结构
经实测 `sts2.dll` `ModManager` 与 `ModManifest.ReadFromStream` 验证：
- STS2 原生支持 `"extra_pcks"` 数组，并在模组详情面板直接读取同目录下的 `mod_image.png`；
- 创意工坊载荷目录 `release/steam_workshop/content/`（已由 `.gitignore` 忽略，不入 Git）包含 7 个文件：
  - `GeminiSilent.json`（`version: "1.0.0"`、`"extra_pcks": ["GeminiSilentCards.pck", "GeminiSilentIcons.pck", "GeminiSilentText.pck"]`、`"dependencies": [{"id": "BaseLib"}]`、`"affects_gameplay": false`、零版本硬锁）
  - `GeminiSilent.dll` + 全部 4 个解耦 `.pck` + `mod_image.png`（`512×512` 全新重绘）
- 玩家订阅后在游戏内模组列表只需启用 **1 个清爽条目「哈基米 / Gemini猫娘（静默猎手全替换皮肤）」**，即可自动加载全 4 模块并在 BaseLib 面板独立热开关全部 17 项配置。

## 2. 全套重绘宣传视觉与发布清单（`release/steam_workshop/`）
1. **`workshop_item.vdf`**：AppID `2868840`、参考 `ClaudeFool` 结构重写的中英双语 Steam BBCode 介绍、原作者 **ZipZipPipe（胖次狐）** 署名与非官方免费同人声明、模型署名 `Gemini（Antigravity · Google DeepMind） × yuxixi311`；`visibility = "0"`（正式公开发布）。
2. **`preview_cover.jpg`**：`1280×720`（`337.1 KB < 1 MB` Valve 红线），全新原创手绘封面主图（零复用素材）。
3. **`mod_image.png`**：`512×512` 全新原创手绘游戏内 Mod 列表图标（零复用素材）。
4. **`gallery/`（5 张全新原创重绘 `1920×1080` 创意工坊宣传画廊图，零复用素材）**：
   - `01_key_visual_overview.jpg` — 正式版总览主视觉海报
   - `02_combat_spine_cards_auras.jpg` — 55 动作 Spine 剧场骨骼 × 全 92 张无损卡面 × 23 套常驻光环
   - `03_finishers_shiv_and_poison.jpg` — 专属致死斩杀大片：小刀连斩 × 星云毒爆
   - `04_scenes_select_campfire_shop_death.jpg` — 全场景独立重制：选人动态立绘 × 篝火双睡姿 × 真假商人 × 星辉死亡退场
   - `05_cutins_ui_bilingual_config.jpg` — 14 格战斗 Cut-In × 遗物/能量球/联机四手 × 中英双语 × BaseLib 17 项热开关
5. **`prepare_workshop_bundle.ps1`**：一键从 `staging/` 组装 `content/` 并完成清单/体积/合规预检（不上传）。
6. **`publish_workshop_draft.ps1`**：安全发布包装脚本（默认 Dry-Run，需显式传入 `-ConfirmUpload` 才触发上传，支持同步写回 `publishedfileid`）。

## 3. 发布通道说明
- **首选通道（Valve 官方 `Steamworks.NET` `ISteamUGC` API）**：直接通过已登录的本地 Steam 客户端完成创建/更新条目、上传 `content/` 与 `preview_cover.jpg`、自动附加全部 5 张 `gallery/` 宣传图、自动设置标签（`Cosmetics`、`Simplified Chinese`、`English`）与自动关联前置必需物品 **BaseLib**（Workshop ID `3737335127`），并将返回的 `publishedfileid` 写回 `workshop_item.vdf`。
- **备用通道（Valve 官方 `steamcmd`）**：可使用 `publish_workshop_draft.ps1 -ConfirmUpload` 通过 `steamcmd +workshop_build_item` 增量更新同一 `publishedfileid`。
