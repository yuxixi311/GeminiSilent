# WO-002R7 独立验证回执｜10 套独立姿态 × 双语实录

**结果：独立立绘、画面、双声道、回归和五件交付物通过。一个工单文字口径留给总控裁定：图片无损，库存音频导入不是无压缩。** 所有结果来自本轮冻结后的本机工作树；不以制作自测代替独立测试。未启动游戏、读取玩家数据、切换分支、提交、拉取、推送、打包 PCK、写 Steam mods 或做发布。

工作树：C:\Users\13531\.codex\worktrees\gs-b06-next\GeminiSilent；wip/b06-next，HEAD 21731ef8355b305c9ad4353984869064136d10fe。五件覆盖前的 R6 SHA 与 55bd176 中存档回执逐一对照。已读 work/dispatch/WO-002R7.md、适用 AGENTS.md、技术规范及 catalog；catalog 的旧五处身体引用未作为运行真值。两份清单未变：version 1.0.9、affects_gameplay=false、dependencies=[]，无游戏版本硬锁；无新增游戏状态修改、隐藏击杀提示或剧透。

## 1. 实际人员与写入范围

- /root/wo001_b62（Godot 制作，gpt-6.2-astra / ultra）：godot/GeminiSilentIcons/gemini_silent_icons/scripts/hakimi_rest_site_sprite.gd（+40/−26），SHA-256 5AF58D4A20841FF8D574B1DA9ACDA6CAD6EFAAFC15BBE3BD3CD48D6C8FD2BDE3。下表五份新 sidecar 在 godot/GeminiSilentIcons/gemini_silent_icons/scenes/，由 Godot 生成。

- b06_camp_clone_body.png.import：90BAEA034855FBC4D7618D322886A3CD647266E0E2D8C81AE1E03E4E8EB0F219

- b06_camp_cook_body.png.import：D21D8B9BFEBFC99CA9AD413B96C137487365B6628AF1E79323F1B67E1219A17D

- b06_camp_evolve_body.png.import：B4E259A0F086BD18FF74A9091574E5F4A1F7C17FFC1E15721BD5FC279B1B2725

- b06_camp_hatch_body.png.import：DCC93CC37025B13782B9A2CA8759E28DCC4FEA637913D3F43612B01ABA9B152E

- b06_camp_restore_body.png.import：9C200B3D22D3A207401B74F63DE6BC3410976DD4512618B3E1A8B8A853E2C9F6

- /root/wo001_a62（契约测试，gpt-6.2-astra / ultra）：tests/CampfireMapRoutes/Program.cs（+3/−1）、新增 tests/CampfireMapRoutes/PoseAssetContracts.cs。定位 REACTIONS 的实字面路径、独立解码 PNG，新增 42 条；逐文件 SHA：

  - tests/CampfireMapRoutes/Program.cs：C2655376C8E45117900CAD19D774B851B7BDC649B24B5DFA01C371BB7915A98A

  - tests/CampfireMapRoutes/PoseAssetContracts.cs：833F4CE4D3A63E0782A521FFEBA5FA78B37B48ACC60444F7B700D46AB44B42DA

- /root/wo002_verify（独立验证，gpt-6.2-astra / ultra）：不改上述业务／测试／签收素材；仅写工单指定五件 captures、此回执、隔离验证日志与夹具。主工作树未暂存。

## 2. 冷导入、构建与执行命令（成功项退出码均 0）

Windows .NET SDK 9.0.321；Godot 4.5.1.stable.mono.official.f62fdbde1；RTX 4070 Ti、NVIDIA OpenGL 3.3.0 610.88。以下 ENGINE、PY、G、S、B 依次是该 Godot、Python、空缓存隔离工程、只读宿主托管目录与 BaseLib 引用目录；D 是 work/dispatch/logs/wo002r7_verify，F=D/frozen。

