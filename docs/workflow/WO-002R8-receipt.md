# WO-002R8 独立签收回执｜修补与进化更新、五处微调、双语真实 GPU 成片

**结论：交付条件已满足，待总控最终目视/听审及备份。** MEND 暗紫前扑转为薄荷治愈光，EVOLVE 地阵、三龙晶柱和虹彩星爆均在两套成片中真实可见。两张第11格定格1.250s；第71帧(1.1833s)首次出现星爆。回归2347/2347，10轮无残留，24段成片立体声匹配通过。独立验证≠实际装游戏联机或持续60fps性能承诺。

## 1. 实际人员、分支与授权范围

工作树 C:\Users\13531\.codex\worktrees\gs-b06-next\GeminiSilent，wip/b06-next，基线 HEAD 90fdaa3886aebf1a1675b1a102c46440de054b42；R7成品依据 ed2c314 的已归档回执。已读取 work/dispatch/WO-002R8.md、适用 AGENTS、技术规格及 catalog。

- /root/wo001_b62（制作，gpt-6.2-astra / ultra）：仅制作脚本及3官方图片 sidecar。
- /root/wo002_verify（本回执独立验证，gpt-6.2-astra / ultra）：冻结后新建冷缓存，实际跑构建、测试、GPU分层/全片、逐帧/音频分析，输出5件成品和本回执。两者没有共享渲染缓存；制作自报数与下述独立数分列。
- 本轮未改 C#，没有把上一轮测试代理列为 R8 制作者；既有 42项独立姿态契约在本轮真实执行。

生产改动完整清单（共4件）：
- godot/GeminiSilentIcons/gemini_silent_icons/scripts/hakimi_rest_site_sprite.gd：+69/−28；SHA-256 592C3DB9502376233E941F1D9481C706DCC1BC4C10CD1EA4E703EB99C34360E7。

- godot/GeminiSilentIcons/gemini_silent_icons/scenes/vfx/b06_vfx_evolve_circle.png.import：B64E2C67CE27682448B9D1DBE0D291D2A257E6CF3284C4E0EDC01685F566C257

- godot/GeminiSilentIcons/gemini_silent_icons/scenes/vfx/b06_vfx_evolve_nova.png.import：22D66B2F7E847E83FD2803DDCE5EE6CCB8A45CD002436BD7D28B9A2A92E215E5

- godot/GeminiSilentIcons/gemini_silent_icons/scenes/vfx/b06_vfx_evolve_pillar.png.import：C5F1F2FC8B3350D261621B720DF9F823C9CCEEA39F090EBFA93E7012FF6C667D

无其余业务、清单、PNG/WAV 源、原有音频/纹理 sidecar 或 .cs 变更。两份 manifest 保留 1.0.9、dependencies=[]、affects_gameplay=false，无版本硬锁、无剧透隐藏斩杀。本任务不触 main、pull/push、发版、PCK、Workshop、Steam mods；没有启动已安装游戏或接触玩家存档。仅在 work/dispatch/logs/wo002r8_verify 留独立夹具/日志；另在指定 captures 与 receipts 写入交付件。

## 2. 环境、真实执行与返回码

Windows；.NET SDK 9.0.321；Godot 4.5.1.stable.mono.official.f62fdbde1；RTX 4070 Ti / OpenGL 3.3 NVIDIA 610.88；ffmpeg/ffprobe 9.1。下列 D=work/dispatch/logs/wo002r8_verify、F=D/frozen、G=F/godot；ENGINE 指 Godot 4.5.1 console，PY 为含 scipy/Pillow 的 ComfyUI venv；S/B 是只读宿主与 BaseLib 托管引用目录。每个列出的最终命令退出0，夹具初稿异常另列。

