# WO-001 验证回执 | GeminiSilent
**状态：BLOCKED（玩家缺库入口）；A 入口与 B 文档已交付，C 构建、自动化回归及本次 diff 审计通过。不作整单验收，不发布。**
核验：2026-12-23，DESKTOP-UETTH13，隔离工作树 `C:\Users\13531\.codex\worktrees\gs-b06-next\GeminiSilent`，`wip/b06-next`。C 全文读取 WO 与项目 AGENTS，未切分支。HEAD `b2bfaa067a971e470e2f76fb912a67007168566f`；`git merge-base --is-ancestor 9cb1b4b HEAD` 返回 0，相差 1 个派单提交。A/B 预读时工作树干净。

## 1. 签收门槛：为什么用例全绿仍被阻断
- C 复读两个未动的实际输入：`godot/GeminiSilent/GeminiSilent.json` 与 `release/steam_workshop/manifest_template.json` 都在 dependencies 中列出了 BaseLib。仅省略依赖的 min_version 不代表可选。
- C 用本机 ilspycmd 对指定宿主 DLL 的 ModManager、ModDependency 做只读定点核对：清单依赖缺失/对应模组未处于 Loaded 时，宿主在调用插件初始化前产生 MOD_ERROR.MISSING_DEPENDENCY 并将状态置为 Failed。该安装版本的依赖记录只见 id、min_version，无 optional 字段。以上是本机程序文件的静态证据，不是假称的现场日志。
- 无库子进程直接枚举测试程序集并调用真实入口代码，证明 **进入 Initialize 后** 能降级；它没有经过游戏清单校验。不等于未订阅或停用 BaseLib 的玩家已可以启动本模组。
- 两份清单不在本轮 A/B 独占写入范围，C 未修改。请总控决定是否扩大范围，解决两处依赖声明，并处理“有库、加载顺序靠后”的行为；仅删依赖不证明设置面板依旧会注册。复验须覆盖缺库、停用、已启用且不同加载顺序；不得变更版本号或部署到 Steam。真实游戏/设置 UI 等另行授权验收。

## 2. 派单与实际执行（模型 / 推理档位）
|代理|配置|工作与状态|
|---|---|---|
|/root/wo001_a、/root/wo001_b（首轮）|请求 gpt-6.3-astra / ultra；无实际执行模型|平台拒绝该账户使用此模型，未运行任务。|
|/root/wo001_a62（A）|gpt-6.2-astra / ultra|先只读预检；获总控替代授权后独占实现 BaseLib 软依赖与测试。|
|/root/wo001_b62（B）|gpt-6.2-astra / ultra|与 A 并行，元数据和资源审计，只写绘图交接文档。|
|/root/wo001_c62（C）|gpt-6.2-astra / ultra|A/B 停写后独立构建、运行、查差异、定位清单门禁、写本回执。|

## 3. 文件变更（11 个业务、测试及文档文件 + 本回执）
|状态 / 路径|改动|
|---|---|
|M src/GeminiSilent.Mod/GeminiSilentConfig.cs|拆出无 BaseLib 父类的 BCL 状态，保留原静态访问与默认值。|
|M src/GeminiSilent.Mod/ModEntry.cs|仅在可选程序集已加载时进入桥接，否则明确警告并继续注册视觉补丁、刷新本地化。|
|A src/GeminiSilent.Mod/BaseLibConfigBridge.cs|NoInlining；仅在检测到 BaseLib 后动态生成同全名的设置类，映射属性、分组与滑块，注册、加载及事件刷新。|
|M tests/SettingsUi/SettingsUi.csproj|链接真实入口/桥接，测试专用 BaseLib 替身使用项目引用。|
|M tests/SettingsUi/Cases.cs|保留原功能断言；检验已加载设置路径、17 项映射、读写与刷新。|
|M tests/SettingsUi/Doubles.cs|移除旧入口及内联 BaseLib 替身，收集 Godot 警告和错误。|
|A tests/SettingsUi/StartupCases.cs|无 BaseLib.dll 的独立临时进程；先枚举类型再执行入口，验证默认值、补丁遍历、本地化及重复初始化。|
|A tests/SettingsUi/StartupDoubles.cs|提供启动用宿主、Harmony 与视觉刷新计数替身。|
|A tests/SettingsUi/FakeBaseLib/FakeBaseLib.csproj|测试专用可物理排除的程序集，不进入业务部署。|
|A tests/SettingsUi/FakeBaseLib/Config.cs|测试专用配置类型/属性、注册、变更/重载事件。|
|A docs/b06-map-campfire-tech-spec.md|5 节、14 项素材规格，含生命周期、画布、留白、锚点、镜像及 60fps/多人验收方案。|
|写入 work/dispatch/receipts/WO-001-receipt.md|原本地文件为空；本结构化回执，work/ 被 Git 忽略，不会随一般代码差异自动备份。|

