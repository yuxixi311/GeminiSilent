# WO-002R9｜独立质检回执：治疗漫画特写、原十动作冻结、双语终版

**结果：通过工程、画面、音频和交付验收，待总控最终美术听审及GitHub备份。** MEND 第4格真GPU第31帧(0.516667s)，EVOLVE 第11格仍第75帧(1.25s)。两份全片、两份拼板及二号镜像图均已真实更新并原字节复读。

工作树 C:\Users\13531\.codex\worktrees\gs-b06-next\GeminiSilent；wip/b06-next；HEAD 7c3922e390fb978e645572ca6e368c90edd8bb86；上一轮签收 ef6f32c。已读取 work/dispatch/WO-002R9.md、适用AGENTS、catalog、技术规范。没有切换main、拉取或推送、提交、发版、PCK、Workshop、Steam mods、实装游戏启动、读取玩家存档。

## 1. 实际分工、模型及完整变更

- /root/wo001_b62（制作，gpt-6.2-astra / ultra）：仅下面两文件。
- /root/wo002_verify（独立质检，gpt-6.2-astra / ultra）：冻结后从空缓存独立执行全部构建/测试/真实GPU录制/比较/声音分析；写入5件指定交付物和本回执。R9没有修改C#测试。

- godot/GeminiSilentIcons/gemini_silent_icons/scripts/hakimi_rest_site_sprite.gd（+132/−10）：B3B2B9F1AE8942B3EBB9CD75F643B0A117A528F85F638E009E115EBE378BB27A。
- godot/GeminiSilentIcons/gemini_silent_icons/scenes/vfx/b06_vfx_mend_cutin.png.import：76BDD0571903035FC1BE20FC13D2A0ADDC768A276A78B669F75905E820470B2A；UID uid://bfivisyl8wmdd，官方 mode0、mipmaps/generate=false。

所有原有PNG/WAV、C#、其他 sidecar 及清单无工作树修改；HEAD对 ef6f32c 的签收源差分恰为 MEND body替换及cutin新增。11 WAV与R8原始字节不变。两份manifest仍version1.0.9 / affects_gameplay=false / dependencies=[]，无版本硬锁；未新增隐藏击杀内容。

## 2. 独立冷缓存、实际执行与结果

Windows .NET SDK 9.0.321；Godot 4.5.1 stable mono f62fdbde1；RTX 4070 Ti、OpenGL 3.3 NVIDIA610.88；ffmpeg/ffprobe 9.1。D=work/dispatch/logs/wo002r9_verify，F=D/frozen，G=F/godot；ENGINE为Godot4.5.1 console，PY为含scipy/Pillow的既有python；S/B为只读宿主托管/BaseLib引用目录。以下最终通过的命令均exit0，两次额外过严格全片对照另列。

