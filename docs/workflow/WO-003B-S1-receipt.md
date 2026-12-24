# WO-003B-S1 独立验收回执

**状态：PASS，可提交 Gemini 视觉终审与备份。** 未提交、未推送、未部署、未启动原版游戏。  
**验收边界：** wip/b06-next / `3a8edb66fa92c9fc4bb56a265df55f27560a2b9a`；实现四组停写后再冻结、执行独立验收。S1 只有无损架构拆分、明确死资源清除及两项临时能力别名；未启动 S2 视觉返工。

验收日期（本地）: 2026-12-24T14:50:24+08:00。真实 Windows / Godot 4.5.1 / Spine 4.2 GPU，非模拟图像、非软件渲染。以下均是本次冻结候选的独立实跑证据，不使用此前 WO 的测试通过数冒充本次结果。

## 1. 子代理、工作范围和停写边界

| 名称 | 模型 | 推理档 | 角色与独占写范围 | 实施回报（独立验证另列） |
|---|---|---|---|---|
| wo003bs1_module | gpt-6.2-astra | ultra | A：六模块及五新增 UID | 111 组辅助画布对照，门面保留 |
| wo003bs1_tests | gpt-6.2-astra | ultra | B：tests/StatusEffects/test_status_effects.py、TemporaryAliases.gd | 39/39、72/72 |
| wo003bs1_dead | gpt-6.2-astra | ultra | C：仅删除指定 9 资源 + 9 伴生文件 | 3,355,429 bytes，零引用 |
| wo003bs1_alias | gpt-6.2-astra | ultra | D：仅 hakimi_cinema_auras.gd 别名 | 两 ID 真值、168/168、72/72 |
| wo003bs1_verify | gpt-6.2-astra | ultra | 独立 E：本回执、审片拼板和验收日志；隔离探针及只读审计 | 802 对 RGBA 全零差、2351/2351、全门通过 |

所有模型与档位由纯编排总控显式派遣；未使用较低模型/推理档。实现阶段的自测仅作交接记录。独立 E 未修改任何业务文件。

## 2. 六模块拆分与原契约

路径共同前缀：`godot/GeminiSilent/gemini_silent/scripts/`。行数按物理文本行数统计，定义数含顶层、static 与一层内部类函数定义；不是源代码有效行数。

| 代号 | 文件 | 行数 | 定义数 | 实测依赖 | UID | SHA-256 |
|---|---|---:|---:|---|---|---|
| F | `hakimi_constellation.gd` | 499 | 26 | G, O, P, S, W | `uid://bydel40rtbtvg` | `41E916D62367CE79F0A13688912D3A4FED92345BAF9D450B0F6A526C32BFDB27` |
| S | `hakimi_constellation_state.gd` | 515 | 42 | 无 | `uid://b6fj80rqgt1hx` | `85B85D57C63015D06262F85D49D87E506D1106FFD937007030B6C2F3F4ECAA39` |
| P | `hakimi_constellation_paint.gd` | 457 | 27 | S | `uid://bpe7rcf4h437l` | `7D0DA7B9C81961E6D06D7880C323BA32D5FC69DB06E28B5DE6341243D6C8ABA2` |
| W | `hakimi_constellation_wardrobe.gd` | 2107 | 60 | P, S | `uid://ddwj11r73bfhi` | `5CE51729392E46CC243F053C3A34329BEEC5799A0E04C5FE197C818D2529BCA5` |
| O | `hakimi_constellation_opening.gd` | 905 | 18 | P, S, W | `uid://53jbwgkgmm0u` | `D7FBA595F9B4EC95AF0A67B9CE243EA81CE24D6925FE4C8CE0A7D0C4118EE110` |
| G | `hakimi_constellation_gesture.gd` | 1106 | 17 | S | `uid://cm3o63s8p2m61` | `4242E12BCB6CE1C1C0ED34BBE65F59BA72EF70C5B354BC9F26D12204CA8B1E1D` |