```text
git rev-parse HEAD; git branch --show-current; git status --short; git diff --numstat; git diff --check
PY -B D/setup.py; PY -B D/guard.py pre.json
ENGINE --headless --path G --editor --import
dotnet clean src/GeminiSilent.Mod/GeminiSilent.Mod.csproj -c Release -p:Sts2ManagedDir=S -p:BaseLibDir=B
dotnet build src/GeminiSilent.Mod/GeminiSilent.Mod.csproj -c Release -p:Sts2ManagedDir=S -p:BaseLibDir=B
dotnet build src/GeminiSilent.Mod/GeminiSilent.Mod.csproj -t:Rebuild -c Release -p:Sts2ManagedDir=S -p:BaseLibDir=B
dotnet run --project tests/SettingsUi/SettingsUi.csproj -c Release [同上两个引用参数]
dotnet run --project tests/DamageImpact/Impact.csproj -c Release [同上]
dotnet run --project tests/IntentNumbers/IntentNumbers.csproj -c Release [同上]
dotnet run --project tests/CampfireMapRoutes/CampfireMapRoutes.csproj -c Release [同上]
PY -B -m unittest discover -s tests/StatusEffects -v
ENGINE --headless --verbose --path G --fixed-fps 60 --audio-driver Dummy --quit-after 1700 --script res://<fixture>.gd
  fixture: stress / geom / contract / bannercheck
ENGINE --path G --rendering-method gl_compatibility --resolution 1280x800 --fixed-fps 60 --disable-vsync --script res://<probe>.gd
  probe: pose-scan / texture7 / finger7 / lift / lift_alt / positive_lift / positive_lift_alt / band / band_alt /
         digstate / digstate_alt / screen-audit / dig-ears / hatch-scan / hatch-ears
PY -B F/{clearance,clearance_alt,positive_lift,positive_lift_alt,clearband,clearband_alt,digquad,hatch-results}.py [分别执行]
PY -B D/posepost.py
R4_LANG=zh|en|dual ENGINE --path G --rendering-method gl_compatibility --resolution 1280x800 --fixed-fps 60 --write-movie F/<lang>.avi --quit-after 2100 --script res://record.gd
PY -B F/media.py zh / en / dual [分别执行]
ffmpeg -i <该语Godot AVI> -map 0:v:0 -map 0:a:0 -frames:v 1944 -t 32.4 -c:v libx264 -crf 17 -preset veryfast -pix_fmt yuv420p -c:a aac -b:a 512k -aac_ms 0 -aac_pns 0 -aac_is 0 -cutoff 22000 -movflags +faststart <该语 MP4>
ffprobe -show_streams -show_format -of json <MP4>; ffmpeg -i <MP4> -map 0:v:0 -f framemd5 -
PY -B F/{av,band-audio,digcheck,beatimgs}.py; PY -B D/{fullfluid,stereo,tone,vis,finalmeta}.py [分别执行]
PY -B D/guard.py post.json; PY -B D/receipt7.py
```

冷复制排除源 .godot 缓存；25 项隔离输入逐字节与工作树/HEAD一致，引擎 25 个新生成导入清单 source_md5 均匹配。14 张角色/破壳图冷导入后 10,747,904 个 alpha 与 2,040,462 个 alpha=255 的 RGB 像素对照源图，0 差。10 个非睡姿运行时路径及 1024² RGBA 解码 SHA 两两互异；HEAL 两个原版睡姿单独核对。9 张新/更新图和其余签收 PNG 均 mode=0、无 mipmap。

**保留项：**§1明确要求新增五份 PNG sidecar 无损；§2括号如作“包括 WAV 的全部 mode=0”解，则该字面指标未达。11 份历史签收 WAV sidecar 均是 Godot WAV compress/mode=2（QOA）、force/mono=false、trim/normalize=false；WAV 不适用 mipmap。11 个源 WAV 完全等于 R6。此次未越权改音频导入，不将“真立体”误称“无压缩”。是否另改无压缩交总控。

clean/build/Rebuild 均 0 警告、0 错误。实际四个 C# Exe（非 dotnet test 空跑）+ Python：SettingsUi 140/140=12+8+10+110；DamageImpact 53/53；IntentNumbers 418/418；CampfireMapRoutes 1701/1701=1534 策略+93适配+32字幕+42姿态/像素；StatusEffects 35/35；**总计 2347/2347，0 跳过。**

