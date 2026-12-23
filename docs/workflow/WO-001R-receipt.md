# WO-001R 回执：清单软依赖与延迟注册
**结果：指定工程门槛 PASS，交 Gemini 验收。** 以前阻止缺库玩家进入初始化的两份仓库清单已移除硬依赖。无 BaseLib、BaseLib 先加载和晚加载的工程回归通过。未运行真实游戏、安装包或读取玩家存档；不把替身测试等同于真机验收。

**位置：** DESKTOP-UETTH13，`C:\Users\13531\.codex\worktrees\gs-b06-next\GeminiSilent`，`wip/b06-next`，HEAD `610458a2f66fbd7c491681e0aa5fa7edeb454959`。本回执对应 WO-001R，不覆盖原 WO-001 回执。执行与校验日期：2026-12-23。

## 1. 派单与职责
|独立子代理|角色|实际模型 / 推理档位|
|---|---|---|
|/root/wo001_b62|1：真实 BaseLib / 宿主元数据与 IL 只读先验核查；向实施方交接路径规则和就绪条件，无业务写入|gpt-6.2-astra / ultra|
|/root/wo001_a62|2：两清单、双阶段注册与四场景回归；在审计证据上实施|gpt-6.2-astra / ultra|
|/root/wo001_c62|3：前两方停写后独立清理/重建、四套实测、diff 审查，仅写本回执|gpt-6.2-astra / ultra|

## 2. 两个关键判断及证据等级
- **清单门禁。** 宿主审计发现 ModDependency 有 id / minVersion，没有“optional”字段，必需依赖在入口前检查。C 对比 HEAD 和这两份实际 JSON，唯一语义变化都是 `dependencies: []`；开发清单无 extra_pcks，Workshop 模板原有的 Cards、Icons、Text 三个 PCK 名称及顺序均未变。id、1.0.9、has_dll、has_pck、affects_gameplay=false、无最低版本锁均保留。针对检出的依赖遍历，此修改消除了原阻断；并非已经安装新版工坊包。
- **任意顺序。** 代理 1 对真实 ModManager.TryLoadMod 的定点只读审计：成功的完成通知在初始化、登记程序集和标记 Loaded 后，失败及停用也可能发通知。代理 2 先监听再读取现状，AssemblyLoad 只标识同名程序集出现，不等于 BaseLib 初始化完成。仅在宿主模组 id、Loaded 状态及归属程序集三项相符时登记。Interlocked 独占一次登记；工作线程的就绪回调交由 Godot deferred 调用，设置注册后刷新。完成或终止失败均解绑程序集/宿主通知，避免重复登记；完全缺库时保留一对等待晚到的静态监听，不轮询、不为每帧分配任务。C 读实现并以测试核对：32 次并发通知及之后的重复通知，只排队一次；Failed/Disabled/None、错误模组 ID 和错误归属程序集均未触发。未在真实 Godot 中验证回调泵、第三方 ALC 或热卸载。
- **旧配置。** 代理 1 对真实 BaseLib 3.4.10.0 的取证：配置目录来自 OS.GetUserDataDir()，文件为 mod_configs/GeminiSilent.cfg；文件名与本地化前缀来自根命名空间，不取动态程序集名。ModConfigRegistry.Register(string, ModConfig) 不代行 Load，初始化存在旧文件时读、否则写。动态配置类型保留 GeminiSilent 根命名空间、原名和 17 个属性，注册 id 仍为 GeminiSilent。C 另从 git show 9cb1b4b:src/GeminiSilent.Mod/GeminiSilentConfig.cs 提取 17 个历史持久化属性，与测试显式旧键集合逐一相同。C 运行的先/晚加载用例在**临时目录**用测试实现读取同名文件，实际恢复 35、false 两个非默认值；不声称替身序列化器等于真实 BaseLib，或真实玩家文件已写回。
- **图标/真实库指纹。** 代理 1 的结论：现有遗物图标补丁目标是 7 个宿主 getter，而非 BaseLib 方法，未发现硬性排序依赖；4 个非虚 getter 的 JIT 内联和第三方补丁竞争仍需真机查验。C 对两份安装 DLL 复算 SHA256，与审计输入一致：BaseLib `584832B77CA07DDD103DDDAE0030FAEC793DF8504C4C0E43932EAD6210C91487`（代理 1 记录 MVID 76a40ac8-824b-4a60-bd09-5fb47f655b27）；sts2 `395DC11003EA6ABED934D9CE13CEC62C151715B30399A0D7805978A4E3BDBBF0`（MVID 6672e056-6803-48b0-bd60-8036a84e7fbd）。没有把库文件或反编译源码放入回执或差异。