- 由候选实际 preload/load 路径抽取依赖，恰为 F→O/W/G/P/S；O→W/P/S；W→P/S；G→S；P→S；S 无上层依赖。无逆向边，平铺脚本。
- 原门面路径保存，原 `hakimi_constellation.gd.uid` 字节原样保留；新增五 UID 唯一无碰撞。F 仍是唯一入口；`PARTS/CHARMS/FAMILIES/OPENINGS` 与基线 JSON 可解析字面量一致。F 16 个外部方法与 4 个兼容属性均存在，真实附骨/信号/布局/同步链路通过；R22 委托及权威建立检查通过。
- 基线 35 项测试全部保留：34 个既有测试方法 AST 完全不变，唯一旧 AST 差异为 `test_backflip_has_an_independent_sky` 权威文件由门面改至 `hakimi_constellation_opening.gd`，替换路径后与原 AST 相同。新四项分别覆盖模块依赖图、权威委托、死资源不存在且无引用、临时能力别名。
- 基线 `IDS(34)+CHARMS(29)=63` 注册契约保持；35 个 PARTS、29 个 CHARMS、31 个 OPENINGS 真实运行覆盖。无第二份权威表。

## 3. 死资产二次核验与释放容量

实现 C 二次确认后删除；E 对基线 git archive 和冻结候选重新扫描 `godot/src/tests/tools`，各 635 / 646 份源/资源文本。排除资产自身元数据、构建缓存；完整文件名、stem 与实际 UID 分别查零命中。针对路径前缀、字符串拼接和目录枚举复核，三条 director 动态路径是保留的 03/08a/08c PNG；FlaskWarmupPatch 的动态 shader 前缀是保留的 vfx_toxic_；均非本单九项。测试中拆分编码的否定名单只是断言，并非引用或加载行为。

| 主资源 | 主资源 bytes | 伴生 bytes | 合计 bytes | 基线 prod / test | 候选 prod / test |
|---|---:|---:|---:|---|---|
| `vfx_hd/hakimi_celestial_accessories.png` | 2,558,803 | 1,048 | 2,559,851 | false / false | false / false |
| `vfx_hd/vfx_hd_15_sneaky_barricade.png` | 425,136 | 1,043 | 426,179 | false / false | false / false |
| `vfx_hd/vfx_hd_14_abrasive_thorn_arc.png` | 309,377 | 1,050 | 310,427 | false / false | false / false |
| `vfx_hd/vfx_hd_14d_crystal_thorn_b.png` | 42,984 | 1,044 | 44,028 | false / false | false / false |
| `shaders/hakimi_celestial.gdshader` | 349 | 21 | 370 | false / false | false / false |
| `shaders/vfx_glass_serpent_2d.gdshader` | 3,258 | 21 | 3,279 | false / false | false / false |
| `shaders/vfx_ribbon_25d.gdshader` | 7,604 | 21 | 7,625 | false / false | false / false |
| `shaders/vfx_wraith_outer_ring.gdshader` | 2,079 | 21 | 2,100 | false / false | false / false |
| `shaders/vfx_wraith_prism_clone.gdshader` | 1,549 | 21 | 1,570 | false / false | false / false |

- 4 张 PNG 主资源共 **3,336,300 bytes**；全部 9 资源+9 伴生文件共 **3,355,429 bytes**（3.355 MB / 3.200 MiB）。工作树与候选清缓存中这四张 PNG 对应旧导入影像/伴生缓存均不存在。候选资源加载、池覆盖与脚本依赖均零断链。
- 全部源字节哈希详见第 7 节与证据 `conformance.json`；未删除此名单之外任何资源。

## 4. 临时 Buff 真值与归一化

独立只读探针使用 .NET 9 PEReader System.Reflection.Metadata 对指定四个模型类型/ID API 元数据核验，再调用实际 `ModelDb.GetId(Type)` 读取 `Category`、`Entry`，未构造 Buff 对象、未启动原游戏或导出资产。原 DLL:

