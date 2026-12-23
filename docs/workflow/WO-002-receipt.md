# WO-002 | B06 路线 / 营火彩蛋 · 工程回执
**状态：修复后独立构建、回归、Godot 渲染与定长寿命验收通过，交 Gemini 验收；不是已装游戏联机、发布或实机帧率认证。**
- 工作树：C:\Users\13531\.codex\worktrees\gs-b06-next\GeminiSilent；分支 wip/b06-next，基线/交付时 HEAD 5c886de9a1a000efec7aa34fdff8515440e0e180。工单 WO-002.md、技术规范、锚点及目录 JSON 已读取。
- 未提交、暂存、推送、切 main、发版、上传创意工坊、重新生成 PCK 或写入 Steam mods。总控保留资产审核及备份权。

## 分工（均为 gpt-6.2-astra / ultra）
| 工单执行者 | 实际代理 | 实际工作 |
|---|---|---|
| WO-002-Godot | /root/wo001_b62 | 原生 Node2D/Sprite2D、按 delta 步进、按需资源、11 种效果和音频、双语气泡镜像/热关与释放、26 份导入元数据；隔离针对性冒烟 96/96；独立 GPU 首轮发现问题后由本代理修复两处。 |
| WO-002-CSharp | /root/wo001_a62 | 两个营火只读确认 Postfix；本地/非本地分流，失败/不匹配/未知安全退出，席位镜像同步与关闭恢复；地图投票按实际玩家与容器更换局部两层视图，不改全局顶栏 getter。新增可执行测试。 |
| WO-002-Verify-60fps | /root/wo002_verify | 停写后重新 clean/build，独立运行 5 套测试、合规 diff、Godot 对象寿命压测、真实 GPU 逐帧录制/编码、画面与字幕方向目视、回执读回。未改生产代码。 |

## 独立构建与回归
DESKTOP-UETTH13：.NET SDK 9.0.321（按工单 DOTNET_ROOT）、Godot 4.5.1 stable mono f62fdbde1、RTX 4070 Ti / OpenGL 3.3 NVIDIA 610.88、FFmpeg/ffprobe 9.1。Sts2ManagedDir / BaseLibDir 使用工单所列已装引用，只读；未启动游戏。
| 命令（根目录运行） | 实测 / 退出 |
|---|---|
| dotnet clean src/GeminiSilent.Mod/GeminiSilent.Mod.csproj -c Release；dotnet build 同路径 -c Release -p:Sts2ManagedDir=… -p:BaseLibDir=… | 各 0；Release 0 warning / 0 error |
| dotnet run --project tests/SettingsUi/SettingsUi.csproj -c Release | 12+8+10+110 = 140/140；exit 0 |
| dotnet run --project tests/DamageImpact/Impact.csproj -c Release | 53/53；exit 0 |
| dotnet run --project tests/IntentNumbers/IntentNumbers.csproj -c Release | 418/418；exit 0 |
| dotnet run --project tests/CampfireMapRoutes/CampfireMapRoutes.csproj -c Release | 1563/1563（1475 策略断言 + 88 已编译适配契约，不是 1563 场游戏）；exit 0 |
| python -B -m unittest discover -s tests/StatusEffects -v | 35/35；exit 0 |
**合计 2209/2209**。Godot 验收独立计数，不混入 C#/Python。

## Godot 运行与泄漏
- 在 ignored 日志区建立 godot/GeminiSilentIcons 的完整隔离副本（240 个输入文件逐个比对；最终修正脚本又按相同相对位置覆盖、核对 SHA256），使用生产 project.godot、GDScript 和原始 PNG、WAV、shader；只在副本加验证场景/目录 JSON。没有从 MP4/概念图作为动画输入。
- 部署前无头：Godot --headless --editor --import --path <copy>，exit 0。Godot --headless --verbose --audio-driver Dummy --fixed-fps 60 --path <copy> --script res://stress.gd（保护上限 3000 帧），640/640 检查、exit 0，最终日志无 SCRIPT ERROR / renderer ERROR / ObjectDB leak / resources-in-use。
- 10 次独立建席挂树：每轮全部 11 项、每项未知 ID 不中断当前效果、混合提前替换/走到结束、带播放退出；核对两语文字对照原 JSON、声音资源与 OptionId 匹配、正向座与 2/4 镜像座文字实际全局基向均正。保留节点与播放器的 WeakRef 并核对离树回收；加测异步混音线程释放 WAV 资源的弱引用。十轮各自 orphan=0、节点数相对初始=0、残留 AudioStreamPlayer=0、Tween 增量=0、跟踪对象残留=0、混音后 WAV 残留=0，最初场景树仅 1 个 root 节点。这不保证任意第三方实机长时运行零泄漏。

