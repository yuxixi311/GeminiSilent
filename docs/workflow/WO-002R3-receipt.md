# WO-002R3｜手绘营火与中英双套实录：独立验收回执

**结果：工程门禁通过，交 Gemini 目视验收。** 11 项实时原生演出各有纯中文、纯英文气泡，两份视频及两份 4×3 标注拼板分别独立渲染。LIFT 的星球和全部可见手绘特效都通过气泡净空检查。其他部分演出的背层光效可掠过气泡背后，见下文，不作“所有特效零接触”陈述。

## 1. 分工、基线与工作树
- 工作树 C:/Users/13531/.codex/worktrees/gs-b06-next/GeminiSilent，分支 wip/b06-next，起止 HEAD c030583f3ac7088b6e5c756421ad69d57f88dc89。开工核对工单、项目规范、地图营火技术说明与锚点目录。
- WO-002R3-CSharp-Locale（/root/wo001_a62，实际 gpt-6.2-astra / ultra）：SceneCharacterPatch.cs +10/-2；CampfireMapRoutes/Program.cs +25/-1。游戏语言非空优先，否则惰性查询引擎；去空格、不分大小写、统一分隔符。增加 59 个策略和 5 个编译契约断言。未改结算、联机事件路由、返回值。
- WO-002R3-Godot-VFX（/root/wo001_b62，实际 gpt-6.2-astra / ultra）：只改营火脚本 +300/-103，新增 12 份引擎纹理导入描述。按实施代理交接，调过梦蝶位置和笔刷闪光收束；独立验收以最终脚本和本次实录为准，未将其自测混入下列数字。
- WO-002R3-Verify-Dual-ZH-EN（/root/wo002_verify，实际 gpt-6.2-astra / ultra）：只写 work/dispatch/logs/wo002r3_verify/ 隔离项目和证据、指定 5 个 captures 文件及本回执；未改业务、清单和制作资产。未提交、暂存、拉取、切 main、推送、打 PCK、发版、启动已装游戏、写 Steam mods 或上传 Workshop。
- 相对 HEAD 3 个修改 + 12 个未跟踪导入描述，零暂存，git diff --check exit 0。全部 361 个已跟踪 PNG 在验证开始和结束重新计算 Git blob 字节标识匹配 HEAD，含 5 张签收立绘和 12 张新手绘特效。两清单 version 1.0.9 / dependencies [] / affects_gameplay false 未改，无最低版本硬锁。差异无隐藏斩杀信息或玩法预测。
- 完整业务差异文件与工作树 SHA-256：
- godot/GeminiSilentIcons/gemini_silent_icons/scripts/hakimi_rest_site_sprite.gd · BBE6F5E3B87A2BA7F08EE27317E4339215E58B58861A6CDCF0A0BE6E2809470F
- src/GeminiSilent.Mod/Patches/SceneCharacterPatch.cs · 2EB50D4993E6D2020B09C131AD70ACD8D03C7C2AFB4338A2F8F6BD34C795CE7B
- tests/CampfireMapRoutes/Program.cs · A989B37B6A1D310527BE08714C519831BF448D0D56EBD7B86AEA0293AB15E9A9
- godot/GeminiSilentIcons/gemini_silent_icons/scenes/vfx/b06_vfx_cloud_puff.png.import · 098AF999AB16850ED22469D0140801D2E3C1CDB99CB3116889E481AFF2A38C0E
- godot/GeminiSilentIcons/gemini_silent_icons/scenes/vfx/b06_vfx_crystal_spark.png.import · A134D19B135D7DBFE028541738FDFE3986CBA433949AB84B434397E011A5E648
- godot/GeminiSilentIcons/gemini_silent_icons/scenes/vfx/b06_vfx_dream_butterfly.png.import · 38CCB9111D232940BE2DD705A692E86EC5E8C5ED638CA9AACAD479C35BA12BF6
- godot/GeminiSilentIcons/gemini_silent_icons/scenes/vfx/b06_vfx_godray_beam.png.import · ED783FD28906C73459D45B80C9623425D238F2B00D1A580DA9419A1DF6182028
- godot/GeminiSilentIcons/gemini_silent_icons/scenes/vfx/b06_vfx_heal_orb.png.import · 5CF8BD6741779A968B5950358E8E5F6886883C51A0C2079B9E912110277F7DE5
- godot/GeminiSilentIcons/gemini_silent_icons/scenes/vfx/b06_vfx_heal_petal.png.import · 5258862A88761C7214DDD17B583A9629F5D33D19FAD94A351952F16BB58AB64A
- godot/GeminiSilentIcons/gemini_silent_icons/scenes/vfx/b06_vfx_p5_slash.png.import · 8B0513A60F34D9FE80FF5853D637EAC8C4591CA533DAC6E50D22A8541753C56D
- godot/GeminiSilentIcons/gemini_silent_icons/scenes/vfx/b06_vfx_petal.png.import · FAE28DAD20EB41173904D81965FF3F2803D054C594D116A73D61E2F17399A59E
- godot/GeminiSilentIcons/gemini_silent_icons/scenes/vfx/b06_vfx_restore_clock.png.import · 92487DFD037F010CE9F1A61A03171972A86D1AADD1B7F89D1EC5B0A76DDC292F
- godot/GeminiSilentIcons/gemini_silent_icons/scenes/vfx/b06_vfx_starburst.png.import · 9657A725200EABF528385854E9088A105B51A0E045461321CC5DC720891ADB51
- godot/GeminiSilentIcons/gemini_silent_icons/scenes/vfx/b06_vfx_sun_star.png.import · 7033639DF531FEAD0DC3762F53F5245C497F43117DE437432B940B024E0AF933
- godot/GeminiSilentIcons/gemini_silent_icons/scenes/vfx/b06_vfx_wind_ribbon.png.import · 51E71EEECFE067FBAD165D1CD401AB26A70773126CD7C37FD456E504DF3E7CAE