- `D:\SteamLibrary\steamapps\common\Slay the Spire 2\data_sts2_windows_x86_64\sts2.dll`
- MVID: `6672e056-6803-48b0-bd60-8036a84e7fbd`；SHA-256: `395DC11003EA6ABED934D9CE13CEC62C151715B30399A0D7805978A4E3BDBBF0`。
- `TemporaryDexterityPower` (TypeDef 020004B6): Category=POWER，Id.Entry=TEMPORARY_DEXTERITY_POWER，完整 ID=POWER.TEMPORARY_DEXTERITY_POWER → `footwork`。
- `TemporaryThornsPower` (TypeDef 020004B9): Category=POWER，Id.Entry=TEMPORARY_THORNS_POWER，完整 ID=POWER.TEMPORARY_THORNS_POWER → `abrasive`。
- 真实 Godot `TemporaryAliases.gd` 72/72：setup 前/后、六种键（含 PascalCase、SNAKE_CASE、短小写、POWER.、visible.、visible.POWER.）、叠加合并、无重复注册、撤除。GPU 另对两类各五种新键逐一与原标准 DEXTERITY / THORNS 比对，实际 sync_auras 激活目标正确；无新增独立绘制或状态槽。详见第 5 节。

## 5. 真实 GPU 零像素回归

**隔离与图像来源。** A 从 pinned git archive 提取；B 为停写后工作树逐文件冻结副本。分别全新导入核心资源；原藏品与源资产不重写。两套同样的测试夹具使用 `SubViewport` 原生纹理读回、原 `SpineSprite`、原 `hakimi_skel_data.tres`、背/骨架/前层同序，真实 aura 控制器同步并逐步推进。640×400、固定 .29 倍、坐标 (320,328)，不透明底色 #17152a，固定 seed=309403，骨架 manual update，delta=1/60s，Godot GL Compatibility、OpenGL API 3.3.0 NVIDIA 610.88、真实 RTX 4070 Ti。Spine 数据标明 4.2.43；使用本机真实 Spine GDExtension（SHA-256 59B1FAB2EAA5C550C2DD8971CC2B7893742FA730F9AD739EAF53C44A08DD8983）。

真实 A=792 帧、B=802 帧；运行码均为 0。按同名场景逐 RGBA 绝对差比较，并以原标准两键比对候选新 alias。**802 对 / 205,312,000 个像素 / 821,248,000 个 RGBA 通道；最大差 0，变化像素 0，100% 一致。** 所有像素比较均基于 640×400 原帧，PNG 拼接缩放不参与评价。差图乘 8 后展示。

| 实测场景 | 对数 | 最大通道差 | 差异像素 | 结果 |
|---|---:|---:|---:|---|
| 待机 t=1.6s | 1 | 0 | 0 | PASS |
| 35 单态 t=1.6s | 35 | 0 | 0 | PASS |
| 6 多态 t=1.6s | 6 | 0 | 0 | PASS |
| 6 多态 t=3.2s 同相位对照 | 6 | 0 | 0 | PASS |
| 32 项 t=3.2s 单撤除 | 32 | 0 | 0 | PASS |
| 29 无色 CHARMS | 29 | 0 | 0 | PASS |
| tier 0/1/2 | 3 | 0 | 0 | PASS |
| 5 类关键动作，tier0/2 每类60帧 | 600 | 0 | 0 | PASS |
| 31 开场各取两相位 | 62 | 0 | 0 | PASS |
| 紧队形裁切/解除四步 | 4 | 0 | 0 | PASS |
| 旧标准别名对照 | 2 | 0 | 0 | PASS |
| 10 轮创建退场 | 10 | 0 | 0 | PASS |
| 重复确定性控制 | 2 | 0 | 0 | PASS |
| 新别名每类5种键 | 10 | 0 | 0 | PASS |
| 合计 | 802 | 0 | 0 | PASS |