## 实录与目视
- Godot --path <copy> --rendering-method gl_compatibility --single-window --resolution 1280x800 --position 12000,600 --fixed-fps 60 --write-movie <temp.avi> --script res://record.gd。场景直接调用生产演出、按 1/60 步进并渲染；真实 AudioStreamPlayer 经 Godot Movie Maker 输出，FFmpeg 转 H.264 yuv420p/AAC。12 段各 162 帧：KINDLE、LIFT、SMITH、MEND、DIG、HEAL、COOK、CLONE、RESTORE、HATCH、EVOLVE、2 号镜像位中英双样。生产不使用视频播放器。录制窗口、片头标签、背景与镜头为独立验收用，不仿称完整游戏。
- ffprobe 复核视频 1280×800、60/1 fps、1944 帧、32.400 秒，AAC 有声；逐段解码检查音频非零峰值及非字幕角色区动态像素差。8 格 PNG 为最终 MP4 解码帧，无替代或重绘：六个指定演出、HATCH 峰值和 2 号位中英同帧。最终验收图上 HEAL 文字尾尖位于头顶，镜像样的两语正文方向正确。
- 这是目标固定步长的 60 fps 录像，不宣称完整游戏、真实多人或任意硬件持续同时达到 60 fps。动作视觉签审由总控 Gemini 决定。

## 首轮失败与修正（未掩盖）
1. 首次 C 的无头夹具误用 Label.global_transform，Godot 记录 SCRIPT ERROR；改查 get_global_transform()，加入错误日志与终结标记双重门禁，不能以仅 exit 0 当通过。过快模拟立即退进程曾留下异步 WAV mixer 尾项；现在每轮检查真实音频线程排空，额外逐个 WAV weakref 归零并核查退出日志，而非单纯忽略警告。
2. 初轮真实 GPU 演出 HATCH 在闪烁区间外出现 6 次「Invalid polygon data, triangulation failed」，此前 headless smoke 没有发现。Godot 代理在 _draw_star4 对透明/近零半径实施早退；另按实拍修正 HEAL 两个睡姿上方指向位置，避免气泡盖住前额。该代理在 166 帧真实 GPU 边界复测无错误，报告 8 种布局。C 用新的最终脚本重新完整跑构建/回归与 GPU 全程，最终完整录制日志 0 ERROR。录制演示 HEAL 的镜头略缩小上方留白，2号位证据页的小标题避开气泡。
3. Godot 代理首次环境未指定 DOTNET_ROOT 时自行取消重启。最终 SHA256：132A32E2D508970D90A2AF6591A4FE9A0BD23EEEC4EC0D2BFF6462A1D908EA00。