```text
git rev-parse HEAD; git branch --show-current; git status --short; git diff --numstat; git diff --check
PY -B D/setup.py; PY -B D/guard.py pre.json
ENGINE --headless --path G --editor --import
dotnet clean src/GeminiSilent.Mod/GeminiSilent.Mod.csproj -c Release -p:Sts2ManagedDir=S -p:BaseLibDir=B
dotnet build src/GeminiSilent.Mod/GeminiSilent.Mod.csproj -c Release -p:Sts2ManagedDir=S -p:BaseLibDir=B
dotnet build src/GeminiSilent.Mod/GeminiSilent.Mod.csproj -t:Rebuild -c Release [同上引用]
dotnet run --project tests/SettingsUi/SettingsUi.csproj -c Release [同上]
dotnet run --project tests/DamageImpact/Impact.csproj -c Release [同上]
dotnet run --project tests/IntentNumbers/IntentNumbers.csproj -c Release [同上]
dotnet run --project tests/CampfireMapRoutes/CampfireMapRoutes.csproj -c Release [同上]
PY -B -m unittest discover -s tests/StatusEffects -v
ENGINE --headless --verbose --path G --fixed-fps 60 --audio-driver Dummy --quit-after 1700 --script res://<fixture>.gd
    stress / geom / contract / bannercheck
ENGINE --path G --rendering-method gl_compatibility --resolution 1280x800 --fixed-fps 60 --disable-vsync --script res://<probe>.gd
    texture7 / pose-scan / portrait9 / portrait9_outer / cutin_ab9 / cutin_time9 / finger7 /
    lift / lift_alt / band / band_alt / digstate / digstate_alt / screen-audit / dig-ears / hatch-scan / hatch-ears
ENGINE --path <R8 / R9隔离工程，分别运行> --rendering-method gl_compatibility --resolution 1280x800 --fixed-fps 60 --disable-vsync --script <同一绝对路径compare10.gd>
R4_LANG=zh|en|dual ENGINE --path G --rendering-method gl_compatibility --resolution 1280x800 --fixed-fps 60 --write-movie F/<lang>.avi --quit-after 2100 --script res://record.gd
PY -B F/media.py zh; PY -B F/media.py en; PY -B F/media.py dual
ffmpeg -i <对应Godot AVI> -map 0:v:0 -map 0:a:0 -frames:v 1944 -t 32.4 -c:v libx264 -crf 17 -preset veryfast -pix_fmt yuv420p -c:a aac -b:a 512k -aac_ms 0 -aac_pns 0 -aac_is 0 -cutoff 22000 -movflags +faststart <对应MP4>
ffprobe -show_streams -show_format -of json <MP4>; ffmpeg -i <MP4> -map 0:v:0 -f framemd5 -
PY -B F/{clearance,clearance_alt,clearband,clearband_alt,digquad,hatch-results,av,band-audio,digcheck,beatimgs}.py [各自]
PY -B D/{posepost,stereo,tone,fullfluid,finalmeta}.py [各自]
PY -B D/guard.py post.json; PY -B D/receipt9.py
```

冷复制整个项目，不复制.godot。29/29 当前签收源原字节及引擎导入缓存 source_md5一致。18张签收PNG导入后的11,796,480个alpha逐项与文件一致；2,328,241个全不透明RGB完全一致，且所有alpha≥20的RGB均一致。Godot官方 fix_alpha_border 对边缘低alpha RGB作正常预处理：MEND body有6,351个、cutin有4,540个 1≤alpha≤19 的像素RGB不同；全部alpha保持，不把无损压缩错误解释为禁用引擎边防预处理。10个非睡姿的1024²独立立绘路径和解码SHA仍两两唯一；HEAL保留两种睡姿。11音频按原QOA mode2导入，不下混、不裁尾、不归一化；本工单图片无损不声称音频无压缩。

Release clean、普通build、Rebuild全0 warning/0 error，所有退出0。SettingsUi140/140=12+8+10+110；DamageImpact53/53；IntentNumbers418/418；CampfireMapRoutes1701/1701（1534策略+93适配+32字幕+42姿态）；StatusEffects35/35。实际执行四个C# Exe而非空跑dotnet test；合计2347/2347。

10轮×11次（中英和镜向交替），640/640；声音线程排空才计量每轮WeakRef/WAV、节点/孤儿/Tween回基线，均0漏。geom517/517，18 locale综合11269/11269（18种绘画资源），横幅64/64。KINDLE两语唯一约定BONFIRE LIT，2/4位正字，遮文字热关保留动作/音效；0交互线框绘制、0视频播放；每项Sprite2D峰≤16（含人和道具）。

## 3. MEND 独立真实画面、轨迹及防遮