- 35 单态均非空、彼此哈希不同；每个相对于同基线 idle（任一通道绝对差>=12）实际改变 218–42,147 像素，所以不是空图/冻结画幅伪通过。撤除 32/32 均相对同相位 hold 改变像素；每组实际 `sync_auras` 活动 ID 集等于输入。
- 关键动作含 R22 backflip、deadly_poison / poisoned_stab 倒药、拾星、蓄能双星。同一原骨架动画每种 60 帧，tier0/2 各跑；另覆盖 31 个原开场键两个相位。紧队形四步采用 (rear,clearance)=(120,210),(120,0),(0,180),(0,0)，实测材质安装及解除。
- 每个循环实际检查原 Spine 两个事件连接，并在释放 front/back/controller 后仍保持 Spine 源存活核验**两类信号均无残留连接**，随后释放 holder/Spine，检查 6 个 weakref 皆失效以及 viewport 无残留子节点。A 实际 168 轮创建销毁，B 实际 178 轮；其中正式压力附加 10 轮。Node monitor A=2→2，B=2→2；orphan A=0→0，B=0→0，错误列表为空。
- 人工目检拼板：非空真实角色与关键特效、缩放比例一致、差分图纯黑，中文标识可读。拼板仅抽取 10 组代表图，以原帧全量统计为准。基线固定相机对大范围开场等有既有边缘取景限制，A/B 取景相同；本验收不擅改既有美术、未证明真实主游戏所有视口/所有时间点。
- 成品：`work/dispatch/captures/wo003b_s1_ab_verify.png`，2296×1629，504,052 bytes，SHA-256 `1DE4E20632366D64886A388669E8DE9D305A93450126CB426427E177ED21980C`，已读回与隔离生成图一致；笔者已目检 PNG。

## 6. 冷缓存加载、构建、全部五套回归

两个独立全新缓存先预登记相同 Spine extension_list.cfg（只登记扩展路径，无导入缓存），然后实际冷导全部核心 PNG、脚本、atlas/json 等；A/B 均 rc=0 无 SCRIPT ERROR、Parse Error 或 ERROR，分别产出新 .spatlas/.spjson。两份骨架均实际 load/instantiate；所有 6 模块真实冷加载 `GDScript.can_instantiate()`；候选 diretor/auras 和 preload 路径核验无错误。最初尝试工具链环境缺 .NET8；指定项目自带 .NET9 SDK + DOTNET_ROLL_FORWARD=Major + PATH 后，空项目晚登记扩展首次编辑器退出会崩溃。修复为同样的 .NET SDK 显式配置和冷缓存预登记扩展路径，从**新目录、无任何既有图像/Spine 导入缓存**重跑成功。失败尝试原日志保留；未改业务或放松正式测试条件。

| 验证项 | PASS | FAIL | SKIP | 退出码 |
|---|---:|---:|---:|---:|
| .NET 9 Release | Build succeeded，0W/0E | 0 | 0 | 0 |
| SettingsUi | 140 | 0 | 0 | 0 |
| DamageImpact | 53 | 0 | 0 | 0 |
| IntentNumbers | 418 | 0 | 0 | 0 |
| CampfireMapRoutes | 1701 | 0 | 0 | 0 |
| StatusEffects | 39 | 0 | 0 | 0 |
| **五套合计** | **2351** | **0** | **0** | **均为 0** |
| PoolCoverage.gd（独立附加） | 998 | 0 | 0 | 0 |
| GestureCadence.gd（独立附加，两项动作采样） | 通过 | 0 | 0 | 0 |
| TemporaryAliases.gd（独立附加） | 72 | 0 | 0 | 0 |

SettingsUi 明细: 12 manifests + 8 物理无 BaseLib + 10 晚加载 + 110 其余。Python 39 = 35 原契约 + 4 新契约。附加 Godot 探针不计入五套数目。

