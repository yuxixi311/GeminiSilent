# Steam 创意工坊上架准备清单（Slay the Spire 2 · AppID `2868840`）

> ⚠️ **当前状态：100% 准备就绪（未发布 / 未上传）**——严格遵循你的指令，等 **斩杀动画 v4.0（Milestone #14）** 最终验收并重新运行 `prepare_workshop_bundle.ps1` 刷新 `content/` 后，再由你一键上传！

## 1. 为什么采用单条目原生 `extra_pcks` 打包方案？
经反编译 `sts2.dll v0.114.0` 的 `MegaCrit.Sts2.Core.Modding.ModManager` 验证：
- STS2 游戏本体**不含游戏内创意工坊上传器**，创意工坊作品需通过 Valve 官方 `steamcmd +workshop_build_item` 上传至 AppID **`2868840`**；
- STS2 的 `ModManifest` 原生支持 `"extra_pcks"` 字段，且支持读取同目录下的 `mod_image.png` 作为模组列表图标；
- 因此我们的 Steam 创意工坊包（`release/steam_workshop/content/`）采用**单条目优雅结构**：
  - `GeminiSilent.json`（声明 `"extra_pcks": ["GeminiSilentCards.pck", "GeminiSilentIcons.pck", "GeminiSilentText.pck"]`、`"dependencies": [{"id": "BaseLib", "min_version": "3.4.7"}]`、`"affects_gameplay": false`）
  - `GeminiSilent.dll` + 全部 4 个解耦 `.pck` + `mod_image.png`（`512×512`）
  - 玩家订阅后在游戏内 Mod 列表只看到 **1 个清爽条目「哈基米 / Gemini猫娘（静默猎手全替换皮肤）」**，却依然保有 4 包解耦体积与 BaseLib 内全模块独立热开关！

## 2. 已全部准备妥当的文件清单（`release/steam_workshop/`）
1. **`workshop_item.vdf`**：已填妥 AppID `2868840`、中英双语 Steam BBCode 完整介绍、原作者 **ZipZipPipe（胖次狐）** 署名与非官方免费同人声明、BaseLib 前置说明；**默认 `"visibility" "2"`（仅自己可见的私密草稿）**，避免误直接公开！
2. **`preview_cover.jpg`**：`1280×720`（`250 KB < 1 MB` Valve 严格体积红线），高辨识度封面主图。
3. **`mod_image.png`**：`512×512` 游戏内 Mod 管理器高清图标。
4. **`gallery/`（6 张 1920×1080 创意工坊宣传画廊图）**：
   - `01_cards_92_showcase.jpg` — 全 92 张满血卡面比例重构展示
   - `02_campfire_merchant_vfx.jpg` — 篝火 50/50 双睡姿动态双星 + 3/4 下蹲炫彩商人实机 Vulkan 截图
   - `03_combat_cutins_14.jpg` — 14 格无损战斗 Cut-in 表情包总览
   - `04_killshow_v4_trio.jpg` — 3 套 10 秒带敌人实打互动斩杀大片 × 三种 Atlus 结算结束立绘
   - `05_coop_orb_relics_observatory.jpg` — 联机剪刀石头布四手 + 五层能量球 + 10 枚静默遗物 + 选人观星台
   - `06_character_and_combat_art.jpg` — 哈基米人设定稿与高燃战斗原画
5. **`prepare_workshop_bundle.ps1`**：一键从 `staging/` 刷新 `content/` 并完成全部红线预检（不上传）。
6. **`publish_workshop_draft.ps1`**：默认 Dry-Run 安全预检脚本，需显式传入 `-ConfirmUpload` 才会调用 `steamcmd` 上传至你的 Steam 账号（已检测到本机 Steam 登录账号 `yuxixi31`）。

## 3. 待斩杀 v4.0 终验后的正式发布 4 步流程（极速 2 分钟）
1. 完成 Milestone #14 打包后，运行 `prepare_workshop_bundle.ps1` 自动将最新 `v1.0.0` DLL 与 4 个 PCK 同步至 `release/steam_workshop/content/`；
2. 安装 Valve 官方绿色版 [SteamCMD](https://steamcdn-a.akamaihd.net/client/installer/steamcmd.zip) 解压到 `E:\WorkSpace\GeminiSilent\work\tools\steamcmd\steamcmd.exe`；
3. 运行 `publish_workshop_draft.ps1 -ConfirmUpload`，在控制台通过 Steam 手机令牌验证一次，即可自动上传为**仅自己可见的创意工坊草稿**（SteamCMD 会自动把生成的 `publishedfileid` 写回 `workshop_item.vdf`，后续更新直接增量覆盖同一个页面）；
4. 打开该创意工坊草稿网页，上传 `gallery/` 里的 6 张展示图、在右侧「必需物品（Required Items）」关联 **BaseLib**（Workshop ID `3737335127`），勾选合规标签（如 `Character Skin` / `Visual` / `Cosmetic`），检查无误后把可见性切为 **公开（Public）** 即可正式上线！
