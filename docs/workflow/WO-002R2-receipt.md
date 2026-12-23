# WO-002R2｜v3 营火立绘接入与实录：独立工程回执

**结论：本次工单工程门禁通过，提交 Gemini 目视验收；未提交/推送 Git。** 新图已经确实走过这次独立导入和 GPU 实录，而非复用旧录像。本单验证场景为独立 Godot 项目，不等于已安装游戏的联机验收或持续 60 fps 性能认证。

## 范围与人员
- 机器 DESKTOP-UETTH13；工作树 C:/Users/13531/.codex/worktrees/gs-b06-next/GeminiSilent；当前分支 wip/b06-next，本地 HEAD 5ab45d31e35295d17ba386f36b7d2786451f4f4f。已全文读取本单、v3 锚点目录和项目约束。没有切 main、拉取、写 Steam mods、启动游戏、打 PCK、发版或上传创意工坊。
- **WO-002R2-Godot**（/root/wo001_b62）：实际 gpt-6.2-astra / ultra；唯一生产文件 godot/GeminiSilentIcons/gemini_silent_icons/scripts/hakimi_rest_site_sprite.gd，SHA-256 C83550DB3E6F8338B28D852B2A5B81B859ED137AB8681F5745D99326B8C640E8。
- **WO-002R2-Verify-60fps**（/root/wo002_verify）：实际 gpt-6.2-astra / ultra；停写后独立验证。写入范围：work/dispatch/logs/wo002r2_verify/ 临时完整项目与夹具、日志、探测 JSON、中间 AVI/抽帧，work/dispatch/captures/ 下表 3 件及本回执。未修改仓库生产脚本、图片、.cs、.import 或清单。
- 与 HEAD 比较只有上述唯一生产脚本，3 个区块、4 行替换（+4/-4），零暂存。KINDLE (512,-10)→(512,-16)，LIFT (724,221)→(762,86)，SMITH (745,365)→(825,160)，MEND (940,252)→(941,252)。LIFT 纳入 -372 高位气泡；RESTORE 从 (906,262) 改为 _rig.transform × ((915,256) − FOOT)，56/45 环不变。DIG (512,-28)、HATCH (512,-16)、COOK (805,815)、缩放 .58、INK_SCALE 1.42、BODY_END 2.32 均未改。
- git diff --check / diff --cached --name-only / diff --numstat 独立核对，exit 0。验证开始/结束覆盖全部 424 个仓库源 .cs/.import（不含构建产物）的按路径+文件 SHA256 聚合指纹相同：15898C3F1DA07B6F88DE61BFFED202B1CAA01A721CEF2BAB7532CC7B4525B186；两清单不变，均 version 1.0.9、dependencies []、affects_gameplay false、无最低版本硬锁。diff 无玩法、剧透或网络状态变更；检查脚本与目录文本，U+2726 均为 0，实际气泡也未出现此字符。11 项均由原生 2D 节点、实时绘制及 delta 步进，无视频输入。

## v3 资源链：HEAD → 文件 → .ctex → 实际运行
从 godot/GeminiSilentIcons 完整复制了 240 个生产文件到**无旧 .godot 缓存**的新隔离项目，附加独立夹具；克隆的新 PNG 与 git show HEAD:<path> 字节一致。5 项均 1024×1024 RGBA；非零透明度 bbox 为半开区间，最下可见像素 y=969；与 JSON 逐项对齐。五份 PNG.import 的 compress/mode=0、mipmaps/generate=false。命令 Godot 4.5.1 --path <隔离项目> --headless --editor --import 退出 0；均生成独立新 .ctex，5 个 source_md5 全对；用引擎加载 texture.get_image() 对比原 PNG 的全部 alpha，每张 1,048,576 个像素，差异为 0。
- kindle (1024, 1024) RGBA (213, 52, 811, 970) foot 969 463269B96BE9C7BEAD55D8CAD5C50AE00690ACE6253065B1268BBC652F6A1B99
- lift (1024, 1024) RGBA (208, 52, 815, 970) foot 969 639CAC19BDD818D8F7E95FE72A4E3211DF8B5FD7CA90945BD64B3F8A1F26F844
- smith (1024, 1024) RGBA (132, 52, 892, 970) foot 969 3AAC0E9F5B08E879F81B3CD247ED4319D37DF93D940D83D085DE8CB2C1941410
- mend (1024, 1024) RGBA (137, 52, 887, 970) foot 969 FFD2D8F6820D41BB0528562FBD7950314439027BEC00C02932A40C0D03C2B45B
- dig (1024, 1024) RGBA (212, 52, 812, 970) foot 969 BF73156C49CDF3F4032C59A8B15EDD08E1BF47E9F786E741069AB0665052E70C