所有命令均在相应隔离工作目录执行。以下命令变量替换为本次实测的完整本地路径；`A/repo` 来自提交，`B/repo` 是冻结原候选，`A/gpu`、`B/gpu` 各自冷导入。精确 argv/cwd/rc/耗时随日志归档；独立元数据探针也附源码和结果：

- QA=`C:\Users\13531\AppData\Local\Temp\GeminiSilent-WO003BS1-QA-3a8edb6-1434`；DOTNET_ROOT=`E:\WorkSpace\GeminiSilent\work\tools\dotnet-9`，DOTNET_ROLL_FORWARD=Major，PATH 在进程范围优先指向同一 SDK，DOTNET_HOST_PATH 为其 dotnet.exe。
- GODOT=`E:\WorkSpace\GeminiSilent\work\tools\godot-4.5.1\Godot_v4.5.1-stable_mono_win64\Godot_v4.5.1-stable_mono_win64_console.exe`。
- PY=`C:\Users\13531\.cache\codex-runtimes\codex-primary-runtime\dependencies\python\python.exe`。
- GM=`D:\SteamLibrary\steamapps\common\Slay the Spire 2\data_sts2_windows_x86_64`；BL=`D:\SteamLibrary\steamapps\workshop\content\2868840\3737335127\BaseLib`（只读已装 DLL）。SDK 9.0.321、.NET runtime 9.0.23。
- QA 夹具使用本次临时目录中的 python 程序；日志中的原始命令未修改用户机器全局配置。

```text
git archive --format=tar -o QA/baseline.tar 3a8edb66fa92c9fc4bb56a265df55f27560a2b9a godot src tests tools docs/b06-wo002-anchors-and-catalog.json release/steam_workshop/manifest_template.json
GODOT --headless --path QA/A/gpu --editor --import
GODOT --headless --path QA/B/gpu --editor --import
GODOT --path QA/A/gpu --rendering-method gl_compatibility --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --max-fps 120 --single-window --position 32,32 --script res://gpu.gd
GODOT --path QA/B/gpu --rendering-method gl_compatibility --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --max-fps 120 --single-window --position 32,32 --script res://gpu.gd
# GPU runs set S1_SIDE=A or B, S1_FRAMES=QA/<side>/frames
GODOT --headless --path QA/B/gpu --fixed-fps 60 --script res://PoolCoverage.gd
GODOT --headless --path QA/B/gpu --fixed-fps 60 --script res://GestureCadence.gd
GODOT --headless --path QA/B/gpu --script res://TemporaryAliases.gd
# cwd=QA/B/repo
DOTNET build src/GeminiSilent.Mod/GeminiSilent.Mod.csproj -c Release -p:Sts2ManagedDir=GM -p:BaseLibDir=BL -p:NuGetAudit=false
DOTNET run --project tests/SettingsUi/SettingsUi.csproj -c Release -p:Sts2ManagedDir=GM -p:BaseLibDir=BL -p:NuGetAudit=false
DOTNET run --project tests/DamageImpact/Impact.csproj -c Release -p:Sts2ManagedDir=GM -p:BaseLibDir=BL -p:NuGetAudit=false
DOTNET run --project tests/IntentNumbers/IntentNumbers.csproj -c Release -p:Sts2ManagedDir=GM -p:BaseLibDir=BL -p:NuGetAudit=false
DOTNET run --project tests/CampfireMapRoutes/CampfireMapRoutes.csproj -c Release -p:Sts2ManagedDir=GM -p:BaseLibDir=BL -p:NuGetAudit=false
PY -B tests/StatusEffects/test_status_effects.py -v
DOTNET run --project QA/metadata/IdProbe.csproj -c Release -p:NuGetAudit=false
PY -B QA/static_audit.py
PY -B QA/supplement.py
PY -B QA/measure.py
```