Godot：10 轮、总计 110 次动作，640/640；每轮退出后 orphan=0、nodes_delta=0、音频=0、tween_delta=0、弱引用保留=0（给音频线程排空，非一退场即假定样本释放）。geom 517/517、脚锁误差 0；18 种 locale 标签的综合契约 11125/11125；独立点火横幅 64/64。2/4 镜像时逆变换保证文字正向；热关移除气泡/横幅但未中断动作或 RestChime。KINDLE 双语唯一例外都是 BONFIRE LIT，无面板或尖尾。交互绘制路径无 ReactionInk/_draw_reaction、线框几何或视频播放，实际三层使用签收纹理；录制夹具的框线/背景不在生产交互内。

## 3. 十套人物实绘及全 11 项状态

四席×双语×142帧×11，共 12,496 个活跃/衰减状态。以下是原 PNG 所有非零 alpha 像素凸包经实际逐帧变换后的屏幕 y 极值；舞台顶线111、底线719，画面本身高800。脸/面板及尖尾按对应前额猫耳区域（HEAL按整张睡姿可见轮廓），数字是最小像素间隔，不是审美判断。
|选项|图像与姿态|锚点（源像素）|身体 y 范围|面板/尖尾距|Sprite 峰值|
|---|---|---|---:|---:|---:|
|KINDLE|双臂高举，火在头顶|512,−16|256.69–712.93|87.24 / 无尖尾|14|
|LIFT|单腿后翘，眨眼、指尖托星|705,50|268.26–712.94|117.29 / 106.75|13|
|SMITH|低位侧身箭步，外伸捏卡|905,388|296.25–713.26|67.58 / 65.73|15|
|MEND|身体前倾，单脚后翘，双掌送出法阵|875,415|303.86–713.42|79.44 / 71.01|16|
|DIG|跃步双手托箱，箱在头顶|515,24|272.00–712.95|111.23 / 100.59|16|
|HEAL|蜷睡；两种睡姿按席位轮换|睡姿自有锚点|222.36–713.21|12.54 / 2.22|14|
|COOK|侧身跪坐，圆锅在膝前地面|805,855|386.58–714.28|87.68 / 78.75|14|
|CLONE|背身结印，残影外错，烟在本体之后|330,415|310.47–713.29|80.76 / 71.25|13|
|RESTORE|侧身浮空，怀表在掌前|878,255|263.31–696.40|44.35 / 33.71|11|
|HATCH|并腿半蹲捧蛋，飞盖、壳杯和翼猫分离|688,395|313.12–712.97|79.41 / 68.81|16|
|EVOLVE|后仰蓄力，能量柱与三色光效分层|515,490|269.00–713.12|68.34 / 67.69|14|

两姿基准 y=267/284，12,496 次脚锁误差 0。落地是接触基准，不把 0-based 强 alpha 像素行与原画基准混同；源图 alpha>127 的站姿末行 968–969、RESTORE 933。RESTORE 使用专图（脚本锚点 878,255），源画本身离地，画面有轻呼吸而非强迫脚贴地；观察实录怀表-2π一周倒转。

**LIFT：**对比星球＋全装饰和只显示主体，四席双语 208 对真实 GPU 截帧、24,960 个不透明指尖 RGB 样本，最大差 0.0000；球实际源中心 y=44.802–49.983，对准指尖上方。两姿共 2,272 组采样，球和框/尾至少30.66/62.48px；所有非零调制 alpha 的可见装饰整纹理矩形到框/尾最小 24.32px（本夹具）；制作侧另一组舞台采样报告13.68px，两者均独立高于10。

**SMITH / DIG：**858 帧分层实绘，SMITH 新脸/面板/尖尾前层 RGB 峰皆0；DIG 前景分 Flare/Shard/Mote/全层，新耳脸强 alpha 左右各20,909/20,061源采样，前景峰0，无强覆盖。箱子三步上移，标准席每步3.772px、镜席3.496px；2,272状态箱到新头部/面板/尖尾最小7.47/33.93/25.01px。0.583s揭晓。保留光柱峰值增益对照：同镜原图层累计亮度比1.4224。

