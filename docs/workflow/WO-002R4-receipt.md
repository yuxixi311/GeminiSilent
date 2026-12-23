# WO-002R4｜BONFIRE LIT 横幅、道具与音画节拍：独立验收回执

**结论：完成工单工程验证，交 Gemini 目视与试听签审。** 两部新实录的 11 条音效均与签收新版 WAV 匹配，而非旧库。五个文件均真实覆盖并与 R3 哈希不同。DIG 的阶梯在独立首验暴露问题，修后重新实录和复测，没有把旧版数据当终验。

## 1. 基线、代理、改动与红线
- DESKTOP-UETTH13，C:/Users/13531/.codex/worktrees/gs-b06-next/GeminiSilent，wip/b06-next，开工和交接 HEAD 均 f919529e5478a82954f2994457d331554f2758b2。已核对完整工单、AGENTS.md、当前 catalog。相对 7056f86 的新资产是**总控预先备份**的 catalog、3 个 PNG 和 11 个 WAV，不是本轮子代理重绘/重制。
- WO-002R4-Godot-Polish（/root/wo001_b62，实际 gpt-6.2-astra / ultra）：Godot 演出脚本与新增横幅 .import。独立首验之后只回修 DIG 三拍；终验实现 SHA-256 4A1A27F335293A8550BEBF8C264A55E4BE63A5D2FA11DEAAF351105EA816973B。
- WO-002R4-Tests（/root/wo001_a62，实际 gpt-6.2-astra / ultra）：仅 tests/CampfireMapRoutes/Program.cs；增 32 个 catalog 文案契约，生产 C#、清单不动。
- WO-002R4-Verify-Dual-ZH-EN（/root/wo002_verify，实际 gpt-6.2-astra / ultra）：仅独立忽略区验证夹具/日志、五个指定 captures 及本回执。生产树完整差异：2 个已跟踪修改 + 1 个未跟踪导入；git diff --check exit 0、0 staged；变更文件：
- godot/GeminiSilentIcons/gemini_silent_icons/scripts/hakimi_rest_site_sprite.gd · SHA-256 4A1A27F335293A8550BEBF8C264A55E4BE63A5D2FA11DEAAF351105EA816973B
- tests/CampfireMapRoutes/Program.cs · SHA-256 11B31B64A381A14D2B63C7D6ADB04C4599A14DD25095638DAAF73A822277A6A8
- godot/GeminiSilentIcons/gemini_silent_icons/scenes/vfx/b06_vfx_bonfire_banner.png.import · SHA-256 36C68B1EA77CC20893615BB4A2755D5F04DF57075701ACD48933F09A65AC06DA
- 两清单仍为 version 1.0.9 / dependencies [] / affects_gameplay false，没有最低版本或隐藏斩杀提示。本轮无提交/暂存/推送/切 main/拉取/发布/Workshop/PCK/写 Steam mods/启动已安装游戏。
- 同步核实所有 362 PNG + 14 WAV 字节匹配 HEAD；验证所用签收资产 SHA-256：
- b06_vfx_bonfire_banner.png · SHA-256 542092B9E23F1C0D4443B112646D80709D26D3C75047858A736685DFAFE6AC39
- b06_camp_dig_chest.png · SHA-256 E89E60DA20DBFBECD190040313FC21FC57A26701A6152DC12B567712A9AE2E46
- b06_camp_cook_pot.png · SHA-256 4E19A66318CDC3664A30CDC9CFC7709C48CBD44B57E725D7638B36F8601BC7F8
- b06_sfx_camp_clone.wav · SHA-256 7A5C253DC244190704D0F60E72DA337195C848BE20FE0132FC7CE685DCDE7C21
- b06_sfx_camp_cook.wav · SHA-256 03A8B12DD1B7500F57AF85FB44053F10FDDBD61A828904E45AD554C1D9C63020
- b06_sfx_camp_dig.wav · SHA-256 78D0A78DAAD49B8C44AF0782D5EF67D54196EE0BA4AD079FFE6661AE2D9800DF
- b06_sfx_camp_evolve.wav · SHA-256 EA1F985A59E6658D1CAEBE81B618A0880784BD816C03933F18EE545CAF334671
- b06_sfx_camp_hatch.wav · SHA-256 4E4DAB46CF34EE14C5A15DAF27A50253285434EB715924E8F0F45E2962A28094
- b06_sfx_camp_heal.wav · SHA-256 271445693841B87DB4557740162B2D1A92C5C4536ED699C3DC5ACAF1CB6AD17E
- b06_sfx_camp_kindle.wav · SHA-256 1FEB9417E20A89E6E28EF75F112BDB7417A7B22C7DFE2FF92096423DABB80123
- b06_sfx_camp_lift.wav · SHA-256 144F492B6C0BC3F9D269F1247E04F352F1F54E8CFFF6DB267ADB91258A325E6E
- b06_sfx_camp_mend.wav · SHA-256 8D10C814E7B7A5ACFBC93879EE719FB3CEC97088954F28CA754EB2007D818E15
- b06_sfx_camp_restore.wav · SHA-256 C6B64FAF93A9E99746F84668874337A02FE9DFA6DC1C328A15CC6DD48ADC5029
- b06_sfx_camp_smith.wav · SHA-256 B3881F63F50241C4043F03AEE48037FC410CF80EB27420D0AC46A0357B700956