```text
git branch --show-current; git rev-parse HEAD; git status --short; git diff --numstat; git diff --check
PY -B D/setup.py; PY -B D/guard.py pre.json
ENGINE --headless --path G --editor --import
dotnet clean src/GeminiSilent.Mod/GeminiSilent.Mod.csproj -c Release -p:Sts2ManagedDir=S -p:BaseLibDir=B
dotnet build src/GeminiSilent.Mod/GeminiSilent.Mod.csproj -c Release -p:Sts2ManagedDir=S -p:BaseLibDir=B
dotnet build src/GeminiSilent.Mod/GeminiSilent.Mod.csproj -t:Rebuild -c Release -p:Sts2ManagedDir=S -p:BaseLibDir=B
dotnet run --project tests/SettingsUi/SettingsUi.csproj -c Release [相同两个引用参数]
dotnet run --project tests/DamageImpact/Impact.csproj -c Release [同上]
dotnet run --project tests/IntentNumbers/IntentNumbers.csproj -c Release [同上]
dotnet run --project tests/CampfireMapRoutes/CampfireMapRoutes.csproj -c Release [同上]
PY -B -m unittest discover -s tests/StatusEffects -v
ENGINE --headless --verbose --path G --fixed-fps 60 --audio-driver Dummy --quit-after 1700 --script res://<name>.gd
    stress / geom / contract / bannercheck
ENGINE --path G --rendering-method gl_compatibility --resolution 1280x800 --fixed-fps 60 --disable-vsync --script res://<name>.gd
    texture7 / pose-scan / finger7 / protect8 / phase8 / lift / lift_alt / positive_lift / positive_lift_alt / band / band_alt
    digstate / digstate_alt / screen-audit / dig-ears / hatch-scan / hatch-ears
R4_LANG=zh|en|dual ENGINE --path G --rendering-method gl_compatibility --resolution 1280x800 --fixed-fps 60 --write-movie F/<lang>.avi --quit-after 2100 --script res://record.gd
PY -B F/media.py zh; PY -B F/media.py en; PY -B F/media.py dual
ffmpeg -i <对应Godot AVI> -map 0:v:0 -map 0:a:0 -frames:v 1944 -t 32.4 -c:v libx264 -crf 17 -preset veryfast -pix_fmt yuv420p -c:a aac -b:a 512k -aac_ms 0 -aac_pns 0 -aac_is 0 -cutoff 22000 -movflags +faststart <对应MP4>
ffprobe -show_streams -show_format -of json <MP4>; ffmpeg -i <MP4> -map 0:v:0 -f framemd5 -
PY -B F/{clearance,clearance_alt,clearband,clearband_alt,positive_lift,positive_lift_alt,digquad,hatch-results,av,band-audio,digcheck,beatimgs}.py [分别执行]
PY -B D/{posepost,bounds8,stereo,tone,fullfluid,details8,finalmeta}.py [分别执行]
PY -B D/guard.py post.json; PY -B D/receipt8.py
```

冷复制整套 Godot 资产、不复制 .godot，首次导入完整重建缓存。28/28 个输入与 HEAD、隔离文件和新缓存 source_md5 相符。17张签收纹理逐像素核对11,534,336个 alpha 和2,214,289个全不透明 RGB，0差；三张 EVOLVE VFX 各512² RGBA、mode=0、无mip。10个非睡姿1024²角色运行时 URI 和解码像素摘要两两独立；HEAL仍为两张原睡姿。11 WAV保留库存QOA导入(mode2、不强制单声道、无 trim/normalize)，R8图片无损要求不等同于WAV无压缩。

Release clean / build / Rebuild 全部退出0、0警告0错误。实际四套 C# Exe + Python：SettingsUi 140/140 (12+8+10+110)；DamageImpact 53/53；IntentNumbers 418/418；CampfireMapRoutes 1701/1701（1534策略、93适配、32字幕、42姿态）；StatusEffects 35/35。**共2347/2347。**