## 4. C 独立 Windows 验证
从指定工作树在 PowerShell 执行；下列变量是命令的原始参数缩写：
```powershell
$env:DOTNET_ROOT='E:\WorkSpace\GeminiSilent\work\tools\dotnet-9'
$env:PATH="$env:DOTNET_ROOT;$env:PATH"
$env:DOTNET_ROLL_FORWARD='Major'
$s='-p:Sts2ManagedDir=D:\SteamLibrary\steamapps\common\Slay the Spire 2\data_sts2_windows_x86_64'
$b='-p:BaseLibDir=D:\SteamLibrary\steamapps\workshop\content\2868840\3737335127\BaseLib'
```
|命令|实际结果|退出码|
|---|---|---:|
|dotnet --version|9.0.321|0|
|dotnet build src/GeminiSilent.Mod/GeminiSilent.Mod.csproj -c Release $s $b|Build succeeded；0 Warning / 0 Error|0|
|dotnet test tests/SettingsUi/SettingsUi.csproj -c Release|仅 restore；不作为执行用例的证据|0|
|dotnet test tests/DamageImpact/Impact.csproj -c Release|同上|0|
|dotnet test tests/IntentNumbers/IntentNumbers.csproj -c Release $s $b|同上|0|
|dotnet run --project tests/SettingsUi/SettingsUi.csproj -c Release|正常路径 106/106，原套基线 68；17 项，zh=41、en=41；另有无库隔离子进程 8/8|0|
|dotnet run --project tests/DamageImpact/Impact.csproj -c Release|53/53，failed=0|0|
|dotnet run --project tests/IntentNumbers/IntentNumbers.csproj -c Release $s $b|418/418 synthetic geometry checks，未启动游戏|0|
|E:\WorkSpace\GeminiSilent\work\ComfyUI\.venv\Scripts\python.exe -B -m unittest discover -s tests/StatusEffects -v|35/35；0.702s，OK|0|
|git diff --check|无空白错误；Git 提示部分 LF 未来会转 CRLF，不是构建警告|0|

C 比较原 SettingsUi 断言与调整后的承载位置；另外三套的源码未变。已加载路径使用契约替身，不是用真实玩家配置文件或真实设置 UI 做的持久化验收。A 自报首次可空诊断 CS8602，修正后通过；B 自报首次验证脚本误将素材行数设为 13，校正为 14 后通过，文档内容未变。这两项历史纠正不计作 C 的独立失败次数。

## 5. B 的交接要点与独立核对
- C 复读文档、独立计数 14 个相对文件名；C 复核文档大小 13,021 bytes，SHA256 `B9C179A42ADEDA752BE595E13FCDCE25EB7282C86A422BF49A407BCBEF081EE7`；C 核对实装 sts2.dll SHA256 `395DC11003EA6ABED934D9CE13CEC62C151715B30399A0D7805978A4E3BDBBF0`。B 记录 MVID `6672e056-6803-48b0-bd60-8036a84e7fbd`。
- B 实物审计：单人/Blitz 指针与普通联机投票图分开；普通联机是 VoteContainer 的图标与描边。营火 2、4 号席位镜像，气泡另按 1–2/3–4 分组。添火 KINDLE，锻造 SMITH，非同项；当前审计未发现 RecallRestSiteOption。文档区分纹理自身留白与场景真正的无裁切上限，后者未实测。
- 实际分辨率及 UI 缩放、四人联机、60 fps、离房释放与内存稳定性均未验证，也未绘制 WO-002 资产。

## 6. 差异、合规及移交
- C 用 git status -s -uall、git diff --stat / --check / --cached --name-only、git ls-files -m / -o --exclude-standard 交叉核查：5 个 tracked 修改、6 个未跟踪新文件、无 staged。普通 git diff --stat 只计 5 文件，59 行新增、48 行删除；另外 6 文件不能漏计。本地回执另计。
- 复读完整变更，11 文件均为 UTF-8 文本；针对禁用字形 U+2726、公开剧透标识及变更面进行文本筛查和人工核对：无新增禁用字形、无新增面向玩家的隐藏机制披露，无游戏反编译源码块或游戏二进制进入差异。生产程序集输出目录仅 GeminiSilent.dll/.deps.json/.pdb；业务 DLL SHA256 `0096B9F5D184C6FFE83E01DCD38CC1149247E68C12DD04802732F287B1174592`，位于忽略的构建目录，非交付游戏 DLL。
- 生产工程、测试之外的依赖、版本与 5 份游戏/工坊清单均未改；主及工坊模板维持 1.0.9、affects_gameplay=false、无游戏/依赖最低版本硬锁；无玩法或网络状态变更。未复制或重打 PCK，未改本机 Steam mods，未提交、切换 main、推送 GitHub、发 Release 或上传 Workshop。
- **交 Gemini 决策：** 先处理清单阻断并独立验证，再测试旧配置加载/保存、刷新与软依赖加载顺序及真实宿主表现。B 的绘图清单可独立签审。当前不是发布包，也未执行 GitHub 备份。