新原画实墨范围 x206..778 / y95..969（1024²）；指缝针尖眼、反派遮半脸姿势，伸手法阵准确锚定(810,452)。PaintedBackdrop 的Cutin用手绘512² RGBA及blend_mix，非add混白；1人+1道具+1Aura+1Crest+1Cutin+5Petal+6Mote=16。逐帧实际状态四席×两语言×2布局×142，每次4544状态；独立另换相反偏置边缘补充2272状态的外侧极限（两次2272包含各相同中心样本，不能把它们说成4544个互异配置）。
|t秒（帧）|左幻影局部x/y|scale|alpha|背景Aura RGBA|一片花瓣alpha|
|---|---|---:|---:|---|---:|
|0.0000 (0)|-223.00/-245.00|0.780|0.00000|8c2effdb|0.000|
|0.2000 (12)|-199.02/-245.00|0.799|0.73640|8c2effec|0.000|
|0.4667 (28)|-195.00/-245.00|0.820|0.86000|8c2efff1|0.950|
|0.4833 (29)|-195.00/-245.00|0.820|0.86000|8c2efff0|0.949|
|0.5167 (31)|-195.00/-245.00|0.820|0.86000|8c2effee|0.945|
|0.5667 (34)|-195.00/-245.00|0.820|0.86000|8c2effeb|0.934|
|0.7167 (43)|-195.00/-245.00|0.820|0.86000|8e3dfeda|0.863|
|0.9000 (54)|-198.41/-243.05|0.820|0.65056|9a91f7b2|0.694|
|1.2667 (76)|-208.98/-237.01|0.820|0.00144|a9ffee8e|0.246|
|1.3000 (78)|-209.00/-237.00|0.820|0.00000|a9ffee90|0.329|
|1.6667 (100)|-209.00/-237.00|0.820|0.00000|a9ffeeb0|0.833|

中心终态(-195,−245)，入场(−223,−245)，峰alpha.86、scale.82，标准席全纹理宽344.27屏幕px。0.5167s实际呈现左漫画黑影/亮瞳、右薄荷掌前治愈与花瓣、顶部两行字幕，构图由完整帧人工目检。背景紫色延续同框峰段，0.72–1.28s渐退，1.30s采样alpha0，后段只有治愈层；保持2.32身体/2.36气泡收尾。Mote[5]在 .379/.380/.381s alpha .007027/0/.001561，贴图切换前1ms局部位置连续，差 0.1337px；不是重生新节点。

两次中心＋边界位置混合夹具：4544次状态执行，脸耳前景真实alpha区域18,244,160个投影RGB采样、全效面板5,850,120个、尖尾470,688个，峰均0。外侧极限的整张Cutin纹理视口最小8.00px；人物本体实墨下缘最大712.88（两姿脚锁267/284、脚锁误差0.000px），低于719，修复R8备用席720.14的小越线。

完整合成 vs 只隐藏Cutin的40组GPU非零对照：166,880个强不透明主体墨迹样本RGB差峰0；切换前后实际产生182,578个差异>0.035采样，其中暗部816、亮部37964，证实源漫画保留黑影和可见亮部。.5167s四席两语每张改变约5220–6255个隔3px格点；不是挂了却不可见。30/60/120/240fps分步至相同时点与热关共151/151（位置/尺度/alpha差≤.003），文字关闭不切动作。

## 4. 其余十项 R8 冻结：节点级、画面级与编码级明确区分

原R8隔离脚本SHA 592C3DB9502376233E941F1D9481C706DCC1BC4C10CD1EA4E703EB99C34360E7；独立R9轨道无改动这10项。实际全11项×4席×2语×142=12496状态，已有11360非MEND状态的身体/气泡/道具/世界变换、脚锁、节点数和相关字段逐项严格相等；双语成片活跃阶段的每帧角色、各VFX节点参数及调制遥测在非MEND项均值相等。

**同一真实GPU夹具隔离空闲背景层**（两版都隐藏相同 idle 层，保留全部实际交互人物、道具、字幕及原生VFX）：各10项×4席×2语×7时间采样（帧4/16/39/60/75/117/135），共560张1280×800全帧RGBA不同场景哈希配对100%逐帧相同。成对清单SHA256 DD10272FF03DE0485E1B0F5DB1EC68D325BBEA5DBBE091E8E25D7CD952DB2D1B。EVOLVE 1.25s、HATCH破壳、所有十项表现均包含在实证中。