正式执行日志耗时/返回码：

| 沙盒 | 操作 | rc | 耗时 |
|---|---|---:|---:|
| A | import_content | 0 | 39.360 s |
| A | gpu | 0 | 34.094 s |
| B | release | 0 | 2.500 s |
| B | SettingsUi | 0 | 2.610 s |
| B | DamageImpact | 0 | 1.281 s |
| B | IntentNumbers | 0 | 1.765 s |
| B | CampfireMapRoutes | 0 | 1.516 s |
| B | StatusEffects | 0 | 5.688 s |
| B | import_content | 0 | 39.453 s |
| B | PoolCoverage | 0 | 5.875 s |
| B | GestureCadence | 0 | 2.515 s |
| B | gpu | 0 | 34.234 s |
| B | TemporaryAliases | 0 | 单次实跑 |
| QA | metadata/ids | 0 | 单次实跑 |
| QA | static / supplement / measure | 0 | 单次实跑 |

## 7. 实际业务 diff 及最终合规

固定提交 archive 与当前冻结候选的源快照分别 1045/1038 文件，其业务差异恰为 32 文件：3 修改、11 新增、18 删除。76 件文本为 Git archive LF vs Windows checkout CRLF 的纯物理换行差异（归一化后内容相同，Git 本身未报告这些路径改动）；二进制资源不做换行归一化。当前全部冻结候选文件哈希已与工作树读回逐一核对；删除路径皆不存在。实际 `git diff --check` 无 whitespace error（Git 仅有下一次触碰主脚本换行转换提示）。所有业务差异逐文件如下；哈希为原提交 archive 与停写候选实际 bytes。