## 完整工作树文件清单
基线后仅 3 tracked modified + 29 untracked = 32 个源/测试/导入文件，0 staged，另计忽略的验收证据。下列资源 .import 为导入配置；原 13 PNG、11 WAV、2 个投票图及既有路线角标图片不是本轮重绘或替换。
- godot/GeminiSilentIcons/gemini_silent_icons/scripts/hakimi_rest_site_sprite.gd
- src/GeminiSilent.Mod/Patches/CharacterUiPatch.cs
- src/GeminiSilent.Mod/Patches/SceneCharacterPatch.cs
- godot/GeminiSilentIcons/gemini_silent_icons/scenes/b06_camp_cook_pot.png.import
- godot/GeminiSilentIcons/gemini_silent_icons/scenes/b06_camp_dig_body.png.import
- godot/GeminiSilentIcons/gemini_silent_icons/scenes/b06_camp_dig_chest.png.import
- godot/GeminiSilentIcons/gemini_silent_icons/scenes/b06_camp_hatch_egg.png.import
- godot/GeminiSilentIcons/gemini_silent_icons/scenes/b06_camp_kindle_body.png.import
- godot/GeminiSilentIcons/gemini_silent_icons/scenes/b06_camp_kindle_embers.png.import
- godot/GeminiSilentIcons/gemini_silent_icons/scenes/b06_camp_kindle_flame.png.import
- godot/GeminiSilentIcons/gemini_silent_icons/scenes/b06_camp_lift_body.png.import
- godot/GeminiSilentIcons/gemini_silent_icons/scenes/b06_camp_lift_starorb.png.import
- godot/GeminiSilentIcons/gemini_silent_icons/scenes/b06_camp_mend_body.png.import
- godot/GeminiSilentIcons/gemini_silent_icons/scenes/b06_camp_mend_healring.png.import
- godot/GeminiSilentIcons/gemini_silent_icons/scenes/b06_camp_smith_body.png.import
- godot/GeminiSilentIcons/gemini_silent_icons/scenes/b06_camp_smith_card.png.import
- godot/GeminiSilentIcons/gemini_silent_icons/sfx/b06_sfx_camp_clone.wav.import
- godot/GeminiSilentIcons/gemini_silent_icons/sfx/b06_sfx_camp_cook.wav.import
- godot/GeminiSilentIcons/gemini_silent_icons/sfx/b06_sfx_camp_dig.wav.import
- godot/GeminiSilentIcons/gemini_silent_icons/sfx/b06_sfx_camp_evolve.wav.import
- godot/GeminiSilentIcons/gemini_silent_icons/sfx/b06_sfx_camp_hatch.wav.import
- godot/GeminiSilentIcons/gemini_silent_icons/sfx/b06_sfx_camp_heal.wav.import
- godot/GeminiSilentIcons/gemini_silent_icons/sfx/b06_sfx_camp_kindle.wav.import
- godot/GeminiSilentIcons/gemini_silent_icons/sfx/b06_sfx_camp_lift.wav.import
- godot/GeminiSilentIcons/gemini_silent_icons/sfx/b06_sfx_camp_mend.wav.import
- godot/GeminiSilentIcons/gemini_silent_icons/sfx/b06_sfx_camp_restore.wav.import
- godot/GeminiSilentIcons/gemini_silent_icons/sfx/b06_sfx_camp_smith.wav.import
- godot/GeminiSilentIcons/gemini_silent_icons/ui_icons/b06_vote_silent_face.png.import
- godot/GeminiSilentIcons/gemini_silent_icons/ui_icons/b06_vote_silent_outline.png.import
- tests/CampfireMapRoutes/CampfireMapRoutes.csproj
- tests/CampfireMapRoutes/CompiledBindings.cs
- tests/CampfireMapRoutes/Program.cs

## 合规与未覆盖
- git status --short --untracked-files=all；git diff --check（退出 0，Windows 行尾提示不是空白错误）；git diff --cached 为空。变更限定在上列。15 个纹理导入压缩模式 0、mipmap 关闭；11 个音频为 AudioStreamWAV。检查 11 组目录文本及资产引用；所有变更文件均无 U+2726 / U+FFFD；新增代码无隐藏斩杀提示、视频插播或新增游戏版本硬锁。两份清单均仍为 version 1.0.9、dependencies []、affects_gameplay false。没有带出宿主 DLL / 反编译代码。原分支 HEAD 不动。
- 原生路线角标沿用既有路径/优先级与总控资产。新增的投票头像只面向受支持的地图点容器；游戏私有 API 后续变化可能使可选视觉安全降级。未启动实际 STS2、未写玩家数据、未验真实网络房间与鼠标点击流程，因此不能据隔离 2/4 号镜像演示或编译契约声称实际多人联机已过。
- 复验资料：work/dispatch/logs/wo002_verify/ 下的构建与 5 组测试日志、tenround-final.log、render-final.log、media-final.log、final-audit.json、Godot 夹具 record.gd/stress.gd（位于 godot 子目录）。本回执和两个交付媒体在 gitignore 忽略区，需总控按原流程查看及决定如何备份。

## 最终交付文件（实际读回）
- work/dispatch/captures/wo002_campfire_proof_sheet.png | 2,573,006 bytes | SHA-256 C4B87B75FEEC07FC7CC8B215F7485CD3FA0BD4DC0271E89A0A681397A56E2C83
- work/dispatch/captures/wo002_campfire_60fps.mp4 | 15,382,431 bytes | SHA-256 CF474B072039B715EA461A2236EE2B0FB26490A234A0EAB89029FAF846B8EA64