完整MovieWriter未隐藏 idle 时，各非MEND段（含Seat02）源AVI整帧和扣除HUD的1280×608中心裁区，均107/162帧对R8完全相同；其余55集中于交互入/退淡时原闲置层在画面内的帧。这一差异不是仅页脚；局部样例在身体区域。**不声称完整全片像素恒等。** 原 idle 代码/源未变，且去闲置层后十项全560同一，符合交互不变而原闲置/粒子状态不完全确定。H.264重编码还产生微差。
|片段|raw AVI相同R8/R9 ZH/EN（每段162）|最终H264相同帧ZH/EN|
|---|---|---|
|KINDLE|107/107|0/0|
|LIFT|107/107|26/24|
|SMITH|107/107|0/0|
|MEND|0/0|0/0|
|DIG|107/107|9/9|
|HEAL|107/107|0/0|
|COOK|107/107|85/85|
|CLONE|107/107|0/0|
|RESTORE|107/107|0/0|
|HATCH|107/107|68/70|
|EVOLVE|107/107|0/0|
|SEAT02|107/107|0/0|

既有防遮独立复测：LIFT 两姿2272状态装饰到框/尾最少14.20px>10，球至框≥30.66，指尖208组A/B、24960强不透明采样RGB峰0。SMITH/DIG独立858帧分层，脸耳与框尾峰0；DIG三拍标准席3.772px/镜席3.496。HATCH2272含半帧状态对新头/框/尾无碰，五件头部最紧间距3.53px；1.25s飞盖(+123.25,−86.34)、杯与翼猫清楚分开，保R8精准时序。CLONE残影及身体完整、COOK露汤面等既有演出复用560帧真像素及原生参数对照，未改动作/锚点。

## 5. 全部12段流畅度与双语实录

镜头保持标准0.82/y480，Seat02水平镜0.76/y492；每语12×162=1944帧、32.400s，H.264 High 1280×800 avg/r_frame_rate=60/1；两部48kHz AAC-LC真双声道同长，编码显式禁MS/IS/PNS。各1944个解码整帧MD5不同（含HUD），角色区另有真实原生运动差验证；中文、英文拼板分别从自己的实录取样，段内帧45/39/24/**31**/38/43/60/24/52/75/**75**/45；镜像双栏独立57帧。两个成片及镜像图均已目检。

同一分辨率R8与R9中文逐相邻帧绝对RGB差统计（每段161个差值，0–255）；MidTail=1.50–2.00s。
|场景|均值R8→R9|P95 R9|峰值R9@帧|MidTail R8→R9|
|---|---:|---:|---:|---:|
|KINDLE|0.5909→0.5908|1.8615|2.6850@12|0.4071→0.4069|
|LIFT|0.9783→0.9807|1.6924|2.3055@7|0.8896→0.8896|
|SMITH|1.0241→1.0281|3.4016|5.7078@20|0.6293→0.6288|
|MEND|0.9452→1.0538|2.7469|4.0895@14|0.6202→0.5980|
|DIG|0.5471→0.5479|1.7128|2.1590@8|0.2110→0.2109|
|HEAL|0.4798→0.4809|1.0252|1.3770@3|0.4462→0.4465|
|COOK|0.7255→0.7226|1.6949|2.0815@7|0.2801→0.2802|
|CLONE|0.6803→0.6808|2.0364|3.6553@10|0.4069→0.4077|
|RESTORE|0.7072→0.7044|1.6292|2.0537@7|0.4725→0.4738|
|HATCH|0.5125→0.5128|1.5763|1.9857@7|0.2539→0.2540|
|EVOLVE|2.0230→2.0255|3.9453|6.0249@75|1.9437→1.9435|
|KINDLE02|0.5142→0.5138|1.5958|2.3301@12|0.3511→0.3513|

## 6. 最终AAC真立体24段：逐声道、完整音节、时间

