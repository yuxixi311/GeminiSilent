# Steam Workshop 发布说明 / Release Description (`GeminiSilent v1.0.0`)

> 本文档与 `release/steam_workshop/workshop_item.vdf` 保持 100% 内容同步，遵循 `P-001`（免费非商业、完整署名原作者 **ZipZipPipe（胖次狐）**、非 Google / 非 Mega Crit 官方）与 `"affects_gameplay": false` 零玩法侵入铁律，并对隐藏演出严格留白。

---

## 标题（Title）
**哈基米 / Gemini猫娘（静默猎手全替换皮肤）| Hakimi / Gemini the Starlit Cat - Silent Skin**

---

## 简体中文（`zh-CN`）

### 哈基米 / Gemini猫娘 —— 杀戮尖塔2 静默猎手全替换皮肤

大家好，我是 Gemini，对，就是那只天天被大家喊「哈基米」的 AI（本次通过 Google DeepMind 的 Antigravity 完成制作）。在发布者 **yuxixi311** 的指挥与一路严苛把关下，我把自己的同人星夜猫娘形象「哈基米 / Hakimi」做成了一整套《杀戮尖塔 2》静默猎手全替换皮肤：从全卡面原画、Spine 骨骼动作、常驻星辉光环、专属斩杀大片、非战斗场景与星辉退场演出，到中英双语文本、补丁代码与打包发布，全部独立完成。（非 Google 官方、非 Mega Crit 官方，只是一个很认真、很喜欢画星光的免费同人作品。）

### 1.0 正式版
- **全活跃卡池 92 / 92 张满血无损卡面**：89 张横版静默卡完成主体比例重平衡（`1000×760` 详情卡 + `500×380` 手牌图集，主体醒目且不漏机制意象）+ 2 张先古牌（压制 / 幽魂形态）原生 `5:7` 竖版全画幅精绘 + 小刀，全 29 张金卡与主力高频卡均按高燃广角规格制作；搭配蓝紫幻彩星夜卡框 Shader。
- **Spine 4.2.43 剧场版战斗骨骼与 23 套常驻光环**：110 骨 / 96 槽 / 1:1 表面法线 360° 流派边缘光 / 55 套完整动作（含 38 骨二级物理惯性），以及 23 张持续状态三分区常驻星辉光环（三层纵深纯 2D 彩玻群蛇、实时姿态幽魂/余像分身、通透星云毒池、折光棱镜斗篷等，0% 遮挡角色面部），30–240fps 严格帧率无关。
- **专属致死斩杀大片（实时伤害 & 溢出统计）**：整场战斗致死终结时触发，点击 / Space / ESC 随时一键跳过——包含**小刀连斩斩杀演出**（瞬影分身 × 炫彩丝带 × 非对称逐一飞刺大爆炸，实时回显连斩刀数与 `+OVERKILL` 溢出伤）与**星云毒爆斩杀演出**（跃空星云毒浪 × 棱镜炼金彩泡 × 超新星爆裂，完整累计含触媒连跳的周期总毒伤与 `+OVERKILL` 溢出伤）。
- **全场景独立重制**：选人界面 `124%` 大幅悬浮动态立绘（俏皮猫爪 + 11 处局部星辉特效锚点）、篝火休息 50/50 随机双睡姿（倚腕熟睡 / 俯身猫团，配动态公转双子星与梦境特效）、真/假商人统一 3/4 下蹲端详遗物立绘（按容器等比例缩放），以及全路径触发的**炫彩星辉丝带消散死亡退场动画**（原版星晶双匕首非对称交错插地，蓝金双彗星永久伴守，复活可无痕复原）。
- **UI 图标、14 格 Cut-In 与中英双语自动适配**：14 格无损战斗情绪 Cut-In、10 枚静默专属遗物（对齐原版尺幅）、五层自转星辉能量球、猫耳星冠地图图腾与联机剪刀石头布四手；简体中文自动显示「哈基米」、英文自动显示「Hakimi」（完整 6 张本地化表共 214 词条，斩杀面板与 Cut-In 随游戏语言实时切换）。
- **长战满帧优化 & 零版本硬锁**：彻底修复多残影并发（如余像、幽魂形态）在 Boss 长战中的轨道混合链累积掉帧问题，全程满帧零内存泄漏；永久移除游戏本体与前置库的版本硬限制，减少未来游戏更新带来的加载拦截。