**COOK / CLONE / HATCH：**跪姿锅在膝前而非悬于肩旁；气泡 y=−215，到整人物轮廓垂直净空68.46px（含尾）。CLONE 两身完整，烟位于残影与主身之间，主身回眸清晰；残影最坏全包围矩形仍在演示安全区内，离其最近边2.63px（不是仅距头顶的数值）。HATCH 泡 y=−305、气泡尾至整人物轮廓垂直净空68.77px。

HATCH 独立含半帧偏移采样 2,272 次，原画非零alpha凸包逐帧比较；数值为可见件到真实新脸耳 / 面板 / 尖尾（px）。

- Prop：3.53 / 142.47 / 150.15。

- EggCrack：4.88 / 149.89 / 156.41。

- ShellTop：5.15 / 125.88 / 149.13。

- Spirit：7.06 / 124.89 / 141.40。

- ShellBottom：4.88 / 167.20 / 169.91。

相同头耳区域按实际alpha隔离前景，左/右源采样17,306/15,036，Crest/Flare/Shard各层和合层强覆盖0，RGB峰0。裂纹第55帧 alpha=.99999；第75帧（1.25s）整蛋和裂纹均0，飞盖/下壳/翼猫均1；飞盖相对位移(+75.50,−51.96)，第104帧到(+110,+46)/1.45rad。逐帧实看：先完整蛋、裂纹亮起、上盖飞走、下壳留掌，翼猫继续扑翅而非整蛋图替换；头与文本可见。

MEND 第6光点在 .379/.380/.381s 的 alpha=.00703/0/.00172；位置连续（相邻切换步不超过.12本地单位），没有一帧跳飞。KINDLE 六火星在0/.07/.13/.14s均透明，.15s峰.01390、.16s峰.05297。双语实录逐段有动作与声音，无预录插片。

## 4. 双语 60fps 与 12 段流畅度

单人席 scale=(.82,.82)、y=480；Seat02 scale=(−.76,.76)、y=492。相机保持1:1；每语11项＋第二席点火，12×162=1944帧，32.400s，H.264 High、1280×800、avg/r_frame_rate=60/1；AAC-LC 48kHz立体声同长，编码显式禁用 MS/IS/PNS。中文/英文按画面实录分别编码，不共用截图。各1944不同整帧（含 HUD）；角色区分别作相邻/动作时段差值，下表是中文全画幅解码逐相邻帧（每段161差）的 RGB 绝对差均值，单位0–255，MidTail区间1.50–2.00s；比较对象为真实覆盖前R6同镜头，不把更换姿态导致的变化当掉帧。
|片段|R6→R7 平均帧差|R7 P95|R6→R7 最大|R7 峰所在帧|R6→R7 MidTail|
|---|---:|---:|---:|---:|---:|
|KINDLE|0.5902→0.5920|1.8615|2.6888→2.6855|12|0.4066→0.4071|
|LIFT|0.9257→0.9301|1.6807|2.1873→2.2653|7|0.7681→0.8150|
|SMITH|0.9677→1.0249|3.3990|5.8398→5.7082|20|0.5977→0.6289|
|MEND|0.9757→0.8425|2.1886|3.9004→3.0766|12|0.6492→0.5678|
|DIG|0.5885→0.5501|1.7296|2.1956→2.1545|8|0.2350→0.2110|
|HEAL|0.4804→0.4784|1.0198|1.3729→1.3787|3|0.4466→0.4471|
|COOK|1.0232→0.7218|1.6979|3.0108→2.0861|7|0.4480→0.2874|
|CLONE|0.6927→0.6905|2.0294|3.5502→3.6567|10|0.4253→0.4099|
|RESTORE|0.7476→0.7095|1.5785|2.1418→2.0433|7|0.5182→0.4730|
|HATCH|0.6440→0.5067|1.5493|2.9642→1.9861|7|0.3839→0.2518|
|EVOLVE|0.9297→0.9087|1.8270|3.5394→3.2191|53|0.7905→0.8049|
|KINDLE02|0.5147→0.5146|1.5865|2.3321→2.3273|12|0.3512→0.3505|

中文和英文十二格均直接取对应实录，按后/中/前三层标注，取样帧（段内）45/39/24/41/38/43/60/24/52/75/60/45；双镜像独立同帧113。已人工查看两语拼板、HATCH 九帧分镜、第二席正向铭文。图鉴展示的是独立 Godot 原生脚本真实GPU，不是游戏内合成截图。

