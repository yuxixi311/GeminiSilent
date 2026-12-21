# v1.0.7 · 安装与验证

[工坊订阅](https://steamcommunity.com/sharedfiles/filedetails/?id=3856169758) · [完整发布包](https://github.com/yuxixi311/GeminiSilent/releases/tag/v1.0.7) · [报告问题](https://github.com/yuxixi311/GeminiSilent/issues)

## 安装排查

先确认启用了 BaseLib，且本地只装了一份 GeminiSilent。若只见卡图变化，请先把旧手装副本移出 mods，重启游戏，再检查模组列表与初始化日志。发布版输出 Initialized cleanly (v1.0.7, affects_gameplay=false)。避免混用不同版本的 DLL 和 PCK。反馈时请给出游戏版本、画质、其他模组及触发牌序，分享日志前请去掉个人信息。

## 验证范围

- 本职和小刀高低档分别覆盖 92 张，含 5 张双人专属牌。实测使用 66 段主动作。双人采用本机两个客户端的回环连接。受控场景没有覆盖公网、三人或四人整局。低档保留基础提示，部分大景与轨迹按设置关闭。
- 上述逐牌验证用签收候选。发行时四个 PCK 与包内图标逐字节沿用候选，更新清单与版本标识，重新构建 DLL。正式工坊包在隔离客户端复测了高档九牌、低档六牌连打与双人两回合九次同步，核对了调制、消影和刀刃交响曲的受益者。
- 首次防御和蛇咬起手的长帧已减轻。仍可能有个别帧间隔波动。启动或退出阶段可能出现工作线程告警，退出资源计数仍非零，未确认长局零增长。
- 使用 .NET 9 Release 与 Godot 4.5.1 Mono、Spine 4.2。检查导入后的 .spatlas 和 .spjson，并保留图标包中未跟踪的媒体。只从仓库直接导出可能缺少媒体。手装 ZIP 为四个目录九个文件，工坊为七个文件，DLL 与四个 PCK 同源。可运行 tests/StatusEffects/test_status_effects.py 和 tests/CardTransitions 下的探针。
- [本次实测记录](batch-04-r42-acceptance.md) · [下载校验值](https://github.com/yuxixi311/GeminiSilent/releases/download/v1.0.7/SHA256SUMS.txt)。需要回退时停用订阅或移出手装副本，再安装 [v1.0.6 完整包](https://github.com/yuxixi311/GeminiSilent/releases/tag/v1.0.6)。