## 2. 返工经过与几何
- 首版独立夹具按旧方式在每段 0 秒就步进了一帧。仅修夹具，改为第 0 帧=t0、之后每帧 1/60 秒，并重录；下面均是最终版本。早期 MEND 因新旧和弦相关性较高触发过过严的相似度差距阈值；没有删结果，改为分别公布新/旧对照系数。检查不用素材文件名冒充音轨匹配。
- 首版实际 DIG 0.167/0.333/0.500 秒中心屏幕 y=228.850/228.850/228.785，上移约 0.065px；净空限位抵消了所需三段举箱动作。已回派制作，仅调 DIG，首版 SHA 3B6645C2CCED30B107CA5B17D2F7F74F4ECD95982F27ABAF07B021FBC53014D1。最终独立视频同一镜头，中心屏幕 y（t=0/0.167/0.333/0.500/0.583 秒）：**234.131 / 230.359 / 226.587 / 222.815 / 222.078**；上下按屏幕坐标，数值越小越高。两语实测一致。另独立以四席、两语言、两姿共 2272 个真实引擎帧，对宝箱及整个角色原画按全部非零 alpha 像素的外凸包检验；最小净距（角色／面板／气泡尾）分别为 1.207／11.006／1.666 像素，所有席位各阶至少上升 3.496 像素。对 alpha≥128 源像素逐帧比对，额头/脸（源 y≥98 指定头部区）重叠帧=0；两侧耳/发边区域=0，中央极细翘发区=0，不将工程分区当逐根头发精确解剖。两语实录宝箱完整非透明像素凸包距文字面板或尾巴的最小净距为 1.666px（中文）、1.666px（英文）。
- 正式相机和脚锁不变：11 段单人 (.82,.82)/y480，2号位 (-.76,.76)/y492；脚锁误差 0，BODY_END 2.32。全部 11 项交互段没有 draw_line/arc/polyline/circle/polygon、ReactionInk 等调用，不含插播视频。常驻睡眠背景及演示夹具页眉不是交互特效。
- KINDLE 两语都用 BONFIRE LIT；无气泡面板、无尾。运行树为 Speech/Band, Glow, Caption；羽化位图、32 号 FontVariation、字体链 Cinzel→Trajan Pro→Palatino Linotype→…，本机实际 Palatino Linotype、tracking=3，双层琥珀光/象牙金字。0.28 秒展开完成，1.98 秒拉至 1.05 倍，2.17 秒淡至半透明；镜像 2/4 位字基向为正，文字/声音独立关闭。KINDLE 14 个 Sprite；最满 MEND/DIG 16 个。
- 各自 4 席 × 两语言 × 两姿 × 142 帧 = 2272 帧：KINDLE 横幅至火团透明像素凸包最小 8.785px、至装饰整纹理矩形 3.630px、上沿 117.376>111；LIFT 星球至面板/尾 17.924/74.196px、装饰至面板或尾 40.788px、上沿 117.076>111。独立几何取完整矩形/原图 alpha 凸包，并非看一帧估计。