## 5. 成片音画：不下混的 24 段证据

实际 MP4 解码为 L、R；对 11 份当前签收源分别求 L、R、L−R 互相关及偏移；旧 R5 音源只作为负对照。24段最小 L/R=.996930、L−R=.997266，最大绝对偏移10.7256ms（门槛 .985/15ms）。左右非相同信号；从首/末有声段单独相关最小分别.99865/.99872，覆盖整个原音节长度。新音源最后20ms数字静音、末50ms均≤−90.7dBFS；末100ms HATCH约−76.5、EVOLVE约−75.6dBFS，不声称全≤−77。整段音轨解码无削波；四倍过采样真峰最高−1.44dBTP，原 WAV 无满幅削顶。各段音尾后的底噪至多−143.78dBFS。
|语言/段|L|R|L−R|偏移ms（L/R/差）|首/末有声0.2s最低相关|
|---|---:|---:|---:|---|---|
|zh/01 KINDLE|0.999954|0.999967|0.999877|1.38/1.38/1.38|0.99980/0.99998|
|zh/02 LIFT|0.998754|0.998467|0.998561|10.73/10.73/10.73|0.99949/0.99872|
|zh/03 SMITH|0.999773|0.999724|0.999669|9.39/9.39/9.39|0.99923/0.99996|
|zh/04 MEND|0.999877|0.999841|0.999721|8.05/8.05/8.05|0.99991/0.99990|
|zh/05 DIG|0.999854|0.999833|0.999634|6.71/6.71/6.71|0.99999/0.99925|
|zh/06 HEAL|0.999811|0.999770|0.999708|5.37/5.37/5.37|0.99992/0.99974|
|zh/07 COOK|0.998530|0.998387|0.998908|4.06/4.06/4.06|0.99939/0.99922|
|zh/08 CLONE|0.999051|0.999037|0.998750|2.72/2.72/2.72|0.99892/0.99933|
|zh/09 RESTORE|0.999941|0.999951|0.999898|1.38/1.38/1.38|0.99865/0.99992|
|zh/10 HATCH|0.996962|0.996930|0.997266|10.73/10.73/10.73|0.99942/0.99889|
|zh/11 EVOLVE|0.999760|0.999753|0.999731|9.39/9.39/9.39|0.99976/0.99990|
|zh/12 KINDLE|0.999954|0.999967|0.999882|8.05/8.05/8.05|0.99980/0.99999|
|en/01 KINDLE|0.999954|0.999967|0.999877|1.38/1.38/1.38|0.99980/0.99998|
|en/02 LIFT|0.998754|0.998467|0.998561|10.73/10.73/10.73|0.99949/0.99872|
|en/03 SMITH|0.999773|0.999724|0.999669|9.39/9.39/9.39|0.99923/0.99996|
|en/04 MEND|0.999877|0.999841|0.999721|8.05/8.05/8.05|0.99991/0.99990|
|en/05 DIG|0.999854|0.999833|0.999634|6.71/6.71/6.71|0.99999/0.99925|
|en/06 HEAL|0.999811|0.999770|0.999708|5.37/5.37/5.37|0.99992/0.99974|
|en/07 COOK|0.998530|0.998387|0.998908|4.06/4.06/4.06|0.99939/0.99922|
|en/08 CLONE|0.999051|0.999037|0.998750|2.72/2.72/2.72|0.99892/0.99933|
|en/09 RESTORE|0.999941|0.999951|0.999898|1.38/1.38/1.38|0.99865/0.99992|
|en/10 HATCH|0.996962|0.996930|0.997266|10.73/10.73/10.73|0.99942/0.99889|
|en/11 EVOLVE|0.999760|0.999753|0.999731|9.39/9.39/9.39|0.99976/0.99990|
|en/12 KINDLE|0.999954|0.999967|0.999882|8.05/8.05/8.05|0.99980/0.99999|

