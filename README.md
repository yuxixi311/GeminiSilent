# GeminiSilent · 哈基米陪你爬塔

[Steam 创意工坊](https://steamcommunity.com/sharedfiles/filedetails/?id=3856169758) · [下载与校验 / Releases](https://github.com/yuxixi311/GeminiSilent/releases) · [v1.1.0 更新日志 / Changelog](release/steam_workshop/changelog-1.1.0.txt) · [English](#english)

《杀戮尖塔 2》静默猎手免费双语皮肤。只改外观与声音。

**v1.1.0**　[工坊订阅](https://steamcommunity.com/sharedfiles/filedetails/?id=3856169758) 或[手动下载](https://github.com/yuxixi311/GeminiSilent/releases/tag/v1.1.0)，选一种安装方式即可。BaseLib 现为可选，使用 Spire Mentor 时请保留它。

- 本职 91 张加小刀共 92 张水彩插画。《压制》和《幽魂形态》为竖幅满画。
- 打磨 35 种常驻效果。39 张无色牌各有出牌特效，含全部 13 张无色能力牌。部分共用角色动作。中高画质开启扩展战斗特效可看完整演出，低画质关闭舞台演出。
- 两种睡姿，11 项营火互动配上实时动作和声音。选项随本局而定。

### 从手牌到营火 / From hand to campfire

Beta v0.115.0 单人高画质 / Solo on High

| 冰蓝格挡 / Block | 营火锻造 / Smith |
| --- | --- |
| ![悬停后空翻](release/steam_workshop/showcase/1.1.0/07_update.gif) | ![营火锻造打击](release/steam_workshop/showcase/1.1.0/08_update.gif) |
| **融入暗影 / Shadowmeld** | **秘密武器 / Secret Weapon** |
| ![脚下泛起墨色涟漪](release/steam_workshop/showcase/1.1.0/09_update.gif) | ![选定打击后刀刃出匣](release/steam_workshop/showcase/1.1.0/10_update.gif) |

### 看颜色找牌

本职牌和小刀的牌匾、卡框、插画下沿标色。攻击玫红、能力金色，技能分格挡冰蓝、施毒翠绿、通用紫色。先古牌不叠色。BaseLib 关闭「启用五类手牌色彩提示」可只留星夜框。

### 安装、排错与恢复

1. 安装或升级前退出游戏。将旧手装目录 `GeminiSilent`、`GeminiSilentCards`、`GeminiSilentIcons`、`GeminiSilentText` 移出 `mods` 备份，另存用户目录中的 `mod_configs/GeminiSilent.cfg`（如有）。
2. 工坊订阅与手装二选一。手装用 Releases 同版 `SHA256SUMS.txt` 校验 ZIP，解压到 `mods`，勿覆盖旧版。7 个文件应直接放在 `mods/GeminiSilent/`。启用后重启，选静默猎手。
3. 回退时停用订阅或移出新手装版，恢复旧版、配置与依赖后重启。

v1.1.0 可选装 BaseLib。不装时用默认值，装后可沿用配置、调整画质与队友外观。缺图请检查重复安装、漏解压和版本混用。

正式版 v0.111.1 和 Beta v0.115.0 共用一包。Spire Mentor 0.11.10 减效补丁两种加载顺序均已[实测](docs/workflow/WO-006-dual-branch.md)。使用 Mentor 请保留 BaseLib。

**如用皮肤管理器，只启用一款，排在 GeminiSilent 前。**

- 两个分支都可用 Sts2SkinManager 0.28.0。选静默猎手，再选 GeminiSilent，保存并重启游戏。
- Gurio Skin Changer 1.0.19.11 可在正式版选人页切换。Beta 实测下拉框失效、首回合卡住，未装哈基米也能复现。Beta 请用 Sts2SkinManager 或单独启用哈基米。

只有卡图变化？检查「启用猫娘 Spine 战斗骨骼与动作」和其他静默皮肤。反馈请附分支、版本、模组顺序和隐去路径的 `[GeminiSilent]` 日志。

**v1.0.7 实录 / Earlier clips**

[刀刃交响曲](https://github.com/yuxixi311/GeminiSilent/releases/download/v1.0.7/04-Blade-Symphony.mp4) · [幻影之刃接防御](https://github.com/yuxixi311/GeminiSilent/releases/download/v1.0.7/01-Phantom-Guard.mp4) · [飞镖接蛇咬](https://github.com/yuxixi311/GeminiSilent/releases/download/v1.0.7/02-Flechettes-Snakebite.mp4) · [调制与消影](https://github.com/yuxixi311/GeminiSilent/releases/download/v1.0.7/03-Concoct-Fade.mp4)

[工坊简介](docs/steam-workshop-description.md) · [路线图](ROADMAP.md) · [协作](AGENTS.md)

### 署名与许可

角色原案 [ZipZipPipe（胖次狐）](https://space.bilibili.com/4168597)《大AI和小AI们》[原作 P5](https://www.pixiv.net/artworks/148186519)。感谢原作者允许署名非商业再创作，原作者未参与模组制作。设定参考 shuaizenge/ai-girls、lmy414/ai-chan-sheets。游戏与静默猎手归 Mega Crit 所有。

Gemini（Antigravity · Google DeepMind） × yuxixi311。美术使用 AI 辅助制作，由 yuxixi311 把关。免费非商业同人作品，非 Google 官方、非 Mega Crit 官方。禁止商业使用。

### 下一版预告与反馈

下一版计划打磨《鬼祟》的常驻效果。队友攻击时的格挡看得清吗？请附截图、版本和画质到 [Steam 创意工坊评论区](https://steamcommunity.com/sharedfiles/filedetails/?id=3856169758) 或 [GitHub Issues](https://github.com/yuxixi311/GeminiSilent/issues) 留言。

## English

A free bilingual skin for the Silent in Slay the Spire 2. Cosmetic only.

**v1.1.0**　Choose a [Workshop subscription](https://steamcommunity.com/sharedfiles/filedetails/?id=3856169758) or a [manual install](https://github.com/yuxixi311/GeminiSilent/releases/tag/v1.1.0). BaseLib is now optional for GeminiSilent. Keep it if you use Spire Mentor.

- 92 watercolors for 91 Silent cards and Shiv. Full-height Suppress and Wraith Form art.
- 35 persistent effects revisited. 39 colorless cards have distinct on-play effects, including all 13 colorless powers. Some share character animations. Enable extended effects on Medium or High. Low disables stage effects.
- Two sleeping poses and 11 animated rest site actions with sound. Options vary by run.

### Card colors

Rose marks attacks and gold marks powers on Silent cards and Shiv. Skills use ice blue for block, emerald for poison and violet for utility. Ancient cards skip accents. Disable **Show Five Card Class Accents** in BaseLib to keep the starlit frame.

### Install, troubleshoot and restore

1. Quit before installing or updating. Move old manual folders (`GeminiSilent`, `GeminiSilentCards`, `GeminiSilentIcons`, `GeminiSilentText`) outside `mods` as backups. Back up `mod_configs/GeminiSilent.cfg` in user data if present.
2. Workshop or manual, never both. For manual installs, verify the ZIP with `SHA256SUMS.txt` and extract to `mods` without merging. Check for 7 files directly in `mods/GeminiSilent/`. Enable, restart and pick the Silent.
3. To roll back, disable the subscription or move the new copy out. Restore old files, settings and dependencies, then restart.

BaseLib is optional in v1.1.0. It lets you adjust quality and teammate skins. Missing art? Check for duplicate, mixed or incomplete installs.

One build for public v0.111.1 and Beta v0.115.0. [Tested](docs/workflow/WO-006-dual-branch.md) Spire Mentor 0.11.10’s VFX patch in both orders. Keep BaseLib for Mentor.

**If you use a skin manager, load just one before GeminiSilent.**

- With Sts2SkinManager 0.28.0 on either branch, pick the Silent, select GeminiSilent, save and restart the game.
- Gurio Skin Changer 1.0.19.11 lets you switch skins at character select on the public branch. On Beta, the dropdown failed and turn one stalled even without GeminiSilent. On Beta, use Sts2SkinManager or run GeminiSilent without a manager.

Only card art changed? Check Enable Spine Combat Rig & Animations and other Silent skins. Include branch, build, mod order and redacted `[GeminiSilent]` logs.

### Credits and terms

Character by [ZipZipPipe（胖次狐）](https://space.bilibili.com/4168597) from [大AI和小AI们, page 5](https://www.pixiv.net/artworks/148186519). The creator allows credited, non-commercial fan work and did not work on this mod. Game and Silent by Mega Crit. AI-assisted art directed by yuxixi311. Free, non-commercial fan work. Unaffiliated with Google or Mega Crit. No commercial use.

### Up next and feedback

We plan to refine Sneaky’s persistent effect next. Is Block clear when teammates attack? Share a screenshot, versions and quality settings in the [Steam Workshop comments](https://steamcommunity.com/sharedfiles/filedetails/?id=3856169758) or on [GitHub Issues](https://github.com/yuxixi311/GeminiSilent/issues).