## 停写后的独立实测
1. .NET SDK 9.0.321：dotnet clean 与 dotnet build src/GeminiSilent.Mod/GeminiSilent.Mod.csproj -c Release -p:Sts2ManagedDir=<本机 managed 引用路径> -p:BaseLibDir=<本机 BaseLib 引用路径>，分别 exit 0，0 Warning(s) / 0 Error(s)。对下面四个 Exe 实际执行 dotnet run --project <项目> -c Release（相同参考路径），不是只运行 dotnet test：tests/SettingsUi/SettingsUi.csproj 140/140（12+8+10+110）；tests/DamageImpact/Impact.csproj 53/53；tests/IntentNumbers/IntentNumbers.csproj 418/418；tests/CampfireMapRoutes/CampfireMapRoutes.csproj 1563/1563（1475 策略断言 + 88 编译适配契约）。python -B -m unittest discover -s tests/StatusEffects -v：35/35。五个进程 exit 0，合计 **2209/2209**。
2. Godot 4.5.1 stable mono f62fdbde1，--headless --verbose --audio-driver Dummy --fixed-fps 60 --script res://stress.gd：**640/640，exit 0**。10 次进入/离开，每轮 11 项、交替自然结束/强制替换、活动时退场。各轮 orphan=0；节点、播放音频节点及 Tween 差为 0；真实混音排空后持有的 WAV=0。无 SCRIPT ERROR、无退出泄漏。
3. 同引擎 --headless --script res://geom.gd：**514/514，exit 0**；11 项×两姿×9 个时刻；脚锁 y=267/284 最大误差 0.000000。2.17 秒身体/气泡 alpha=0.5534803/0.7564687，2.32 秒=0/0.0553936；2.36 秒后完整回收。两 HEAL 固有气泡锚点未变。
4. 独立额外 OpenGL 3.3 检查，--resolution 1280x800 --fixed-fps 60 --script res://lift.gd 及 lift_alt.gd，两次 exit 0；**4 席 × 2 语 × 2 姿 × 142 帧 = 2272 行运行时几何**，每次 1159/1159 校验。取包含原星球纹理全部非零 alpha 像素面积的凸包，经每帧真实变换，对面板矩形与三角尾分别做相交 + 最短距离计算。全部零相交；全体面板净距最小 **14.9778 px**，尾部 **76.3804 px**（未计面板 3 px 装饰阴影）；最低上沿 y=117.0763，全部在 y=111 分割线下，镜像位的面板基向均为正。实现代理另外报告 5764/5764；未计入独立检测。首次自制探针误以 Node2D 的属性方式读取 PanelContainer 变换，独立探针报错停止，改用 get_global_transform() 后两轮全跑；原记录 lift-err.log 保留，这不是生产脚本/终版实录报错。
5. **终版实录**：NVIDIA RTX 4070 Ti / OpenGL 3.3 / Godot 4.5.1，--path <隔离项目> --rendering-method gl_compatibility --resolution 1280x800 --fixed-fps 60 --write-movie <临时 AVI> --script res://record.gd，exit 0，0 GPU/SCRIPT ERROR。单人 01–11 完全相同的 (.82,.82) / y480；双语镜像均为 2 号位 (-.76,.76) / y492。12×162=1944 个内容帧；引擎另写尾部退出帧，FFmpeg 仅截尾，未插帧。1833 个实时面板矩形全在画内，min_y=117.08，距标题线至少 6.08 px。真实帧 11 项与两语镜向均抽取复看；SMITH 牌在掌之上，MEND 法阵在掌外前方、RESTORE 表盘随动态锚点在掌前，而非宣称与某个掌纹像素重合。站/睡为同镜头，不代表两种姿势轮廓同宽高。
6. FFmpeg libx264 + AAC 转码，ffprobe -show_streams -show_format 核验；FFmpeg framemd5 全片解码 **1944/1944** 不同帧（包含 HUD，不能单靠该数字证明角色动作）。另对每个分段抽取两帧比较角色区域，12 段均有动态差异；每段均测到非静音 PCM。八格按 KINDLE、LIFT、SMITH、MEND、DIG、HEAL、HATCH、Seat 02 中英排列；COOK、CLONE、RESTORE、EVOLVE 也已从 MP4 另行复看。日志、测距与多姿验证均为本次新跑，未引用旧媒体。

## 文件交付：写后逐字节回读
以下相对 work/dispatch/captures/。三个文件均为本轮新产物，非旧项改名：
| 文件 | 探测值 | 字节 | SHA-256 |
|---|---|---:|---|
| wo002_campfire_60fps.mp4 | 1280×800；H.264/yuv420p，60/1 fps，1944 帧，32.400 s；AAC 48000 Hz / 2 声道 / 32.400000 s | 13102294 | 95C682841FCBD70CB44D079517B3FDE25362582D690DCA4623CB62697291E1FF |
| wo002_campfire_proof_sheet.png | 2560×3200 PNG | 2967044 | 81EEDF3041A1EDEDECEEB1363FAC62E0AFF9D0FCC05DC1D25612043DA510457F |
| final-seat2.png | 1280×800 PNG | 500547 | 36353B9D36644A6341108379D50DF115F9A4603F1B700A2CFB9991B7F4447267 |

复核目录 work/dispatch/logs/wo002r2_verify/：prepare.py、assets.log、before.txt / after.txt、import.log、clean.log / build.log、5 个同名测试日志、tenround.log、geometry.log、render.log / render-err.log、lift-final.log / lift-alt.log（与各自 stderr）、measure.log / measure-alt.log、media.log、wo002_campfire_60fps_ffprobe.json、godot/{record.gd,stress.gd,geom.gd,lift.gd,lift_alt.gd,lift_samples.jsonl,lift_alt.jsonl}。早期无效探针日志与临时中间文件保留在同一忽略区。未进行实际游戏原版环境、联机通信或 Deck 性能实测；是否最终签收/备份由总控决定。