以每段触发为 0s。音频事件以指定频段包络上升变化测量，频带/窗口不同会有毫秒级差别；不是把整段波形偏移当作每个音的峰。首席 KINDLE 视觉.150s/音.1505，Seat02音.1575；SMITH 白金爆闪/镀金.350、前摇音.0557/后一记所选频带上升.3680；DIG 三步后.583揭晓，四个音的上升.0637/.2353/.4049/.5975；COOK 锅压缩.067/.267/.467/.667、出锅/爆星.883，同段音.0627/.2612/.4618/.6613/.8818；CLONE 烟.133/低音.1295；RESTORE 八记实测音.1425/.3321/.5226/.7122/.9028/1.0933/1.2829/1.4725；HATCH 闪.933/破音.9267；EVOLVE 四脉冲.283/.650/.900/1.183，音.2902/.6473/.9147/1.2001。LIFT 实录持续旋转（0→4.792rad）、HEAL 梦蝶展翅；MEND 法阵由.099膨胀至.739。音色和表现力最终归总控美术/听感签收。

## 6. 工作区成品（逐字节复读取 SHA-256）
|相对 work/dispatch/captures/|规格|字节|本轮 SHA-256|被覆盖 R6 SHA-256|
|---|---|---:|---|---|
|final-seat2.png|1280×800|488,321|C4E66CF9DBE21C79BCC7E4E65B57237AD47FED32A53392293A165C3326B59F6B|1E1427CC86563672A4F43EDA461457748236806912AF4F5D42F406DA743E41AF|
|wo002_campfire_60fps_zh.mp4|1280×800 / 60fps / 1944帧 / V/A 4149001/375493 b/s|18,376,257|DAE669BD72D62863139EDF73E616E65C99BED8D5AA7264F9704A2E57200D0DDC|79C253CC87D5DB5D23E10C28B72FCC646F839541710194755ED42D3701839260|
|wo002_campfire_60fps_en.mp4|1280×800 / 60fps / 1944帧 / V/A 4171942/375493 b/s|18,469,033|F5BEF29C3712ECC3037F33E35C81108966C552DFAD5F2F4D8130B90805773D1A|6D275828B582504DA8DECAC97FA6ACF423AC2702BE5EF74A53FA96C81683F135|
|wo002_campfire_proof_zh.png|5120×2400|4,134,666|5A6DCA69AFC52FE663D173360F8E3884443A86E158E520AED0E5AF7422F03576|6B3EDC82E811BF0544ED7E2AF8A83A101990E6A214AF24B962B0A5830AFFD024|
|wo002_campfire_proof_en.png|5120×2400|4,235,250|4B49CA5F6A6443EF2D5F36E7EF8DB248410AC2557A979A1A72DE0F0171DDD794|D7D93464FAB9DB0EEFE602CA773CC81EF0EFE8AB39FE888F0F6451AC4B62483C|

## 7. 签收源、失败记录和边界

25项签收资源只读。下列 SHA-256 均按工作文件原始字节，与 HEAD blob 内容一致；PNG 在 gemini_silent_icons/scenes/、WAV 在 gemini_silent_icons/sfx/。

- b06_camp_clone_body.png：A23886E628BD2A00EBEE2DD763BB3456E357BE71ED0FAEC53A88CB707447951D

- b06_camp_cook_body.png：633247C4912D5EE4CFAC10AA6F3F87615A0746CB905C0E7116171C7E494A47AE

- b06_camp_dig_body.png：9C43A82DE1187EBB5E18F1F5B2A55F2D902ADC9941FD895A816B1A47E91887DF

- b06_camp_evolve_body.png：0870F4280EFA4AF79EDBBE40DF385DF572C495C6BA94DD62C347999B997C1698

- b06_camp_hatch_body.png：EEF0D10287FD97EBE43E4D120D9CE54EC644BA3EEA7BB6170EEDAB03918B40BA

- b06_camp_kindle_body.png：463269B96BE9C7BEAD55D8CAD5C50AE00690ACE6253065B1268BBC652F6A1B99

- b06_camp_lift_body.png：316F2C4A6A2EF7F1FDFB58C3A310E86F205F56FC0C60E29699959CCA7242D5E8

- b06_camp_mend_body.png：074148F72969A8F97935456CF1C2E26DE00439B68CB67089AA9A98455155D42A