## 2. 资源与动作
独立复制完整 GeminiSilentIcons 到空项目目录（不复制 .godot 缓存）；Godot 4.5.1 mono f62fdbde1 --headless --path <隔离项目> --editor --import，exit 0。12 张 RGBA 的 .import 全部 compress/mode=0、mipmaps/generate=false；从源文件 MD5 到新 .ctex 的导入记录逐项匹配。12 张真实纹理全部在两部实录中加载。对两姿/四席 LIFT 钩取副本时还将引擎读取的 5 张站姿纹理与当前 PNG 全部 alpha 像素逐一比对，差异为零。
- 独立静态扫描交互定义区（const REACTIONS 起）与最终运行树：无 ReactionInk / _draw_reaction / _burst / _draw_star4 或 draw_arc / draw_line / draw_polyline / draw_circle / draw_colored_polygon / draw_polygon，亦无视频播放器。顺序 PaintedBackdrop → ContactRig → PaintedForeground → ReactionBubble，前后两层使用实际纹理 Sprite2D；Add 用于柔光、束光、星耀，普通材质用于纸瓣、钟、云烟、笔刷和梦蝶。原有 idle 睡姿梦境并非此移除范围；HEAL 对既有背景环降至 30%。保留原气泡 UI 面板和三角尾；展示页分隔线不是演出粒子。
- MEND 明细若每样分配独立节点会超过 16；第 6 颗光斑在开场复用为掌前手绘星芒再换回光斑，落实全部贴图效果且不越限。RESTORE 怀表位于 (915,256) 掌前动态锚点；不是线框表盘，也不宣称与掌中心某个像素逐帧重合。
- 工单优先于既有锚点目录内两条中英混排文案；KINDLE、MEND 的中文实际已移除夹带英文。测试只在独立副本中更正期望值，未改总控目录。下列从新实录读取的气泡与实测 Sprite 数来自最终引擎（计角色、道具）：