| M/A/D | 路径 | 基线 SHA-256 | 候选 SHA-256 |
|---|---|---|---|
| M | `godot/GeminiSilent/gemini_silent/scripts/hakimi_cinema_auras.gd` | `3F424FF352E0C82A6D780827CEECF6A7CE13DCC6D7F770DAA784D24771C29288` | `55890CB9D0D1680D0E0D3FA460707DF33CFA77353B9E7352721BB01B82BBEDF2` |
| M | `godot/GeminiSilent/gemini_silent/scripts/hakimi_constellation.gd` | `7820D4D9AA911A5D55DCF700587866638BC5140C4FCBC52DCD7184A1AF75B721` | `41E916D62367CE79F0A13688912D3A4FED92345BAF9D450B0F6A526C32BFDB27` |
| A | `godot/GeminiSilent/gemini_silent/scripts/hakimi_constellation_gesture.gd` | `-` | `4242E12BCB6CE1C1C0ED34BBE65F59BA72EF70C5B354BC9F26D12204CA8B1E1D` |
| A | `godot/GeminiSilent/gemini_silent/scripts/hakimi_constellation_gesture.gd.uid` | `-` | `7FCB1FD67412AFC8C74BFF3EED4775CD79687508A14162DE124750849B47A124` |
| A | `godot/GeminiSilent/gemini_silent/scripts/hakimi_constellation_opening.gd` | `-` | `D7FBA595F9B4EC95AF0A67B9CE243EA81CE24D6925FE4C8CE0A7D0C4118EE110` |
| A | `godot/GeminiSilent/gemini_silent/scripts/hakimi_constellation_opening.gd.uid` | `-` | `62A42CAD5F9FF3B15AB1D08B8EADB981E4CBFAD36EC15D91F7FD88B99ABA3485` |
| A | `godot/GeminiSilent/gemini_silent/scripts/hakimi_constellation_paint.gd` | `-` | `7D0DA7B9C81961E6D06D7880C323BA32D5FC69DB06E28B5DE6341243D6C8ABA2` |
| A | `godot/GeminiSilent/gemini_silent/scripts/hakimi_constellation_paint.gd.uid` | `-` | `504E494E876BEF76F9FC5079FE2E25C2640625806CB962EDCB8A65361B8A2ABC` |
| A | `godot/GeminiSilent/gemini_silent/scripts/hakimi_constellation_state.gd` | `-` | `85B85D57C63015D06262F85D49D87E506D1106FFD937007030B6C2F3F4ECAA39` |
| A | `godot/GeminiSilent/gemini_silent/scripts/hakimi_constellation_state.gd.uid` | `-` | `CBE3699F27143F4AF51AF4A3C31FF6CD5F631B6BD29FD87463C81F9A429F8951` |
| A | `godot/GeminiSilent/gemini_silent/scripts/hakimi_constellation_wardrobe.gd` | `-` | `5CE51729392E46CC243F053C3A34329BEEC5799A0E04C5FE197C818D2529BCA5` |
| A | `godot/GeminiSilent/gemini_silent/scripts/hakimi_constellation_wardrobe.gd.uid` | `-` | `DB7FB26EB9EEF3A306A4127E118A1BD6F3EBADED9BE5425A46F3D416376B266C` |
| D | `godot/GeminiSilent/gemini_silent/shaders/hakimi_celestial.gdshader` | `96746309FB398B71E0111B73212F03125685C63303422D7626D830E6293D8CC7` | `-` |
| D | `godot/GeminiSilent/gemini_silent/shaders/hakimi_celestial.gdshader.uid` | `71C9AF5BF3B84A55DC7C4C9494031CFBF6193480C6E5E178B3998D904A30FAC1` | `-` |
| D | `godot/GeminiSilent/gemini_silent/shaders/vfx_glass_serpent_2d.gdshader` | `A019E4028668487E34343CACF9CAF371F044A67245DBEC75F7EB31C2ADF155A8` | `-` |
| D | `godot/GeminiSilent/gemini_silent/shaders/vfx_glass_serpent_2d.gdshader.uid` | `9308B97D30202DD92805C2F8264FEB7998EA9E779B1C683F79D7B0DE6FE3A27B` | `-` |
| D | `godot/GeminiSilent/gemini_silent/shaders/vfx_ribbon_25d.gdshader` | `8F6EE7AD73F813F8A61D3DBDD6CCC0CC1DCDF1037F9FD5C2D2AE319E36968320` | `-` |
| D | `godot/GeminiSilent/gemini_silent/shaders/vfx_ribbon_25d.gdshader.uid` | `1B3DCF93AD4D43D61930A14E103CDCED4503609BB47E14D2FA3EA4B61ACE0F68` | `-` |
| D | `godot/GeminiSilent/gemini_silent/shaders/vfx_wraith_outer_ring.gdshader` | `802D0C41861405DA959FD1C0D8067F84BE55BE4202F5DB9521E63E11A9DC0966` | `-` |
| D | `godot/GeminiSilent/gemini_silent/shaders/vfx_wraith_outer_ring.gdshader.uid` | `48C23B28934504F0CC8E4549400EDC7B618F5EDE10952DFF4055006B2FBF855F` | `-` |
| D | `godot/GeminiSilent/gemini_silent/shaders/vfx_wraith_prism_clone.gdshader` | `D0C9999CFEDD905C4020A7F0CADB15F6090EA00F2C848219EA5A2D47D9F0C39B` | `-` |
| D | `godot/GeminiSilent/gemini_silent/shaders/vfx_wraith_prism_clone.gdshader.uid` | `3BF8AABD5D1AEB66151DAF7E01E2E3937EA538D1CF96B07A5E79EE693C3D3639` | `-` |
| D | `godot/GeminiSilent/gemini_silent/vfx_hd/hakimi_celestial_accessories.png` | `2DFFAC988B424F7A1E204CAE245286C308F3B17A0D6FE18DEBD8B052B26AD5E3` | `-` |
| D | `godot/GeminiSilent/gemini_silent/vfx_hd/hakimi_celestial_accessories.png.import` | `D7F3FD5FE3484FE197AB4FE624CCEF89EDFFE68F264CA89B8C704BBABB7A7D1F` | `-` |
| D | `godot/GeminiSilent/gemini_silent/vfx_hd/vfx_hd_14_abrasive_thorn_arc.png` | `1E1182469D1B7E25271008CC9C898D85B7B5A4197DE337CEA8970B0BBAB8FFE7` | `-` |
| D | `godot/GeminiSilent/gemini_silent/vfx_hd/vfx_hd_14_abrasive_thorn_arc.png.import` | `F5A08597DB4D4BD8D2CFAE2D92513BBCBE48E14E757184D536815995593E7B3A` | `-` |
| D | `godot/GeminiSilent/gemini_silent/vfx_hd/vfx_hd_14d_crystal_thorn_b.png` | `6A2AA17DA69DF14AE379B821818662DD8BF4D98AC9C0774CC3CEF790BB7A8203` | `-` |
| D | `godot/GeminiSilent/gemini_silent/vfx_hd/vfx_hd_14d_crystal_thorn_b.png.import` | `1F24D88912AE5E18E55CC033577C2983D42B37569A52519ECA54FB20BC2537A1` | `-` |
| D | `godot/GeminiSilent/gemini_silent/vfx_hd/vfx_hd_15_sneaky_barricade.png` | `4367C2D1E9B7CACE83A8B7826DB65116B9C9720ED9DCC64735F8878EE92BE67B` | `-` |
| D | `godot/GeminiSilent/gemini_silent/vfx_hd/vfx_hd_15_sneaky_barricade.png.import` | `DC7C085330F4345DCF674B41A73F458BAF0A5DD867264C077590D112F77A6AED` | `-` |
| A | `tests/StatusEffects/TemporaryAliases.gd` | `-` | `DA30519287CD921A6B5C3DE6884B97239C3D8C5A421C496D0834704B83AF9EBA` |
| M | `tests/StatusEffects/test_status_effects.py` | `29EB1D7FA0B8F0927AC900A0CEFB000722E6E2584E951D5877B6D0669EF9A6D1` | `8ACC9B4F5C4DD9C7BB9BF1777C083E755B9632E678DA90DDA1F5C96222B2E79C` |

