# v1.0.6 · 状态辨识与实机回归

从 v1.0.5 合并已签收的第三批。工坊仍为 [3856169758](https://steamcommunity.com/sharedfiles/filedetails/?id=3856169758)。本版只改变外观与文字。保留卡牌费用、抽牌、伤害、归属与多人同步逻辑。

## 对照方法

1. 计划妥当后再打精准。肩后的书保留，刀尖接到金星。31 个开场映射、63 个状态提示和 75 条骨骼动画分别计数。子弹时间使用不抽牌的显示变体。查当前数量请以实际动画字典、路由和脚本映射为准，路由文件早期说明仍是旧统计。
2. 同时开启涂毒与群蛇形态，连续出小刀，按事件核对本伤、毒层与真实追击目标。四敌场用后空翻抽两张，核对八次加毒，低档保留结算并省下自定义浪花。双端要区分谁施毒和谁观察。
3. 由 v0.115.0、BaseLib 3.4.10 在隔离环境加载。Spire Mentor 0.11.10 先挂减效与拖尾补丁，再检查角色、抽发牌拖尾、打击与防御。助手测试关闭联网桥接和教练程序。联机覆盖同机双进程，真实跨机网络及三、四人局仍待验证。启动期偶发 Invalid Task ID，首次施毒可能仍有长帧。
4. 仅出现卡面时先检查旧手装副本，保留备份并只启用一个来源，再查启动日志的模组版本和初始化结果。参考 [v1.0.5 的兼容修复](maintenance-1.0.5.md)。

## 构建及校验

- 在新工作副本准备 Godot 4.5.1 Mono、Spine 4.2 编辑器扩展、.NET 9 和本机游戏依赖。Release 构建附加 `-p:DebugType=None -p:DebugSymbols=false -p:IncludeSourceRevisionInInformationalVersion=false`。游戏和第三方运行库不入库。避免使用带固定部署路径的旧脚本。
- 对主项目执行 `--headless --editor --import`。全新环境首次导入可能只完成扩展注册，即使返回 0 也会漏掉 Spine 资源。检查两个导入文件指向的 .spatlas 与 .spjson，缺失时复导。打包器在写入前检查这两个资源。新检出生成的 UID 缓存可能不同。发行源码清理了一处脚本注释行尾空格与一个 C# 文件尾空行，附件保留实测字节。
- 本版沿用 v1.0.5 发布包中的卡图、图标和文本 PCK。图标源目录缺少被忽略的视频，完整构建应从同一版本发布附件中提取已核验的副包。手装 ZIP 共 9 件，工坊合包 7 件。两种方式共用同一个 DLL 与四个 PCK。
- 运行 `python tests/StatusEffects/test_status_effects.py`，再跑 DamageImpact、CardTrail、CutInLayout、SettingsUi、VictoryPlayback 和 WorkshopShowcase。打包前后复验资源路径与动作骨骼。主 PCK SHA-256 为 `9278019b3e32ef1cc93dd39565f4124722e9c3efdc7740eef685bcffa2fc7138`。
- [本版附件与校验值](https://github.com/yuxixi311/GeminiSilent/releases/tag/v1.0.6)。回退时停用订阅副本或移出手装目录，使用 [v1.0.5](https://github.com/yuxixi311/GeminiSilent/releases/tag/v1.0.5) 完整包，避免混用文件。