11签收WAV与R8字节一致。正式成片解码按L/R/L−R分别与当前签收源互相关；最低L/R=.996930、差分=.997266、最大绝对偏移10.7256ms，门槛.985/15ms；无削波和截断，4倍过采样真峰最高−1.371dBTP。初尾声段单独匹配如下（不取仅中段峰）。
|语言/段|L/R/差分|偏移 ms L/R/差分|首/末有声相关最低值|
|---|---|---|---|
|zh 01 KINDLE|0.999954/0.999967/0.999877|1.3832/1.3832/1.3832|0.99980/0.99998|
|zh 02 LIFT|0.998754/0.998467/0.998561|10.7256/10.7256/10.7256|0.99949/0.99872|
|zh 03 SMITH|0.999773/0.999724/0.999669|9.3878/9.3878/9.3878|0.99923/0.99996|
|zh 04 MEND|0.999877/0.999841/0.999721|8.0499/8.0499/8.0499|0.99991/0.99990|
|zh 05 DIG|0.999854/0.999833/0.999634|6.7120/6.7120/6.7120|0.99999/0.99925|
|zh 06 HEAL|0.999811/0.999770/0.999708|5.3741/5.3741/5.3741|0.99992/0.99974|
|zh 07 COOK|0.998530/0.998387/0.998908|4.0590/4.0590/4.0590|0.99939/0.99922|
|zh 08 CLONE|0.999051/0.999037/0.998750|2.7211/2.7211/2.7211|0.99892/0.99933|
|zh 09 RESTORE|0.999941/0.999951/0.999898|1.3832/1.3832/1.3832|0.99865/0.99992|
|zh 10 HATCH|0.996962/0.996930/0.997266|10.7256/10.7256/10.7256|0.99942/0.99889|
|zh 11 EVOLVE|0.999656/0.999603/0.999098|9.3878/9.3878/9.3878|0.99980/0.99988|
|zh 12 KINDLE|0.999954/0.999967/0.999882|8.0499/8.0499/8.0499|0.99980/0.99999|
|en 01 KINDLE|0.999954/0.999967/0.999877|1.3832/1.3832/1.3832|0.99980/0.99998|
|en 02 LIFT|0.998754/0.998467/0.998561|10.7256/10.7256/10.7256|0.99949/0.99872|
|en 03 SMITH|0.999773/0.999724/0.999669|9.3878/9.3878/9.3878|0.99923/0.99996|
|en 04 MEND|0.999877/0.999841/0.999721|8.0499/8.0499/8.0499|0.99991/0.99990|
|en 05 DIG|0.999854/0.999833/0.999634|6.7120/6.7120/6.7120|0.99999/0.99925|
|en 06 HEAL|0.999811/0.999770/0.999708|5.3741/5.3741/5.3741|0.99992/0.99974|
|en 07 COOK|0.998530/0.998387/0.998908|4.0590/4.0590/4.0590|0.99939/0.99922|
|en 08 CLONE|0.999051/0.999037/0.998750|2.7211/2.7211/2.7211|0.99892/0.99933|
|en 09 RESTORE|0.999941/0.999951/0.999898|1.3832/1.3832/1.3832|0.99865/0.99992|
|en 10 HATCH|0.996962/0.996930/0.997266|10.7256/10.7256/10.7256|0.99942/0.99889|
|en 11 EVOLVE|0.999656/0.999603/0.999098|9.3878/9.3878/9.3878|0.99980/0.99988|
|en 12 KINDLE|0.999954/0.999967/0.999882|8.0499/8.0499/8.0499|0.99980/0.99999|

WAV末20ms数字静音；EVOLVE末100ms约−75.68/末50ms约−90.70dBFS，窗口不同不虚称全≤−79.8dB；成片末100ms约−76.50，完整尾音至末后底噪。保留R8 EVOLVE .28/.64/.90蓄力、1.18峰、首帧1.1833s，双语整段源波形匹配；COOK四拍和.883出锅/DIG.583揭晓/HATCH.933闪/KINDLE.15火星/CLONE.133烟时点保留。听感风格由总控认可，不将相关性当作美术听审。