| 项目 | Sprite 数 | 中文字幕 | 英文字幕 |
|---|---:|---|---|
| KINDLE | 13 | 愿太阳常伴！ | Long may the sun shine! |
| LIFT | 13 | 力量 +1！这颗星星才十吨重～ | STR +1! Just ten tons of starlight~ |
| SMITH | 11 | 让我看看你真正的样子吧！ | Show me your true form! |
| MEND | 16 | 治愈术～（放心，这次绝对是正经回血！） | Heal! (100% wholesome healing, promise~) |
| DIG | 16 | 哒呐呐呐——！本喵挖到宝贝啦！ | Da-na-na-naa! Shiny treasure! |
| HEAL | 14 | 再睡五分钟就去爬塔……呼喵～ | Five more minutes, then we climb... zzz |
| COOK | 13 | 烤得刚刚好！猫猫特制星辉大餐～ | So tasty! Chef Hakimi's special~ |
| CLONE | 12 | 影分身之术！一张变两张～ | Shadow Clone! Now there's two of us~ |
| RESTORE | 11 | 时光倒流～完好如初啦！ | Rewind the stars~ Good as new! |
| HATCH | 12 | 咦？蛋的样子好像……！ | Oh? The egg is hatching! |
| EVOLVE | 14 | 进化之光！快看它在发光～ | Evolution light! Something's changing~ |
| SEAT02 | 13 | 愿太阳常伴！ | Long may the sun shine! |

## 3. 独立执行的命令与计数
机器 DESKTOP-UETTH13，.NET SDK 9.0.321，Godot 4.5.1 Mono，FFmpeg/ffprobe 9.1；下列终版进程均 exit 0。
1. dotnet clean / build src/GeminiSilent.Mod/GeminiSilent.Mod.csproj -c Release -p:Sts2ManagedDir=<本机游戏 managed 引用> -p:BaseLibDir=<本机 BaseLib 引用>，各 **0 Warning / 0 Error**。
2. 依次 dotnet run --project <项目> -c Release 带相同参考属性，实际运行四个 Exe：tests/SettingsUi/SettingsUi.csproj **140/140**（12+8+10+110）；tests/DamageImpact/Impact.csproj **53/53**；tests/IntentNumbers/IntentNumbers.csproj **418/418**；tests/CampfireMapRoutes/CampfireMapRoutes.csproj **1627/1627**（1534 策略含 59 语言，93 编译契约）。python -B -m unittest discover -s tests/StatusEffects -v **35/35**。合计 **2273/2273**（原 2209 + 64），并非 2273 场游戏。
3. Godot --path <隔离项目> --headless --verbose --audio-driver Dummy --fixed-fps 60 --script res://stress.gd：十轮交替中英触发所有 11 项，覆盖中断替换、自然结束与活动时退场；**640/640**；每轮 orphan=0、节点/音频节点/Tween 增量=0、混音线程排空后 WAV weakref=0，无退出泄漏。
4. --headless --script res://geom.gd：两姿 11 项、9 个时间点，**514/514**；脚锁 y=267/284 最大误差 0.000000；2.17 秒身体/气泡 alpha 0.55348/0.75647，2.32 秒为 0/0.05539，2.36 秒后清理。--headless --audio-driver Dummy --fixed-fps 60 --script res://contract.gd：**10657/10657**；18 个语言输入×11项，实查中英字符与正确文案，镜向正基、热关气泡不切音效/动作、主动清理、每件纹理与混合模式、总 Sprite 均 ≤16。
5. GPU --rendering-method gl_compatibility --resolution 1280x800 --fixed-fps 60 --script res://lift.gd / res://lift_alt.gd：实测 **4 席 × 2 语 × 2 姿 × 142 帧 = 2272 帧**，每轮 1159/1159 检查。用包含原星球全部非零 alpha 像素面积的凸包按实际变换计算，到面板矩形/三角尾的最小距离为 **14.9778 / 76.3804 px**。对全部可见 LIFT 手绘贴图用整张变换矩形（保守包含透明区）检查面板及尾，两轮合计 24944 个矩形，最小净距 **41.2100 px**，不计 3px 面板阴影；实施代理在其独立布景报告的 22.75px 并非此采样的测值。
6. RTX 4070 Ti / OpenGL 3.3。两次分别 R3_LANG=zh / en，Godot --path <隔离项目> --rendering-method gl_compatibility --resolution 1280x800 --fixed-fps 60 --write-movie <zh/en.avi> --script res://record.gd。每语 12×162=1944 内容帧，最后一段也是同语单独 2 号镜像位；另以 R3_LANG=dual 真实渲染 162 帧，取同画面下左右镜像中英实拍，没有将旧截图拼进去。单人席位 (.82,.82)/y=480，二号 (-.76,.76)/y=492，每语核对 1692 个实际面板位置、镜向与字幕，最低上沿 y=117.0763 >111；两套 GPU 及单独双语 GPU 均 0 SCRIPT/GPU ERROR。
7. FFmpeg -map 0:v:0 -map 0:a:0 -frames:v 1944 -t 32.4 -c:v libx264 -crf 17 -pix_fmt yuv420p -c:a aac -b:a 192k（去引擎退出时多写的一帧，未补帧）。ffprobe -show_streams -show_format；两部 32.400 秒音画一致。framemd5 全片解码各 1944 个不同帧（含 HUD），另在每段角色区域检查两帧像素差及解码 PCM，24 段均有角色动态且有非静音音轨。独立各从视频抽出 12 个特效帧排成 4 列×3 行的 5120×2400 原分辨率 PNG；每格在顶部带对应语种的动作名和背景/主体/前景标签。
8. **逐项复看和净空例外**：已看过两套 12 格、最新双语同画面以及 KINDLE/DIG/HATCH/二号位的中英近景。DIG 段第 56 帧、HATCH 第 75 帧的晶屑，KINDLE/镜向段第 121 帧的日轮，确与气泡矩形/尾部的投影相交；实际来自背层，面板在前，没有观测到压字、断字或无法阅读。不同于 LIFT 的明确零接触硬门槛，不把这些段写成“零接触”。其余抽样见中英拼板。检测不是安装版联机、Steam Deck 性能、听感母带或任意 UI 缩放认证；固定步长视频 60fps 不代表整机游戏保证稳 60fps。