- b06_camp_restore_body.png：CB27D26477DA7D390FC5DCE81F98767E8580C1851519DBAD7F8352FD360BB09C

- b06_camp_smith_body.png：0C770478DD9AFC7846A9FE4FE9BE4765F0D7BAF4FFB27408F81D8B39FDBC663F

- b06_camp_hatch_egg_crack.png：4BC43851F2A81D08EB0CD72D78349223CF2C8B0177930907E2BE57DF6176CB6D

- b06_camp_hatch_shell_bottom.png：B25E78B4CB836777CD64683CBA62B823D7E4E73B59B230D721636419F03AC398

- b06_camp_hatch_shell_top.png：BAFE4CEA261B30449FB862659555D1B20C9921690833BC0CC437B46954B0AAF0

- b06_camp_hatch_spirit.png：A83ABA077874DDAFB59BCE3B4E62838BAB38610CB74ECF15DA0F85BFBAA10CB2

- b06_sfx_camp_clone.wav：1A2B6897BD0E0BD828F923CFAF781E545BC08BCC219159106FDF5C6B17FCECBD

- b06_sfx_camp_cook.wav：ACDD119E34245F61AB07967C11C89D60A5D2126EE3587B86D598B18FD59EDCD7

- b06_sfx_camp_dig.wav：EE52796D834DAFB27910696344AFDCCBDA60DF7D8A9F099F73105C5E53C9565C

- b06_sfx_camp_evolve.wav：A88E48B9AE7DD6D829CB50095EE97391918ED9F3AB7E1EDE296DEC95E231D8DC

- b06_sfx_camp_hatch.wav：CC9CA63F8056288F7FE045E8A8C2F7E4548077D46ECD50A97D6985DB42003524

- b06_sfx_camp_heal.wav：8ABC9748DEE7BB8B0330DF3A43A42E63312899D4617C17AA47749FF0DBB84E52

- b06_sfx_camp_kindle.wav：BA6FC741D1F90B1EFBBC024539079D49D579962FAB12A959A61269D6AE4270FB

- b06_sfx_camp_lift.wav：62C34C6245D7BDB4AC24358605FADBA27AEC9E86DD475A1E0030B6611AD4ED05

- b06_sfx_camp_mend.wav：83E94C6F3D4974FB8DFD60A17AE768A5BE3966F7DAF7F4C8492132D9AE81A6DC

- b06_sfx_camp_restore.wav：E18F8AFBCFA5B296D160B7B558EB95F3E62EF4FC009D49E0D215C7EFEEDB6FC1

- b06_sfx_camp_smith.wav：CEEC03E5F1F3E6E92C0B04A981E740E295DA3913C8BCDF7CDDAC8FAC9DF9B218

59个未改C#（排除已声明测试 Program.cs）、382个原有.import、372个PNG、14个WAV 均核对索引与验证前后指纹；文本区分工作树 CRLF，仅二进制数据用原字节对 Git。五个新 sidecar 和生产脚本亦前后不变。未删改签收图像；没有为通过测试降低姿态/字幕/音频门槛。

验证夹具记录：初版用旋转后的轴对齐**整张裁边矩形**限制 719 安全线，将 MEND 的透明角误报26次（exit 3）；改为完整视口检验刚性包围框，并另用源图所有非零 alpha 的凸包限制同一719底线，重跑12,496状态0误，MEND 实墨底713.42。旧 DIG 定位器仍输出 R5 固定耳区/发丝坐标的二维投影，不能移作 R7 耳区结论；用新原画的真实耳脸遮罩及 GPU 前景隔离判定。冷音频属性检查初稿把 WAV 参数名写成 edit/force_mono（exit 1），按实际 force/mono=false 更正，重新核实25/25；没有更改任何素材或导入参考。两次夹具失误都不记为生产修复。制作侧在冻结前调整过 CLONE 烟的绘制层次；独立验证只针对冻稿。

使用固定步长录制保证媒体 60fps，不能据此声称发布游戏里持续 60fps 或四人联机已验。未启动实际游戏，宿主时序、第三方共存、真实玩家界面/联机和主观美术均待总控。§2的WAV无压缩字面项按前述明确保留。无自动 GitHub 备份或发布。