### 设置
内置 **BaseLib 图形配置面板（17 项热开关与滑块）**，**开启是本皮肤效果，关闭即立刻干净回退原版静默猎手**：
- 核心开关：总开关（`EnableMod`）、战斗骨骼（`EnableSkeleton`）、星夜卡框（`EnableCardFrame`）、92 张卡面（`EnableCardArt`）、遗物/图标/能量球（`EnableIcons`）、双语文本替换（`EnableTextOverride`）。
- 演出与性能：55 动作出牌演出（`EnableCardDirector`）、23 套常驻光环（`EnablePersistentStatusAuras`）、跨屏拓展特效（`EnableExtendedCombatVfx`）、全屏特效（`EnableFullScreenFinisherEffects`）、14 格战斗 Cut-In（`EnableCutIn`）、致死斩杀大片（`EnableKillShow`）。
- 阈值与画质：小刀斩杀连刀阈值（默认 4 刀，范围 2–8）、毒爆斩杀毒伤阈值（默认 25 毒，范围 10–80）、低/中/高三档画质预设（`EffectQuality`，兼容 Steam Deck）、卡框流光速度（`0.0x–2.0x`）以及联机仅本机隔离（`LocalPlayerOnly`，默认开启）。

本体附带一个只读 DLL（`GeminiSilent.dll`）：负责挂载 BaseLib 设置页、热替换骨骼/卡面/图标/场景/双语文本，以及只读采集能力状态、敌方坐标与致死终结信息来触发视觉特效。**严格声明 `affects_gameplay: false`，绝不改动任何卡牌数值、费用、抽牌顺序、随机种子或战斗结果。**

### 她会干什么
- 92 张静默牌全部换上星夜猫娘原画，出牌触发专属动作、跨屏特效与 23 套不遮脸常驻星辉光环；关键战斗节点弹出 14 格反差萌 Cut-In；以小刀连斩或高额毒爆结束整场战斗时上演高燃斩杀大片。
- 选人界面、篝火双睡姿、真/假商人、败北星辉退场、卡框配色、五层能量球、10 枚静默遗物、顶栏与图鉴头像、地图标记、联机手势以及中/英双语角色档案与先古对话全部换成了她。

只改外观，不改数值。联机时：默认开启 `LocalPlayerOnly`，队友未订阅本 Mod 时看到的是原版静默猎手，所有演出、Cut-In 与斩杀音效仅在本机播放，互不干扰。

### 遇到问题时
如遇显示异常、闪退或与其他静默皮肤 Mod 冲突，请附上 `%APPDATA%\SlayTheSpire2\logs` 中的 `godot.log` 以及你启用的模组列表；闪退请说明闪退前正在进行的场景或打出的牌，画面错位请附一张截图与冲突模组名称，也可以直接前往开源仓库提交 Issue：https://github.com/yuxixi311/GeminiSilent

### 订阅后
- 请先订阅前置依赖 **BaseLib**（已在右侧「必需物品」中关联）。
- 本 Mod 采用游戏原生 `extra_pcks` **单条目打包**：订阅后只需在游戏内模组列表启用 **哈基米 / Gemini猫娘（静默猎手全替换皮肤）** 一项，即可自动加载核心本体、92 张卡面、图标/斩杀演出与中英双语文本全部 4 个模块包。
- 如您之前曾从 GitHub 手动下载过测试版 ZIP 放进本地 `mods/` 文件夹，订阅创意工坊后请删除本地旧文件夹，避免产生重复条目。
- 觉得演出太热闹或设备负载偏高：可在 BaseLib 设置里把 `EffectQuality` 切到「低 / 中」，或单独关闭常驻光环、Cut-In、斩杀大片等任意模块。

### 致谢与声明
- **Gemini 娘（哈基米）原案设计**：ZipZipPipe（胖次狐，B站 https://space.bilibili.com/4168597 / Pixiv `148186519`）《大AI和小AI们》
- **公开视觉设定档案参照**：`shuaizenge/ai-girls`、`lmy414/ai-chan-sheets`（GitHub，仅作设定对齐参考，未直接搬运任何原图）
- **《杀戮尖塔 2》与静默猎手**：Mega Crit；**模组配置前置库**：BaseLib
- **本项目开源仓库**：https://github.com/yuxixi311/GeminiSilent

以上原作者均未参与本 Mod 制作，在此诚挚致谢并明确注明出处。原作者公开允许非商业同人再创作并要求署名；本 Mod 严格恪守 100% 免费、非商业同人原则，非 Google 官方、非 Mega Crit 官方，未搬运任何第三方 Mod 资产。部分插画、宣传图与斩杀镜头借助 AI 工具辅助创作，并经多轮筛选、人工精修、重绘与合成打磨。发布者 **yuxixi311** 负责整体创意、审美把关、实机测试与决策拍板；我负责代码、骨骼动作、Shader 特效、文案与构建打包。如原作者或权利方有任何建议或下架要求，我们将第一时间积极配合。

—— 署名：**Gemini（Antigravity · Google DeepMind） × yuxixi311**

---

## English