10轮×11动作，中英交替与镜向切换，640/640；每轮声音线程排空后节点、孤儿、Tween、保留的 WAV/播放器引用均回基线。独立几何517/517；18 locale、11项动作与材质综合契约11269/11269（17种图）、BONFIRE LIT 64/64。2/4号镜像处文本正向；热关只移除文字节点，动作与声音仍在。三层手绘 Sprite2D、无交互主动绘线/几何替代或视频播放器。舞台夹具的页眉、背景不属于生产 VFX。

## 3. R8 重点：MEND、EVOLVE 与五处微调

**MEND：**实际新1024²躯干、前倾张爪、压耳暗额。法阵在角色局部(905,349)，最近强 alpha 手部像素(876,332)，33.615源像素；称“指尖前方”而非“与指尖同一像素”。.18/.27/.28s 前摇 Aura/初闪 RGB #8C2EFF，.32s光晕#9B97F7，.36s为薄荷#A9FFEE、日轮/初闪转金#FFE4AF；同一花瓣 alpha 由0→.453→.923。Mote[5] 在 .379/.380/.381s 衰灭至0再出现，换贴图时位置连续（<0.12局部单位）。16 Sprite，无额外节点。

**EVOLVE：**16个=角色1、地阵1、龙柱1、星爆1、光晕1、气带2、前星1、晶屑4、光点4。地阵/晶柱/星爆在 PaintedBackdrop；保护 shader 调节签收纹理不改原图。在1.25s同一画面逐层隐藏，另两层与主体不动：隔3px格点中 RGB差>0.035 的地阵3,884点/柱5,997点/爆11,047点；可见差异峰.631/.784/.667。不是只凭树中挂有不可见节点。
|时点s|地阵缩放X/Y|平面自转参量|龙柱缩放X/Y|星爆尺度 / alpha|主体终闪值|
|---:|---|---:|---|---|---:|
|0.1200|1.188/0.335|0.042|0.470/0.120|0.220/0.000|0.000|
|0.2800|1.420/0.400|0.135|0.578/0.235|0.220/0.000|0.550|
|0.6400|1.420/0.400|0.500|0.889/0.743|0.220/0.000|0.680|
|0.9000|1.420/0.400|0.897|1.091/1.022|0.220/0.000|0.800|
|1.1667|1.420/0.400|1.421|1.193/1.146|0.220/0.000|0.837|
|1.1800|1.420/0.400|1.451|1.210/1.160|0.220/0.000|0.950|
|1.1833|1.420/0.400|1.458|1.210/1.160|0.321/0.015|0.948|
|1.2500|1.420/0.400|1.609|1.197/1.149|1.409/0.950|0.449|
|1.6000|1.420/0.400|2.525|1.070/1.040|1.440/0.814|0.000|
|2.0200|1.420/0.400|3.892|1.070/1.040|1.440/0.710|0.000|

0→.28s地阵展开，平面先旋再压扁于脚下；.28/.64/.90s 三次白影与升柱；1.18s精确采样初尺.22、主体白闪.950，第71/60秒首个非零星爆；1.25s星爆尺度1.409/alpha.950，龙柱1.197×1.149，地阵1.42×.40。实拍前后层：白金人物在彩柱和星芒之前，字幕上方可读，后段不定帧。四席双语MEND/EVOLVE 2272状态：前层对真实脸耳强alpha区域 13,967,120个投影采样，RGB峰0；全特效对面板2,933,771采样、尖尾224,168采样，峰均0。这不是逐像素证实所有层所有部位都无重叠。

**排版：**上限308实际生效。四席双语的10个普通气泡共80组排版检查，全部正向、在界内；DIG 中/英宽291/275、COOK 中/英287/292，各席实际1行；其余有意换两行的不假报成“全一行”。KINDLE 单独双语约定 BONFIRE LIT，无框无尾。

