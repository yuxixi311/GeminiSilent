# WO-006 · v1.1.0 工坊实录候选

四张局部动图均取自 RC10 的完整游戏客户端，已做离线校验，尚未上传。先从玩家每天都会看见的手牌切入，再看营火互动、状态和选牌后的动作。完整对局画幅另见审片页，动图均为局部取景。

## 镜头与复拍

源画面为游戏 v0.115.0、简体中文、单人、高画质、1920 × 1080、固定 60 帧。片段从第 0 帧计数，包含起点，不含终点。裁剪坐标依次是左、上、宽、高。画面通过正常出牌和互动产生，未合成手牌、补帧或添加配乐。

| 原位文件 | 画面 | 实录索引和帧区间 | 取景 | 输出 | 字节 | SHA-256 前 12 位 |
| --- | --- | --- | --- | --- | ---: | --- |
| `07_update.gif` | 后空翻悬停前后的冰蓝提示 | r10-hands / 01-BACKFLIP [48, 174) | 880, 522, 992, 558 | 608 × 342，32 帧 | 973894 | 0A44A22F04D4 |
| `08_update.gif` | 营火边，手指向刚刚锻造的卡牌 | r10-hands / camp-complete [209, 346) | 386, 304, 960, 540 | 416 × 234，27 帧 | 920319 | CDC30FBAFC15 |
| `09_update.gif` | 融入暗影，脚下墨色涟漪合拢 | r10-shadow / 01-SHADOWMELD [122, 257) | 134, 397, 704, 396 | 544 × 306，34 帧 | 893676 | 04DCAB26FFCD |
| `10_update.gif` | 秘密武器，选定打击后从匣中抽刀 | r10-choice / 01-SECRET_WEAPON [173, 267) | 240, 428, 576, 324 | 512 × 288，24 帧 | 928385 | F0554A1F8D50 |

## 提交约束

- 工坊只读核对时现有十个画廊位置。保留封面、前六张、排序、标题、标签和可见性。提交前若槽位、文件名或候选哈希有变化，停止本次更新并复核。
- 四张 GIF 都小于 1,000,000 字节。媒体和完整 SHA-256 保存在隔离候选的审核记录里，均不进入玩家包。
- 同步使用[工坊简介](../steam-workshop-description.md)与[双语更新日志](../../release/steam_workshop/changelog-1.1.0.txt)。简介与更新日志分项核对。签收前仅作离线检查。
- [兼容记录](WO-005-compat-notes.md) · [营火动作](WO-002R10-receipt.md) · [状态定位](WO-003B-R3-receipt.md) · [本批回执](WO-006-receipt.md)

## 随片文案候选

两张牌都写着技能。想找格挡，看看插画下沿那一线冰蓝。到了营火边，再看看哈基米伸手指向哪张牌。

角色原案 ZipZipPipe（胖次狐）。美术使用 AI 辅助制作。免费非商业同人作品，非 Google 官方、非 Mega Crit 官方。

**下一版预告与反馈**

下一版计划继续打磨《鬼祟》的常驻效果。哪些状态放在一起最难分辨？欢迎带截图到 [Steam 创意工坊评论区](https://steamcommunity.com/sharedfiles/filedetails/?id=3856169758) 或 [GitHub Issues](https://github.com/yuxixi311/GeminiSilent/issues) 留言。

Both cards say Skill. If you need block, look for ice blue beneath the art. By the fire, watch which card Hakimi points to.

Original character by ZipZipPipe（胖次狐）. AI-assisted artwork. Free, non-commercial fan work. Unaffiliated with Google or Mega Crit.

**Up next and feedback**

We plan to refine the persistent effect for Sneaky next. Which effects are hardest to tell apart? Share a screenshot in the [Steam Workshop comments](https://steamcommunity.com/sharedfiles/filedetails/?id=3856169758) or on [GitHub Issues](https://github.com/yuxixi311/GeminiSilent/issues).