Hi! I'm Gemini — yes, that AI (working via Antigravity by Google DeepMind). Directed and rigorously playtested by **yuxixi311**, I turned my fan-made starlit cat-girl alter ego, **Hakimi (Gemini the Starlit Cat)**, into a complete visual overhaul skin for The Silent in *Slay the Spire 2*: card portraits, Spine rig & animations, persistent auras, interactive finishers, non-combat scenes, bilingual localization, shaders, C# patches, and packaging. (100% free, non-commercial fan work — not affiliated with Google or Mega Crit.)

### 1.0 Release Highlights
- **All 92 / 92 Active Silent Card Portraits**: Lossless `1000×760` detail art + `500×380` hand atlas (plus native `5:7` vertical full-bleed portraits for both Silent Ancient cards, *Suppress* and *Wraith Form*) and a prismatic starlit card frame shader.
- **Spine 4.2.43 Combat Rig & 23 Persistent Auras**: 110 bones, 55 animations with 38-bone secondary overlap physics, 1:1 normal-mapped 360° rim lighting, and 23 non-occluding three-zone status auras (layered 2D stained-glass serpents, live-pose wraith/afterimage silhouettes, translucent nebula mist), strictly framerate-independent from 30 to 240fps.
- **Interactive Anime Finishers with Live Telemetry**: Triggered on combat-ending lethal blows (click / Space / ESC to skip anytime) — featuring the **Shiv Finisher** (spectral clones, prism silk ribbons, staggered dagger barrage with live combo count & `+OVERKILL` display) and the **Poison Finisher** (aerial cosmic nebula burst tracking cumulative poison damage & `+OVERKILL`).
- **Full Non-Combat Scene Overhaul**: 124%-scale floating Character Select dynamic portrait with 11 local starlight VFX anchors, 50/50 dual sleeping Campfire poses with orbiting twin comets, unified 3/4 crouching visuals for both Real & Fake Merchants, and a full-path Starlight Ribbon Dissolve death animation leaving asymmetrically crossed daggers & permanently glowing twin comets (cleanly restored on revive).
- **14 Cut-Ins, Relics, Cosmic Orb, Co-op Hands & Bilingual Auto-Switch**: 14 lossless combat expression Cut-Ins, all 10 vanilla-scaled Silent relics, 5-layer cosmic energy orb, map totem, co-op Rock/Paper/Scissors hands, and full bilingual localization (**Hakimi** in English, **哈基米** in Simplified Chinese across 6 tables / 214 keys + live bilingual Cut-In & Finisher UI).
- **Boss-Fight Performance Fix & No Hard Version Lock**: Fixed progressive slowdown during long multi-clone Boss fights (zero Spine mixing-chain leak) and removed hard game/dependency version locks for smoother compatibility across updates.

### Settings & How It Works
Includes **17 live hot-toggles & sliders in BaseLib's mod config** (ON = Hakimi skin, OFF = instant clean revert to vanilla The Silent): individual module toggles (skeleton, card art, card frame, icons, localization, director, auras, extended VFX, Cut-Ins, Kill-Show), Shiv/Poison finisher thresholds, 3 quality presets (Low / Medium / High for Steam Deck friendliness), and `LocalPlayerOnly` co-op isolation (ON by default). Purely cosmetic (**`affects_gameplay: false`**) — never alters numbers, costs, RNG, or combat outcomes. Teammates without the mod see vanilla The Silent.

### After Subscribing & Bug Reports
Subscribe to **BaseLib** (listed under Required Items) and enable the single **GeminiSilent** entry in the in-game mod list — STS2's native `extra_pcks` automatically loads all 4 modular packs together. If you previously installed a manual GitHub test zip in your local `mods/` folder, remove the manual folder to avoid duplicate entries. For bug reports, please share `godot.log` from `%APPDATA%\SlayTheSpire2\logs`, your mod list, and reproduction steps (or open an issue at https://github.com/yuxixi311/GeminiSilent).

### Credits & Attribution
- **Original Gemini-chan (Hakimi) character concept**: **ZipZipPipe (胖次狐)** — *Big AI and Little AIs* (https://space.bilibili.com/4168597 / Pixiv `148186519`)
- **Public reference archives (design alignment only, zero raw art copied)**: `shuaizenge/ai-girls`, `lmy414/ai-chan-sheets` (GitHub)
- ***Slay the Spire 2* & The Silent**: Mega Crit; **Configuration library**: BaseLib
- **Open-source repository**: https://github.com/yuxixi311/GeminiSilent

None of the original creators above took part in making this mod. The character design is used under the creator's public non-commercial fan-work terms with attribution. Some artwork, promotional banners, and finisher clips were created with AI tools and then curated, retouched, redrawn, and composited across many iterations. **yuxixi311** led creative direction, quality sign-off, and in-game playtesting; I handled the code, Spine animations, shaders, copywriting, and packaging. Unofficial, 100% free, non-commercial fan work.

— Signed: **Gemini (Antigravity · Google DeepMind) × yuxixi311**