**COOK：**相对R7同帧，3个蒸汽和2个星闪局部y全部−16；锅在膝前。在.88/.96/1.01/1.10s两语共29,528个不透明锅沿/汤面采样，完整状态对隐藏光效 RGB差峰0；.883s出锅星闪，四拍压锅仍在。**CLONE：**.70s四团烟相对 R7 局部y为+64/0/+64/0，残影仍在烟后、主脸在烟前。**LIFT：**双带实际同态X尺为R7的1.08倍，两姿/四席/两语合计2272状态、整装饰矩形到框尾最少14.20px>10，球至框/尾至少30.66/62.48；208对实拍，24,960个不透明指尖样本的带球/去球与特效 RGB差峰0。

**HATCH：**完整保留先裂光、飞盖分离、敞口杯与翼猫跃出。相同1.25s原锚点，飞盖相对 R7 源局部移(+47.74,−34.38)，标准镜头约(+22.71,−16.35)屏幕px：横向比“约16px”的参考多约7px，从而实拍三件不叠；不声称两轴正好16。1.23/1.25/1.27s两语、飞盖/杯/猫3件有向两两共36次投影，每组分别以实际alpha>.03/.35/.65计算，重合样本全0。杯/猫相对R7位移0；飞盖最终(+110,+46)、1.45rad不变。2,272含半帧状态各件实墨凸包净距如下。
|可见件|新脸耳/面板/尖尾 最小 px|
|---|---|
|Prop|3.53 / 142.47 / 150.15|
|EggCrack|4.88 / 149.89 / 156.41|
|ShellTop|6.51 / 122.02 / 150.44|
|Spirit|7.06 / 124.89 / 141.40|
|ShellBottom|4.88 / 167.20 / 169.91|

DIG箱三拍保留，标准席每步3.772px、镜席3.496；箱到新脸耳/框/尾至少7.47/33.93/25.01px；原 R7 两耳强alpha前景0，SMITH真脸、面板、尾 RGB污染0（858帧独立分层）。

## 4. 全场景、流畅度与镜头边界

全11项×4席×2语言×142帧=12,496状态，脚锁0.000px，两姿接触基准267/284，含角色/道具的 Sprite 峰≤16。标准单席 .82/y480，Seat02水平镜.76/y492，不改变相机倍率。下表左二列是4席全部真实人物非零alpha凸包的屏幕y极值（不把透明矩形当角色），后四列是中文正式 R7→R8 两部全分辨率文件每段解码161对相邻帧的0–255 RGB绝对差；P95与Max列只列R8，MidTail为1.50–2.00s。
|段|身体y范围/峰Sprite|Mean R7→R8|P95|Max@帧|MidTail R7→R8|
|---|---|---:|---:|---:|---:|
|KINDLE|256.69–712.93 / 14|0.5920→0.5909|1.8615|2.6840@12|0.4071→0.4071|
|LIFT|268.26–712.94 / 13|0.9301→0.9783|1.6989|2.2989@7|0.8150→0.8896|
|SMITH|296.25–713.26 / 15|1.0249→1.0241|3.3960|5.7017@20|0.6289→0.6293|
|MEND|301.50–720.14 / 16|0.8425→0.9452|2.4273|3.5631@14|0.5678→0.6202|
|DIG|272.00–712.95 / 16|0.5501→0.5471|1.7112|2.1554@8|0.2110→0.2110|
|HEAL|222.36–713.21 / 14|0.4784→0.4798|1.0071|1.3858@3|0.4471→0.4462|
|COOK|386.58–714.28 / 14|0.7218→0.7255|1.6919|2.0816@7|0.2874→0.2801|
|CLONE|310.47–713.29 / 13|0.6905→0.6803|2.0487|3.6648@10|0.4099→0.4069|
|RESTORE|263.31–696.40 / 11|0.7095→0.7072|1.6337|2.0538@7|0.4730→0.4725|
|HATCH|313.12–712.97 / 16|0.5067→0.5125|1.5642|1.9875@7|0.2518→0.2539|
|EVOLVE|258.08–713.49 / 16|0.9087→2.0230|3.9420|6.0242@75|0.8049→1.9437|
|KINDLE02|同KINDLE镜像|0.5146→0.5142|1.5870|2.3250@12|0.3505→0.3511|