## 3. 验收命令与结果（停写后重跑）
- 单独新建无 .godot 缓存终验工程；Godot 4.5.1 stable mono f62fdbde1 --headless --path <隔离终验工程> --editor --import，exit 0；3 张新图/11 WAV 的 source_md5 均匹配实际 .ctex 或音频导入记录。横幅 PNG 640×128 RGBA；新箱 384×384、锅 256×256；新 .import compress/mode=0、mipmaps/generate=false。
- .NET SDK 9.0.321，dotnet clean / build src/GeminiSilent.Mod/GeminiSilent.Mod.csproj -c Release -p:Sts2ManagedDir=<本机游戏 managed 引用> -p:BaseLibDir=<本机 BaseLib 引用>，各 exit 0、0 warnings / 0 errors。
- dotnet run --project <项目> -c Release 加同样引用参数，四个 Exe 均实际执行：tests/SettingsUi/SettingsUi.csproj 140/140（12+8+10+110），tests/DamageImpact/Impact.csproj 53/53，tests/IntentNumbers/IntentNumbers.csproj 418/418，tests/CampfireMapRoutes/CampfireMapRoutes.csproj 1659/1659（1534 策略、93 编译适配、32 catalog 逐字/纯语言）。python -B -m unittest discover -s tests/StatusEffects -v 35/35。五套均 exit 0，**2305/2305**。
- Godot --headless --fixed-fps 60 --audio-driver Dummy --script res://stress.gd：10 轮×11项，交替中英，自然收招、中断替换、活跃退房；640/640，每轮 orphan=0、音频节点/Tween/实际节点增量=0；混音线程排空后 WAV 引用=0。geom.gd 514/514；contract.gd 10693/10693（18 输入×11 项 + 挂载、材质、镜向、热关闭）；bannercheck.gd 64/64（有声无幅/静音有幅、字体、扩展与淡出）。全部 exit 0。
- GPU --rendering-method gl_compatibility --resolution 1280x800 --fixed-fps 60 --script res://lift.gd、lift_alt.gd、band.gd、band_alt.gd；各 1159/1159 并退出 0。RTX 4070 Ti OpenGL 3.3；同一相机以 R4_LANG=zh/en/dual --write-movie <独立 AVI> --script res://record.gd，3 次 exit 0、0 SCRIPT/GPU ERROR；单语各 1704 个文字/横幅样本全在画内；另行同屏双语真实录制，取第 42 帧保存 final-seat2.png。
- FFmpeg 9.1 libx264 -crf 17 / AAC 192k、-frames:v 1944 -t 32.4，只去除退出冗帧、不做插帧。ffprobe 核验码流；framemd5 全片解码两份各 1944 不同帧（含 HUD，因此另对每段检测人物、道具区域变化），24 段都有声音。分别查看 4×3 各语全格、镜像高清帧、节拍局部连续实拍截图与逐帧运行时节点轨迹。不把固定录制帧率等同游戏实际 FPS。

## 4. 最终 MP4 的音画实证
秒数以**每次片中切入该动作**为零。FFT 频谱与包络在最终 AAC 解码 PCM 上测量；视觉数值用同一次录制逐帧 Godot 参数，并与相应 MP4 帧比对。画面采样 1/60 秒，声音渐入/连续风声不强行指定单一“峰”；声学特征和视觉峰并不要求振幅每样本相同。新/旧均不是哈希对比：先取最终 AAC 的每段与本次签收 WAV / 7056f86 旧 WAV 的归一化互相关，比较波形形状和起点；Z/E 表示两条成片独立测量。符号为新声音相对该视频段首的延迟。持续声音的局部打击点与整段延迟是不同指标。

| 段 | 新 WAV 秒 | 新相关系数 Z/E | 旧相关系数 Z/E | 延迟 ms Z/E | 中文片内可见/可检测时间（秒） |
|---|---:|---|---|---|---|
| 1 KINDLE | 1.95 | 0.99961/0.99961 | 0.15758/0.15758 | 1.375/1.375 | 横幅渐现；点火特效首显 0.150，火团过冲 0.267；金属/轰鸣中频能量上升 0.144（连续声，不等于唯一脉冲）。 |
| 2 LIFT | 1.35 | 0.99953/0.99953 | 0.07690/0.07690 | 10.708/10.708 | 指尖球持续旋转约 4.79 rad，局部浮动 5.20 源单位；连续蓄力/铃声，未强行拟合单个撞击帧。 |
| 3 SMITH | 1.4 | 0.99973/0.99973 | 0.20362/0.20362 | 9.375/9.375 | 响指段卡片微旋局部极值 0.067，镀金峰 0.350；AAC 响指/铜管 0.054/0.356。 |
| 4 MEND | 1.45 | 0.99921/0.99921 | 0.75686/0.75686 | 8.042/8.042 | 掌前法阵初始缩放 0.099，推掌过冲 0.300；上行和弦附近宽带变化 0.122/0.346，不要求两次孤立打击。 |
| 5 DIG | 1.55 | 0.99947/0.99947 | 0.05512/0.05512 | 6.708/6.708 | 三次回稳及阶梯高度详下；最高音揭晓金闪 0.583；AAC 四次起音 0.066/0.238/0.412/0.590。 |
| 6 HEAL | 1.75 | 0.99983/0.99983 | 0.32862/0.32862 | 5.375/5.375 | 梦蝶扇翅横向缩放 0.119–0.330，首蝶二维轨迹跨度 42.1×38.0；连续安眠和弦无硬拍要求。 |
| 7 COOK | 1.7 | 0.99261/0.99261 | 0.02532/0.02532 | 4.042/4.042 | 四次挤压 0.067/0.267/0.467/0.667；大跳最高/金闪 0.883；AAC 四拍+出锅 0.064/0.262/0.464/0.662/0.882。 |
| 8 CLONE | 1.15 | 0.99935/0.99935 | 0.05023/0.05023 | 2.708/2.708 | 忍术烟初显 0.133，首团透明度峰 0.200；低频嘭声上升 0.148，区别于更早木梆高频。 |
| 9 RESTORE | 1.6 | 0.99914/0.99914 | 0.00773/0.00773 | 1.375/1.375 | 表盘逆转速度峰 0.167/0.350/0.550/0.733/0.917/1.117/1.300/1.500；累计 -6.283 rad。AAC 前数次清晰滴答 0.146/0.336/0.526/0.716/0.906/1.096，间隔约 0.19 秒；尾音弱，不宣称八次响度相同。 |
| 10 HATCH | 1.5 | 0.99909/0.99909 | 0.02077/0.02077 | 10.708/10.708 | 左右摇到位 0.133/0.500；破壳闪峰 0.933；AAC 两摇/破壳 0.126/0.508/0.928。 |
| 11 EVOLVE | 1.65 | 0.99904/0.99904 | 0.03281/0.03281 | 9.375/9.375 | 四次白剪影局部峰 0.283/0.650/0.900/1.183；AAC 加速音型的对应变化 0.288/0.646/0.908/1.188。 |
| 12 KINDLE | 1.95 | 0.99961/0.99961 | 0.15751/0.15751 | 8.042/8.042 | 横幅渐现；点火特效首显 0.150，火团过冲 0.267；金属/轰鸣中频能量上升 0.139（连续声，不等于唯一脉冲）。 |