## 7. 指定交付与SHA256

五个新成品都来自当次Godot实录，write_movie源AVI→H264/AAC（不是静态拼图插播）。以下目录work/dispatch/captures/。临时同目录写、回读并原子替换；五个SHA均不同于R8。
|文件|规格|字节|新 SHA-256|R8 SHA-256|
|---|---|---:|---|---|
|final-seat2.png|1280×800|483,709|4F7BBCCCB1481F217EAB6436CF8D835ECF2C97C61A3C87B6DB1DEEA933594B22|062A2D0D0B8DE7DF15A8FE88E3B94181B17D16AFD2195436C15FC4B305FEB9B1|
|wo002_campfire_60fps_zh.mp4|1280×800, 1944帧, 32.4s, V/A bps 4605890/375374|20,226,198|6FD8A0AB6173B7373F7FDDC68D262B883080F1CFD3F613691E92D8FF07B0578B|1FC4918DF58B976F3F48DA72AB99D008FE08F5A48E26174170813C3A9159AB51|
|wo002_campfire_60fps_en.mp4|1280×800, 1944帧, 32.4s, V/A bps 4624619/375374|20,302,019|25892025DBA26A3D854270AAFDDE1131D03BFE08F1D8B55D2A98B59B7283C09C|A7650ED0D17A74502E6D004F372606B60B22C87B38621C75D6A1B4AE8C618E90|
|wo002_campfire_proof_zh.png|5120×2400|4,568,015|D7A09EBB366C6830D9F7FC87176AEC08455C71B0B67CB098B591D7143C55973A|5E06DA95C01E894DE9066071E75D9E5E7DAAAED8617974EE25454682EED6AFE7|
|wo002_campfire_proof_en.png|5120×2400|4,676,805|162380ACBF85527E05DCA7541162A73E82DB0966A5858413D036A84D8216E689|42220FC7E6CB68AF02D5345A56433B95DC0D19489761D9D1BB737E46A5DAB871|

29/29签收素材原始字节SHA（与HEAD及预/后签名一致）：

- b06_camp_clone_body.png：A23886E628BD2A00EBEE2DD763BB3456E357BE71ED0FAEC53A88CB707447951D

- b06_camp_cook_body.png：633247C4912D5EE4CFAC10AA6F3F87615A0746CB905C0E7116171C7E494A47AE

- b06_camp_dig_body.png：9C43A82DE1187EBB5E18F1F5B2A55F2D902ADC9941FD895A816B1A47E91887DF

- b06_camp_evolve_body.png：0870F4280EFA4AF79EDBBE40DF385DF572C495C6BA94DD62C347999B997C1698

- b06_camp_hatch_body.png：EEF0D10287FD97EBE43E4D120D9CE54EC644BA3EEA7BB6170EEDAB03918B40BA

- b06_camp_kindle_body.png：463269B96BE9C7BEAD55D8CAD5C50AE00690ACE6253065B1268BBC652F6A1B99

- b06_camp_lift_body.png：316F2C4A6A2EF7F1FDFB58C3A310E86F205F56FC0C60E29699959CCA7242D5E8

- b06_camp_mend_body.png：ECA69511DBE93ACEC4012E0DA7EBD67EE1AA971CF8AF4A54F89B4341C2CB21CB

- b06_camp_restore_body.png：CB27D26477DA7D390FC5DCE81F98767E8580C1851519DBAD7F8352FD360BB09C

- b06_camp_smith_body.png：0C770478DD9AFC7846A9FE4FE9BE4765F0D7BAF4FFB27408F81D8B39FDBC663F

- b06_camp_hatch_egg_crack.png：4BC43851F2A81D08EB0CD72D78349223CF2C8B0177930907E2BE57DF6176CB6D

- b06_camp_hatch_shell_bottom.png：B25E78B4CB836777CD64683CBA62B823D7E4E73B59B230D721636419F03AC398