人物与字幕未越1280×800视口。**额外探针边界**：第三席备用站姿MEND鞋边的非零alpha于帧7–10及17–21越过录制夹具的y719分隔线0.15–1.14px；最大y720.14，离底部79.86px、距y741页脚文字起点20.86px，无裁切压字。正式单席最远y706.20，未触线。不能宣称所有备用席在所有帧都不跨装饰线。

## 5. 双语真立体成片与时点

每语12×162=1944帧，双语拼板各直接取对应当次 GPU 录制（段内45/39/24/41/38/43/60/24/52/75/**75**/45；第二席并排83帧=1.3833s）。每部H.264 High 1280×800、60/1/60/1（标称和均值）、32.400秒；AAC-LC 48,000Hz双声道同长，明确关闭MS/IS/PNS联合编码。以 ffprobe + 全帧 framemd5 复读，每片1944不同整帧（含HUD）；角色区另比动作时点，不能只凭字幕计数器证明运动。两语成片、分层拼板、MEND预备、EVOLVE高光及Seat02实际图像均核查。

24段从正式AAC逐声道复原，不下混；取采样前/后完整有声段验证，无削波、无截断。L/R最小.996930、L−R最小.997266、最大绝对偏移10.7256ms，满足.985/15ms。四倍真峰最高−1.371dBTP。下表顺序为实际L、R及差分。
|语言 / 段|相关L/R/差|偏移ms L/R/差|首/末有声音节相关最小值|
|---|---|---|---|
|zh 01 KINDLE|0.999954/0.999967/0.999877|1.383/1.383/1.383|0.99980/0.99998|
|zh 02 LIFT|0.998754/0.998467/0.998561|10.726/10.726/10.726|0.99949/0.99872|
|zh 03 SMITH|0.999773/0.999724/0.999669|9.388/9.388/9.388|0.99923/0.99996|
|zh 04 MEND|0.999877/0.999841/0.999721|8.050/8.050/8.050|0.99991/0.99990|
|zh 05 DIG|0.999854/0.999833/0.999634|6.712/6.712/6.712|0.99999/0.99925|
|zh 06 HEAL|0.999811/0.999770/0.999708|5.374/5.374/5.374|0.99992/0.99974|
|zh 07 COOK|0.998530/0.998387/0.998908|4.059/4.059/4.059|0.99939/0.99922|
|zh 08 CLONE|0.999051/0.999037/0.998750|2.721/2.721/2.721|0.99892/0.99933|
|zh 09 RESTORE|0.999941/0.999951/0.999898|1.383/1.383/1.383|0.99865/0.99992|
|zh 10 HATCH|0.996962/0.996930/0.997266|10.726/10.726/10.726|0.99942/0.99889|
|zh 11 EVOLVE|0.999656/0.999603/0.999098|9.388/9.388/9.388|0.99980/0.99988|
|zh 12 KINDLE|0.999954/0.999967/0.999882|8.050/8.050/8.050|0.99980/0.99999|
|en 01 KINDLE|0.999954/0.999967/0.999877|1.383/1.383/1.383|0.99980/0.99998|
|en 02 LIFT|0.998754/0.998467/0.998561|10.726/10.726/10.726|0.99949/0.99872|
|en 03 SMITH|0.999773/0.999724/0.999669|9.388/9.388/9.388|0.99923/0.99996|
|en 04 MEND|0.999877/0.999841/0.999721|8.050/8.050/8.050|0.99991/0.99990|
|en 05 DIG|0.999854/0.999833/0.999634|6.712/6.712/6.712|0.99999/0.99925|
|en 06 HEAL|0.999811/0.999770/0.999708|5.374/5.374/5.374|0.99992/0.99974|
|en 07 COOK|0.998530/0.998387/0.998908|4.059/4.059/4.059|0.99939/0.99922|
|en 08 CLONE|0.999051/0.999037/0.998750|2.721/2.721/2.721|0.99892/0.99933|
|en 09 RESTORE|0.999941/0.999951/0.999898|1.383/1.383/1.383|0.99865/0.99992|
|en 10 HATCH|0.996962/0.996930/0.997266|10.726/10.726/10.726|0.99942/0.99889|
|en 11 EVOLVE|0.999656/0.999603/0.999098|9.388/9.388/9.388|0.99980/0.99988|
|en 12 KINDLE|0.999954/0.999967/0.999882|8.050/8.050/8.050|0.99980/0.99999|