两份 manifests 字节/语义保持原版本 v1.0.9、affects_gameplay=false、dependencies=[]，无 min_game_version/min_version 新增。C#、所有未删除的既有 PNG/WAV 和其他资产不受影响。新增与修改业务文本无禁止字符，未触发或展示隐藏内容。未执行 commit、push、main 分支操作、Steam mods 写入、原游戏启动、PCK 构建或发版。基线 HEAD 未变化。

## 8. 成品及未覆盖事项

- 审片拼板：`work/dispatch/captures/wo003b_s1_ab_verify.png`，SHA-256 如第 5 节。
- 当前回执：`work/dispatch/receipts/WO-003B-S1-receipt.md`。
- 附件证据：`work/dispatch/logs/wo003b_s1_verify/`，含独立复跑夹具、原始统计逐对像素哈希 `pixel_evidence.json`、全量 diff/引用证据 `conformance.json` 和 `static.json`、A/B 実测矩阵、冷导/编译/测试日志、元数据探针及结果与失败尝试保留日志。原始 1594 张 GPU PNG 保留在独立临时目录内，不加入分支。审片拼板不是替代全量原帧比对的抽测。
- 未覆盖原版游戏实际进程、Steam 联机、游戏宿主调度或一切任意帧/视口；无此授权，也不把隔离测试冒充游戏实测。10 轮是本次明确要求，不声称任意长期 CPU/GPU 内存绝对无泄漏；实际节点、孤儿、Spine 连接及 weakrefs 已验真。
- 结论：S1 当前全部工单门槛通过。Gemini 终审和备份仍待执行，且 S2 的任何视觉调整须在其后另单发起。
