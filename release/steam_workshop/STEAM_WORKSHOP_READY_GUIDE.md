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
2. **`preview_cover.jpg`**：`1000×1000`（`1:1` 满画幅正方形，零黑边，`420.6 KB < 1 MB` Valve 红线），高饱和亮丽「哈基米」特写主封面（零复用素材）。
3. **`mod_image.png`**：`512×512` 全新原创手绘游戏内 Mod 列表图标（零复用素材）。
4. **附图**。当前条目有六张图，依次为 01_hakimi.jpg、02_cards.jpg、03_combat.jpg、04_expressions.jpg、05_relics.jpg、06_campfire.jpg。旧版五张图清单不再作为线上依据。发布时以实际回读校验为准。
5. **`prepare_workshop_bundle.ps1`**：一键从 `staging/` 组装 `content/` 并完成清单/体积/合规预检（不上传）。
6. **`publish_workshop_draft.ps1`**：安全发布包装脚本（默认 Dry-Run，需显式传入 `-ConfirmUpload` 才触发上传，支持同步写回 `publishedfileid`）。

## 3. 发布与后续小版本增量推送规则（Item ID `3856169758`）
- **正式主页**：https://steamcommunity.com/sharedfiles/filedetails/?id=3856169758 （已绑定在 `workshop_item.vdf` 的 `"publishedfileid" "3856169758"`，严禁清空重建以免丢失既有订阅者）。
- **Steam 审核机制**：
  1. 首次公开发布及后续含 `.dll`/外链的更新会经过 Valve 自动内容检查与 STS2 模组代码安全扫描（通常 **15–60 分钟**，队列拥堵时可能数小时）；**首次审核期间切勿反复重传**，否则会重置排队计时。
  2. 后续发 `v1.0.x` 小版本更新时，既有订阅者在审核通过前会继续无感使用上一个已过审版本，绝不会“断档/失效”。
- **自 v1.0.4 起，每次更新都要写双语预告和反馈邀请**。宣传负责人根据下一批的已定方向拟稿，总控核对演示、改动和两种语言。每个语言区块以 `GeminiSilent v版本号` 开头。各自保留原案署名与非官方声明，最后单独一段，依次写标题、预告和反馈邀请、链接。可参考[本版双语范例](changelog-1.0.4.txt)。
  - 中文用「下一版预告与反馈」，英文用「Up next and feedback」。预告一项玩家能感受到的计划，标明探索性质。避免未定的上线日期、未经验证的效果和隐藏内容。
  - 两段分别邀请订阅者在 Steam 创意工坊评论区（Steam Workshop comments）或 GitHub Issues 报错、建议改进。用一个能回答的具体问题引导留言，最后一行单列 https://github.com/yuxixi311/GeminiSilent/issues 。
  - Steam 和 GitHub 的版本说明取同一审定稿。同步到候选包及预览，改稿新建审查清单，不改旧收据。离线预检会核对双语末段、渠道与链接。总控另审预告内容及语义。
- **增量预检**。运行 `./release/steam_workshop/update_workshop.ps1 -Version $Version -RunId $RunId -ReviewSha256 $ReviewSha256`，参数取自本次审定的构建与收据。默认离线。仅在用户确认当批成果后才可加 `-ConfirmUpload` 更新同一条目。
  - **为什么订阅者会极速收到增量更新？**
    - 默认仅推送 `content/` + `changenote`，**绝不重复追加画廊图**（仅传入 `-ReplaceGallery` 时才会先删旧图再传新图），也避免无谓修改文案外链触发漫长复审；
    - SteamPipe 按 `1 MB` 块级差分上传与分发——如果小版本只改了 `GeminiSilent.dll`（`93 KB`）或 `GeminiSilentText.pck`（`30 KB`），订阅者客户端只需下载百 KB 级增量，并在退出/重启《杀戮尖塔 2》后自动加载新版；
    - 上传后脚本会自动核验线上 `hcontent_file`（Depot Manifest ID）与 `time_updated` 确实递增，证明新版本已入队推送。
- **备用通道（Valve 官方 `steamcmd`）**：可使用 `publish_workshop_draft.ps1 -ConfirmUpload` 通过 `steamcmd +workshop_build_item` 增量更新同一 `3856169758`。

### 每版展示一个看得见的变化

每次小更新先找一个玩家能看懂的画面。优先截当批候选的真实游戏或引擎内录，清楚标明慢放、前后版本及测试场景，不公开隐藏内容。看过原尺寸、缩略图、首帧和压缩效果后，连同中英更新稿交用户签收。纯修复若无合适画面，说明复现条件和结果，避免用无关旧图。各语言最后一段保留下版预告、工坊留言与 GitHub Issues 邀请。

- 工坊使用 [Valve 的附图接口](https://partner.steamgames.com/doc/api/ISteamUGC#AddItemPreviewFile)，图片小于 1 MB，项目按小于 1,000,000 字节核验。优先制作 3–5 秒循环 GIF，静态展示可封装为单帧 GIF。标题图、附图和文字变更说明各自独立。视频接口接收 YouTube 视频 ID，不用它上传 MP4。
- 把 [07_update.gif](showcase/1.0.4/07_update.gif) 放在签收包的 VDF 旁，禁止放入七件游戏文件中。收据的 `workshop_showcase` 是包含 `name` 和 `sha256` 的对象。离线预检核对文件和摘要，确认提交时自动传入 `--update-showcase`。无此字段时沿用旧版纯内容流程。离线验证命令为 `dotnet run --project tests/WorkshopShowcase -- release/steam_workshop/showcase/1.0.4/07_update.gif`，只解码图片、测试图位，不加载 Steam。
- 唯一更新图长期沿用同一文件名。第一次核对已有六张后追加，后续按实际查询到的唯一同名图片索引替换。缺图、顺序变化、文件改名、换后缀或账号不匹配时停止核对。不得为此使用整组替换或改走不带图的备用通道。发布后回读中英页面，核对旧六图与新图、正文及中英更新说明。清单变化无法证明图片已展示，审核中不重复提交。
- GitHub Release 同批附 GIF、可下载 MP4 和安装包，实际确认附件链接可用。保留旧版 Release 的素材。两端都要等本批签收，动图本身不代表已经发布。