**新版EVOLVE与爆点：**源2.22s/44.1k双声道，按段起点对齐后1.18–1.19s在25–160Hz的左右RMS：R7音源.00151/.00146，R8签收源.12048/.11681，中文及英文最终AAC直接解码均.12051/.11696。此处是特定时窗的次低频冲击指标，不表示整个片段只有该时点改变。两片EVOLVE整段 L/R/L−R=.999656/.999603/.999098，整段延迟+9.388ms；在不同频带的包络上升检测为1.1931s，与1.1833s首个星爆画面相邻。

源WAV在末20ms全为数字静音。EVOLVE整末100ms实测−75.677dBFS、末50ms−90.705dBFS；成片分别约−76.50/−89.82dBFS，末音节相关≥.99988且无剪切。工单中−79.8dB未定义窗口，不把不同窗口数假作同一测值。其他既有节拍仍可辨：COOK四拍.067/.267/.467/.667及.883s出锅，DIG .583s箱揭晓，KINDLE .150s可见火星（.14之前0，英/中横幅例外不变）。每项的实际视听高低及专业美术签收归总控。

## 6. 工作区交付与原始字节

work/dispatch/captures/ 下恰覆盖以下5件；运用临时同目录原子替换，交付处读取字节与分阶段暂存完全一致，哈希均与R7不同。
|文件|规格|字节|R8 SHA-256|R7旧 SHA-256|
|---|---|---:|---|---|
|final-seat2.png|1280×800|485,204|062A2D0D0B8DE7DF15A8FE88E3B94181B17D16AFD2195436C15FC4B305FEB9B1|C4E66CF9DBE21C79BCC7E4E65B57237AD47FED32A53392293A165C3326B59F6B|
|wo002_campfire_60fps_zh.mp4|1280×800，1944帧，32.4s，V/A bps 4554226/375374|20,017,016|1FC4918DF58B976F3F48DA72AB99D008FE08F5A48E26174170813C3A9159AB51|DAE669BD72D62863139EDF73E616E65C99BED8D5AA7264F9704A2E57200D0DDC|
|wo002_campfire_60fps_en.mp4|1280×800，1944帧，32.4s，V/A bps 4575536/375374|20,103,241|A7650ED0D17A74502E6D004F372606B60B22C87B38621C75D6A1B4AE8C618E90|F5BEF29C3712ECC3037F33E35C81108966C552DFAD5F2F4D8130B90805773D1A|
|wo002_campfire_proof_zh.png|5120×2400|4,463,871|5E06DA95C01E894DE9066071E75D9E5E7DAAAED8617974EE25454682EED6AFE7|5A6DCA69AFC52FE663D173360F8E3884443A86E158E520AED0E5AF7422F03576|
|wo002_campfire_proof_en.png|5120×2400|4,564,733|42220FC7E6CB68AF02D5345A56433B95DC0D19489761D9D1BB737E46A5DAB871|4B49CA5F6A6443EF2D5F36E7EF8DB248410AC2557A979A1A72DE0F0171DDD794|

28/28签收数据原文件 SHA-256（字符按原始字节）；PNG位于scenes/，新三张位于scenes/vfx/，音频位于sfx/：