## 4. 交付与逐字节读回
以下位于 work/dispatch/captures/，只写本单要求的五件；此前历史视频/拼板保持原样。

| 文件 | 实测格式 | 字节数 | SHA-256 |
|---|---|---:|---|
| final-seat2.png | 1280×800 PNG | 475060 | D704AEE6C9A9392B8B35EAE1573CD37DEABFA6438C5CA3FCCFBF4DCFA50D3A9D |
| wo002_campfire_60fps_en.mp4 | 1280×800 H.264/yuv420p；60/1 fps；1944 帧；32.400s；AAC 48000Hz / 2ch | 12874287 | 6DE1371557F6C1C936FA9062810D8C8E8F6F109F0F40CF87DE26EAA0DFB07420 |
| wo002_campfire_60fps_zh.mp4 | 1280×800 H.264/yuv420p；60/1 fps；1944 帧；32.400s；AAC 48000Hz / 2ch | 12747516 | 71FA12EE3E2E18A7EA008AC7500FBED3351BF56E9BA4502D6729356C68F2A9B2 |
| wo002_campfire_proof_en.png | 5120×2400 PNG | 4182533 | F0F555FA2FD603C25F8E34FD8607756D565E8053ACFBBD177E8772FB0CCAAE1F |
| wo002_campfire_proof_zh.png | 5120×2400 PNG | 4075801 | F62607CA7317C71621AF15AFE2F5FD735DFC5B689EBF2142B2AF6B733C8A9232 |

完整证据：work/dispatch/logs/wo002r3_verify/ 中 prepare.log、import.log、clean.log、build.log、5 个各套测试日志、stress.log、geom.log、contract.log、lift.log / lift_alt.log、clearance.log / clearance_alt.log、render-{zh,en,dual}.log 及 .err、media-{zh,en}.log、{zh,en}-probe.json、overlap.log、{zh,en}-overlap-review.jpg，以及同目录验收脚本和 godot/ 独立项目。截帧、实录和回执均按坐标/真实观察描述，未替总控作最终美术签收。