上述视觉/声学观测时间在两部终片分别测量后相同。
该波形方法验证新版混音/时序与指定 WAV 一致，不是对致敬程度、主观音色或游戏实际输出延迟的签收。独立实施侧小样不是本表的数据源。

## 5. 指定交付物（对目标文件逐字节读回）
均在 work/dispatch/captures/，每个 PNG 原图核尺寸，每部视频为 11 项 + 本语 2 号位；第 1/12 格两语特例均为 BONFIRE LIT，其他 10 项与 catalog 对应语种逐字一致。4×3 的每一格标注该语言的背景/主体/前景。

| 文件 | 实际格式 | 字节 | SHA-256 |
|---|---|---:|---|
| final-seat2.png | 1280×800 PNG | 476963 | EC6D4063D542F3492350AC018D999BDEE3C2C81646F8F1DB1A9862850EA39671 |
| wo002_campfire_60fps_en.mp4 | 1280×800 H.264/yuv420p · 60/1 fps · 1944帧 · 32.400秒 · AAC 48000Hz/2声道 | 13622408 | DDBC3939105000A4C624B688F3EE451390785EA80C9D7A964FF6DCACF58DA982 |
| wo002_campfire_60fps_zh.mp4 | 1280×800 H.264/yuv420p · 60/1 fps · 1944帧 · 32.400秒 · AAC 48000Hz/2声道 | 13514147 | 3CA79F4D78653D0282F937854C6DF5332AA6239C7A3496B0F72434287FB31C4F |
| wo002_campfire_proof_en.png | 5120×2400 PNG | 4187176 | 3BAC4449B46B52FB03DE72231A2CE030F75B5BAFF404C96253D9A1FFED7A3FBC |
| wo002_campfire_proof_zh.png | 5120×2400 PNG | 4092446 | 9B5F24CAB0B4C25D0B6DC483A98835CB954F7EF5C1A2034E767007FD3D7685CD |

被覆盖旧文件均在落盘前与 7056f86:docs/workflow/WO-002R3-receipt.md 对照；旧 SHA-256（上述 5 件均与新版本不同）：
- wo002_campfire_60fps_zh.mp4 · 71FA12EE3E2E18A7EA008AC7500FBED3351BF56E9BA4502D6729356C68F2A9B2
- wo002_campfire_60fps_en.mp4 · 6DE1371557F6C1C936FA9062810D8C8E8F6F109F0F40CF87DE26EAA0DFB07420
- wo002_campfire_proof_zh.png · F62607CA7317C71621AF15AFE2F5FD735DFC5B689EBF2142B2AF6B733C8A9232
- wo002_campfire_proof_en.png · F0F555FA2FD603C25F8E34FD8607756D565E8053ACFBBD177E8772FB0CCAAE1F
- final-seat2.png · D704AEE6C9A9392B8B35EAE1573CD37DEABFA6438C5CA3FCCFBF4DCFA50D3A9D

证据目录：work/dispatch/logs/wo002r4_verify/final/（clean/build、5 套测试、import、stress、geom、contract、bannercheck、clearance/clearband、render-zh/en/dual、media-zh/en、*-probe.json、av-summary.json、band-audio.json、dig-check.json、dig-quad-results.json、beat-zh/en.jpg、godot/telemetry_*.jsonl）。上一级保留初版返修证据。真实联机、已安装游戏音频链路、Steam Deck 持续性能及 Gemini 最终美术/音乐签收均非本验收范围。