- b06_camp_hatch_shell_top.png：BAFE4CEA261B30449FB862659555D1B20C9921690833BC0CC437B46954B0AAF0

- b06_camp_hatch_spirit.png：A83ABA077874DDAFB59BCE3B4E62838BAB38610CB74ECF15DA0F85BFBAA10CB2

- b06_vfx_evolve_circle.png：B0F2A1C57F7862B2291023F1B5767D6C2DA02D11A0E7BF7725329104A67EAD99

- b06_vfx_evolve_nova.png：44172F5F4EDBE213A7128082B32A18EDD5C42B7ADC7BDE6253FA76A9A550A338

- b06_vfx_evolve_pillar.png：27F7DE2F02A338EB9602911EAA9D03602B538F028F27E1EC732D730FD5BDDE3F

- b06_vfx_mend_cutin.png：C678F4308ED93104F8426FB752187AF985A299FD6C40C91C41100EA914070EC0

- b06_sfx_camp_clone.wav：1A2B6897BD0E0BD828F923CFAF781E545BC08BCC219159106FDF5C6B17FCECBD

- b06_sfx_camp_cook.wav：ACDD119E34245F61AB07967C11C89D60A5D2126EE3587B86D598B18FD59EDCD7

- b06_sfx_camp_dig.wav：EE52796D834DAFB27910696344AFDCCBDA60DF7D8A9F099F73105C5E53C9565C

- b06_sfx_camp_evolve.wav：7CE3DB1771BAF231AF5DC60D5EBD9603A39A0CD9D1355ED877079229426B7AD1

- b06_sfx_camp_hatch.wav：CC9CA63F8056288F7FE045E8A8C2F7E4548077D46ECD50A97D6985DB42003524

- b06_sfx_camp_heal.wav：8ABC9748DEE7BB8B0330DF3A43A42E63312899D4617C17AA47749FF0DBB84E52

- b06_sfx_camp_kindle.wav：BA6FC741D1F90B1EFBBC024539079D49D579962FAB12A959A61269D6AE4270FB

- b06_sfx_camp_lift.wav：62C34C6245D7BDB4AC24358605FADBA27AEC9E86DD475A1E0030B6611AD4ED05

- b06_sfx_camp_mend.wav：83E94C6F3D4974FB8DFD60A17AE768A5BE3966F7DAF7F4C8492132D9AE81A6DC

- b06_sfx_camp_restore.wav：E18F8AFBCFA5B296D160B7B558EB95F3E62EF4FC009D49E0D215C7EFEEDB6FC1

- b06_sfx_camp_smith.wav：CEEC03E5F1F3E6E92C0B04A981E740E295DA3913C8BCDF7CDDAC8FAC9DF9B218

全部61个原有C#、390个原有.import、376个PNG及14个WAV索引与前后工作字节指纹完全一致；PNG/WAV Git原字节与工作树全同，既有文本CRLF单独处理。生产脚本及1份新增官方sidecar仍为冻结散列。

## 8. 异常与限制

首次隔离复制命令自动权限审核超时，未执行，随后拆为已授权范围内的明确隔离目录创建与验证脚本，成功；无绕过安全要求。独立 compare9.py / compare9_stage.py 对整帧全相等的附加断言首次真实exit1（不是全部相同）；保留数据，另按同源空闲层控制的 compare10.gd 真实配对560/560，两次项目执行exit0；不隐藏自然入退淡差异。旧DIG探针的旧坐标覆盖不作R9证据，以新图耳脸强alpha验证为准。夹具verbose提示没有宿主.NET项目程序集，独立真实C# Release测试另跑。制作侧另报4176断言及560独立帧，通过；本回执仅以上独立实际结果为准。

媒体固定60fps不是游戏实时持续60fps承诺；四人联机、宿主补丁实际时序、游戏内真实布局、硬件/音频后端性能及主观美术仍待总控。无提交或推送、无发布或部署。