- b06_camp_clone_body.png：A23886E628BD2A00EBEE2DD763BB3456E357BE71ED0FAEC53A88CB707447951D

- b06_camp_cook_body.png：633247C4912D5EE4CFAC10AA6F3F87615A0746CB905C0E7116171C7E494A47AE

- b06_camp_dig_body.png：9C43A82DE1187EBB5E18F1F5B2A55F2D902ADC9941FD895A816B1A47E91887DF

- b06_camp_evolve_body.png：0870F4280EFA4AF79EDBBE40DF385DF572C495C6BA94DD62C347999B997C1698

- b06_camp_hatch_body.png：EEF0D10287FD97EBE43E4D120D9CE54EC644BA3EEA7BB6170EEDAB03918B40BA

- b06_camp_kindle_body.png：463269B96BE9C7BEAD55D8CAD5C50AE00690ACE6253065B1268BBC652F6A1B99

- b06_camp_lift_body.png：316F2C4A6A2EF7F1FDFB58C3A310E86F205F56FC0C60E29699959CCA7242D5E8

- b06_camp_mend_body.png：314BB638EB93C391200E52FAD6DE6C969B2F522584C60AAA8A32469F9A583277

- b06_camp_restore_body.png：CB27D26477DA7D390FC5DCE81F98767E8580C1851519DBAD7F8352FD360BB09C

- b06_camp_smith_body.png：0C770478DD9AFC7846A9FE4FE9BE4765F0D7BAF4FFB27408F81D8B39FDBC663F

- b06_camp_hatch_egg_crack.png：4BC43851F2A81D08EB0CD72D78349223CF2C8B0177930907E2BE57DF6176CB6D

- b06_camp_hatch_shell_bottom.png：B25E78B4CB836777CD64683CBA62B823D7E4E73B59B230D721636419F03AC398

- b06_camp_hatch_shell_top.png：BAFE4CEA261B30449FB862659555D1B20C9921690833BC0CC437B46954B0AAF0

- b06_camp_hatch_spirit.png：A83ABA077874DDAFB59BCE3B4E62838BAB38610CB74ECF15DA0F85BFBAA10CB2

- b06_vfx_evolve_circle.png：B0F2A1C57F7862B2291023F1B5767D6C2DA02D11A0E7BF7725329104A67EAD99

- b06_vfx_evolve_nova.png：44172F5F4EDBE213A7128082B32A18EDD5C42B7ADC7BDE6253FA76A9A550A338

- b06_vfx_evolve_pillar.png：27F7DE2F02A338EB9602911EAA9D03602B538F028F27E1EC732D730FD5BDDE3F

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

61个原有C#、387个原有.import、375个PNG和14个WAV检查 Git 并防前后变更；PNG/WAV原字节等于 Git，文本允许工作树既有CRLF，未动。独立前/后指纹完全一致。实现侧自测与独立口径不同：制作报告4176项十轮断言、MEND/EVOLVE约619.7万个保护采样，全过；以上回执独立压测为640项，GPU保护采样另算。

## 7. 异常追踪与剩余风险

首次额外相位夹具把变换函数命名为引擎保留的 tr，Godot 解析退出/包装器 exit 3；仅改夹具名后实际执行66个精确时点，无生产更改。备用MEND轮廓的附加“必须小于719”诊断 exit 1；保留原诊断并按真实视口、文字区、源alpha四种阈值复核所有越线帧，见§4，非裁切或游戏业务缺陷。早期DIG诊断若用旧片源耳区是错误坐标，不作为R8证据。独立工程为原生GDScript，verbose中无宿主C#项目程序集的信息不等于游戏程序集加载验证；.NET Release另行独立重建。固定步长60fps是媒体时间基，不代表游戏整机持续性能、实装渲染/音频后端/真实联机已验。未代替总控签收或备份。