## 3. 文件变更清单
|状态 / 路径|用途|
|---|---|
|M godot/GeminiSilent/GeminiSilent.json|移除开发清单的 BaseLib 硬依赖|
|M release/steam_workshop/manifest_template.json|移除打包模板硬依赖，不改额外 PCK 列表|
|M src/GeminiSilent.Mod/ModEntry.cs|先订阅后扫描、宿主就绪过滤、线程安全单次登记、必要时延迟回主线程、解绑|
|M src/GeminiSilent.Mod/BaseLibConfigBridge.cs|明确旧命名规则，注册并载入已有设置后主动刷新|
|M tests/SettingsUi/Cases.cs|正序、历史键、持久化值/刷新/重复通知校验|
|M tests/SettingsUi/FakeBaseLib/Config.cs|隔离测试的登记计数和临时配置文件反序列化|
|M tests/SettingsUi/SettingsUi.csproj|向测试输出提供两份真实清单副本|
|M tests/SettingsUi/StartupCases.cs|调度清单、物理无库及晚装进程|
|A tests/SettingsUi/LateCases.cs|实际 CLR 后加载测试库、并发就绪、排队与幂等|
|A tests/SettingsUi/LegacyFixture.cs|隔离旧文件样本、12 项真实清单断言|
|A tests/SettingsUi/LoadOrderDoubles.cs|宿主模组登记/通知及可观测主线程队列替身|
|新增本地回执 work/dispatch/receipts/WO-001R-receipt.md|C 独占输出，work/ 被忽略；代码备份不会自动包含此文件|

## 4. 独立命令与结果
PowerShell 在上列工作树执行，下列缩写是实际参数：
```powershell
$env:DOTNET_ROOT='E:\WorkSpace\GeminiSilent\work\tools\dotnet-9'
$env:PATH="$env:DOTNET_ROOT;$env:PATH"
$env:DOTNET_ROLL_FORWARD='Major'
$s='-p:Sts2ManagedDir=D:\SteamLibrary\steamapps\common\Slay the Spire 2\data_sts2_windows_x86_64'
$b='-p:BaseLibDir=D:\SteamLibrary\steamapps\workshop\content\2868840\3737335127\BaseLib'
```
|命令|C 实测|退出码|
|---|---|---:|
|dotnet --version|9.0.321|0|
|dotnet clean src/GeminiSilent.Mod/GeminiSilent.Mod.csproj -c Release $s $b -v quiet|成功，随后重新构建|0|
|dotnet build src/GeminiSilent.Mod/GeminiSilent.Mod.csproj -c Release $s $b|Build succeeded；0 Warning / 0 Error|0|
|dotnet run --project tests/SettingsUi/SettingsUi.csproj -c Release|清单 12/12；物理无库子进程 8/8；真实 CLR 晚加载测试替身与宿主通知 10/10；正序/旧键/面板/其他设置 110/110，其中 config=17、zh=41、en=41。合计 140/140|0|
|dotnet run --project tests/DamageImpact/Impact.csproj -c Release|53/53|0|
|dotnet run --project tests/IntentNumbers/IntentNumbers.csproj -c Release $s $b|418/418，合成几何场景|0|
|E:\WorkSpace\GeminiSilent\work\ComfyUI\.venv\Scripts\python.exe -B -m unittest discover -s tests/StatusEffects -v|35/35，0.740 秒|0|
|git diff --check|无空白错误；LF 未来转 CRLF 的提示不是编译警告|0|

**四套合计 646/646**。构建生成的项目 DLL SHA256：`CF7F04EC008348DD2808A92127B4272B0A843BBDD7DDCE46075E2CA7390E677E`。实现方自报首轮 Godot/System.Environment 同名编译问题已修正；C 干净重建和四套运行没有失败。

## 5. 合规与验收边界
- C 核对 git status -s -uall、git diff --stat / --check / --cached --name-only、所有 11 个变更文件内容。8 个 tracked 修改（stat: +133/-50），3 个新增测试文件，未暂存；git diff --stat 不计这 3 个文件及本地回执。
- 11 份文件均为有效 UTF-8；无 U+2726 或替代字符，人工核对无对玩家披露隐藏机制的新增文本。未带入任何游戏/BaseLib 二进制或反编译源码，未改 Godot 资产或 PCK。未发现玩法状态、同步或版本门槛变更。
- 未触碰 main、Steam mods、GitHub 推送、Release、Workshop 或实际玩家配置。无库时默认视觉链已在入口测试中执行；替身对所有补丁处理器及本地化的检查不代替真实游戏画面。
- **总控下一步：** 源码和自动化门槛可验收；若要发布判断，应另行安排真实宿主双顺序及禁用/缺库烟测，校验旧配置在真实设置页加载/保存/重启后的值、设置页只出现一次、图标 getter 在两种顺序均生效。当前未打包、未部署、未发布，GitHub 备份由总控决定。
