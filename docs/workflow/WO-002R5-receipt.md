# WO-002R5｜营火手绘演出与新版音效：独立验收回执

**工程验收通过，交 Gemini 作美术和听感签收。** 两部片从修后冻结脚本和本轮新版素材重新录制；不是在 R4 视频上换音轨。独立初验发现 DIG 揭晓星闪挡住猫耳，已返修，以下终验数字取自再冻结后的独立工程。

## 1. 代理、基线与文件清单

- 工作树：C:/Users/13531/.codex/worktrees/gs-b06-next/GeminiSilent，wip/b06-next，HEAD 695736f109b78d240e00886028a0df84c0b5507b；R4 签收备份 b9f4d2b。基线已经包含总控签收的 1 张新绘爆裂 PNG 与 11 条新 WAV，均非本单改绘/重制。
- 制作：WO-002R5-Godot-Glamour（/root/wo001_b62），实际 gpt-6.2-astra / ultra。唯一两件生产差异：
  1. godot/GeminiSilentIcons/gemini_silent_icons/scripts/hakimi_rest_site_sprite.gd（相对 HEAD **+191/-62**；最终 SHA-256 EABFA4F9AECF2D593B2E213E9C050D66214851CF183B08704402A7E546A87A69）；
  2. godot/GeminiSilentIcons/gemini_silent_icons/scenes/vfx/b06_vfx_smith_burst.png.import（新增，无损、不生成 mipmap，SHA-256 E3BC2EB217582058A58A14AC70E3AD853641194321E8EA0304B716516A3EC8E4）。
- 验证：WO-002R5-Verify-Dual-ZH-EN（/root/wo002_verify），实际 gpt-6.2-astra / ultra。写入的交付为第 6 节列出的 5 个捕获及 work/dispatch/receipts/WO-002R5-receipt.md，夹具和日志在忽略的验证目录。未更改任何生产 C#、脚本、图像或声音。
- 两份清单仍 version 1.0.9 / dependencies [] / affects_gameplay false。git status / diff --check / diff --cached：仅上述两项，0 staged。无版本硬锁和玩法/隐藏斩杀提示改动。没有切 main、pull/push、发布、Workshop、重打 PCK、写 Steam mods、启动已安装游戏或访问玩家存档。
- 前后所有已跟踪 .cs/.import/PNG/WAV 工作树原始字节集合指纹一致。PNG/WAV 逐字节与 HEAD Git blob 相同。文本区分 Windows 默认 CRLF 和仓库 LF，以免把 Git checkout 换行误报成代码变动。

|文件类型|数量|裸字节同 HEAD|仅换行转换后同 HEAD|路径+原始文件 SHA-256 的聚合指纹（返修前=终验）|
|---|---:|---:|---:|---|
|cs|60|3|57|1D28AB8763509500BA5A61F40496259B9F0B54B1971DEFC7B6ABB9D3E9E2B635|
|import|377|39|338|F08F141785DA6800C830281AAC3C19F2F5A541F6AFE9B0BDBF97971F9013789A|
|png|363|363|0|B478226AE215116FDF55634AB6F018B96395BE62F0E8B703DA9A41545377AAFF|
|wav|14|14|0|184853E4178D24BA621001A52E8C0109B21DD7C8F668135C1E18D2FB01F965C7|

本轮签收素材的独立源 SHA-256（每条新 WAV 均不同于 b9f4d2b 对应旧文件）：
- b06_vfx_smith_burst.png · DE03AD20D8003FCE890B7B5DB4A11C94C5747588E80B1930AF0633683B98FA25
- b06_sfx_camp_clone.wav · 4BF625A4FDE6DFF64EADA823098587F01128192C3EA3FB0FDA7FD7C6F3967B99
- b06_sfx_camp_cook.wav · EB70503D7385B8053EAAA786986DC82B9EEE11065278B871356193BBE58CA03D
- b06_sfx_camp_dig.wav · 38A836042C2858EEBD9396B22270530F5608061908847543855273FADA41323C
- b06_sfx_camp_evolve.wav · E191B9E6B91E01526875E8858DF2C86319DE201A5A3DA9534C8C47140A894E94
- b06_sfx_camp_hatch.wav · B94C15E7CA88E712C89B27DEF2543E5477F1F3F76AE95F6C8BA5FC048DAA9A43
- b06_sfx_camp_heal.wav · 06EF802F634A29B5B410435166B67BD87772344EABDED2A1946A43FB0F43B645
- b06_sfx_camp_kindle.wav · 1E088B01FF58CD0DB08DEFCDA37E8B79261E900EA7D1D87CD9409E9700CB61BE
- b06_sfx_camp_lift.wav · E7987B83B3991871C8116F4369B9182D7FE5101294F1AB89AE6A09D71203B022
- b06_sfx_camp_mend.wav · 85B04151F7E7A66808CD4EFA9692236ED98AD4B71BBC774C943576FC019842A2
- b06_sfx_camp_restore.wav · B41678A361095EB9F986328E3E30BB49DA1AA92C901BFDB19543B4167473DC88
- b06_sfx_camp_smith.wav · 09976B470B3AA63765C3621C7C64DA7D1946F994FA40DF39A42D4F8690DBEB39

## 2. 首轮实质缺陷、定向修复与修后证据

- 首版 D4E512AC0AB07236E40D1EEBC6D9FF0315215E6EA9AB242179C9C1033755BB88 在 t=0.583s 出现白金星闪遮右耳。真 GPU 拆出前层，两耳多边形内仅取原图 alpha>0.65 的 1821/1843 个源像素；首验耳内前景最高 RGB 左/右为 0.765/0.788，右耳 Flare 单独最多有 642/1843 个点亮度≥0.10。后段晶屑和光斑也擦耳。原始同镜实拍：work/dispatch/logs/wo002r5_verify/final/godot/dig-face-35.png。这不是把透明纹理边框当作遮挡。
- 已交原制作代理返修，仅保护 DIG 三种前层（Flare/Shard/Mote）的头耳、主星移到箱侧；背光、箱轨迹、相机、原图与声音不动。修后耳内 142 帧实测：前层峰值左/右 0.0000/0.0000，亮度≥10%采样点峰值 0/0；四席×两语复查 DIG 关键时刻，前景脸部探针峰 0.0000。仅对指定范围/阈值作结论，不宣称所有原版布景或每根边缘发丝都不受背光照射。
- 制作侧另报：首稿顶部横切/花瓣扎堆在制作过程中被淘汰；修后约916万强 alpha 头耳/面部采样零前景。这是制作记录，不与本回执的独立抽样混用。
- 验证夹具首次读未显式覆盖的 shader uniform 得到空值，改核对默认值并直接做真实 GPU 增益 A/B。横幅快速退出夹具增加 400ms 混音线程排空；Control 变换改用 get_global_transform()。均仅修改夹具。首轮异常与返修后通过分开记录。

## 3. 最终验证命令、退出码与计数

|项目|执行入口|独立结果|
|---|---|---|
|冷导入|Godot 4.5.1.stable.mono f62fdbde1 --headless --path <新隔离项目> --editor --import|从完整 GeminiSilentIcons 复制、不带 .godot；重新导入 512×512 RGBA 新爆裂图及 11 新 WAV，逐个读回 source_md5 / 纹理与音频资源；exit 0|
|.NET 9 Release|dotnet clean、build、build -t:Rebuild；src/GeminiSilent.Mod/GeminiSilent.Mod.csproj -c Release，Sts2ManagedDir、BaseLibDir 仅作编译引用|SDK 9.0.321，三次 exit 0，0 warnings / 0 errors|
|C# 四套|dotnet run --project 相应.csproj -c Release，加同一组引用，不用 dotnet test 代替|SettingsUi/SettingsUi.csproj 140/140（12+8+10+110）；DamageImpact/Impact.csproj 53/53；IntentNumbers/IntentNumbers.csproj 418/418；CampfireMapRoutes/CampfireMapRoutes.csproj 1659/1659，各 exit 0|
|Python|python -B -m unittest discover -s tests/StatusEffects -v|35/35，exit 0。五套总计 **2305/2305**|
|十轮进出|Godot --headless --fixed-fps 60 --audio-driver Dummy --script res://stress.gd|10轮×11项、中英交替、自然到时/中断替换/退房；640/640，orphan/节点/Tween/音频节点增量和混音线程排空后的 WAV 引用每轮均 0，exit 0|
|几何、语言、关闭|同上运行 geom.gd、contract.gd、bannercheck.gd|514/514、11125/11125、64/64；脚锁267/284最大误差0、2.32s 收身；18种 locale 输入×11项，镜向和热关文字/静音独立，14类贴图实际挂载；全部 exit 0|
|GPU 净空|--rendering-method gl_compatibility --resolution 1280x800 --fixed-fps 60；lift[_alt].gd、band[_alt].gd、digstate[_alt].gd|6 次各1136状态/1159检查；配合 clearance*.py、clearband*.py、digquad.py 检测整纹理及非零alpha凸包，各 exit 0|
|像素与数值|screen-audit.gd、dig-ears.gd、metrics.gd|480动作样本、858次 framebuffer 读回；耳区另按142时刻拆开 Flare/Shard/Mote；相同相位读取 R4 与 R5 共770条状态；R4只对照、绝未用于终片，各 exit 0|
|实录与编码|--write-movie <独立 AVI> --fixed-fps 60 --resolution 1280x800 --script res://record.gd；三次 zh/en/dual；FFmpeg libx264 CRF17 + AAC192k|NVIDIA RTX 4070 Ti/OpenGL 3.3；各单语1704个字幕/边界运行时样本、0错误。两部实际解码，各1944个不同帧（含动态说明，另按12段检测人物道具区变化和非静音）；三次渲染与编码/探测均 exit 0|

交互代码区的禁止画线、圆、程序多边形、ReactionInk、视频插播计数为 0；睡姿既有待机背景不计作交互绘线。角色、道具均计入 Sprite 预算：KINDLE 14, LIFT 13, SMITH 15, MEND 16, DIG 16, HEAL 14, COOK 14, CLONE 13, RESTORE 11, HATCH 12, EVOLVE 14。11单人段统一 (.82,.82) y=480；2号镜位 (-.76,.76) y=492，2/4号镜位文字基向为正，字幕可见画面0裁切。两片从同一冻结源各录一遍，另以双席单独实录取第42帧作为镜像大图。

## 4. 全11项视觉与净空

- **KINDLE**：横带宽度实测 R4 的 1.180×，增强金色光柱/日轮；Band/Glow/Caption，无气泡板或尾。两语均 BONFIRE LIT，两层古典衬线，实际 Palatino Linotype、字距+3。2272状态（4席×2语×2姿×142帧）：横带至火团最小8.785px、至其他可见贴图矩形3.630px，顶边≥117.376px（标题边界111）。
- **LIFT**：从脚下到肩部的金/青双流带（1.15×基准，实测峰 alpha 0.850），指尖星球独立。2272状态保守最小：球至面板 17.924px、球至尾 74.196px、可见装饰的完整纹理矩形至泡/尾 24.320px，均>10。
- **SMITH**：背层双晕、1.35倍背斩、新手绘绯红鎏金爆裂；中层角色/卡面；前层交叉笔刷、星闪与7片玫瑰。精确 t=.34s（另对照两部片离散帧）：爆裂尺度 1.150，卡尺度 0.660，镀金白闪 0.880。可见玫瑰 X 尺度0.340–0.520。四席/两语，真实 GPU 拆层对面板/尾检查全部特效，对脸检查前层；三区最高 RGB（0–1）为 0.000/0.000/0.000。
- **MEND**：6片薄荷瓣+6颗光斑，初闪复用；同相位花瓣 Y 尺度 1.450×、采样峰 alpha 0.950。
- **DIG**：0/.167/.333/.500/.583s 各时刻宝箱中心屏幕 y 为 234.131/230.359/226.587/222.815/222.078，三拍每次上移正常席3.772px、镜席3.496px。2272状态按宝箱与人物所有非零alpha的凸包，最小净距（角色/面板/尖尾）1.207/11.006/1.666px。前景耳内已复验；.58s同相机、面积和包络仅开金柱，对预设gain=1.45 与试验覆写1.0 的像素通道和 7812.11/5491.91，实际1.4225×（LDR峰值饱和，非宣称逐像素1.45倍）。
- **HEAL**：睡姿不换站姿，3只梦蝶同相位 1.220×，采样峰alpha 1.000；**COOK**：.94圆锅基准，四拍仍有挤压，锅底另有橙红炉火（采样峰alpha 0.900），.88出锅伴金色星闪和蒸汽。
- **CLONE**：4团烟相同相位 Y 尺度 1.300×，附加星青紫冷晕峰alpha 0.650；**RESTORE**：同相位表盘 1.200×，掌后金带峰alpha 0.870 与6逆流光斑。
- **HATCH**：月柱、双层破壳光与6颗三色晶，运行时RGB 65fff3, ff86e4, ffda79；**EVOLVE**：4次白剪影、青金柱峰alpha 0.880，2条上升丝带采样峰 0.850（设计峰.85），1.18s终闪。

## 5. 双片实录的音画测量

各自解码 AAC 至 PCM，与本轮对应新 WAV 及 b9f4d2b 旧 WAV 分段归一化互相关。24段新相关 0.99076–0.99928，旧最高 0.51912；整段波形相对画段起点 +1.375 至 +10.708ms，均小于一个视频帧。相关性不是每个音符的主观听感认证。

|段|新WAV秒|新相关 中/英|旧相关 中/英|整段偏移毫秒 中/英|
|---|---:|---|---|---|
|01 KINDLE|2.05|0.99911 / 0.99911|0.25748 / 0.25748|+1.375 / +1.375|
|02 LIFT|1.45|0.99898 / 0.99898|0.47888 / 0.47888|+10.708 / +10.708|
|03 SMITH|1.55|0.99683 / 0.99683|0.40896 / 0.40896|+9.375 / +9.375|
|04 MEND|1.55|0.99884 / 0.99884|0.32513 / 0.32513|+8.042 / +8.042|
|05 DIG|1.75|0.99753 / 0.99753|0.47206 / 0.47206|+6.708 / +6.708|
|06 HEAL|1.90|0.99852 / 0.99852|0.50054 / 0.50054|+5.375 / +5.375|
|07 COOK|1.80|0.99076 / 0.99076|0.43599 / 0.43599|+4.042 / +4.042|
|08 CLONE|1.25|0.99928 / 0.99928|0.32176 / 0.32176|+2.708 / +2.708|
|09 RESTORE|1.70|0.99729 / 0.99729|0.20991 / 0.20991|+1.375 / +1.375|
|10 HATCH|1.60|0.99269 / 0.99269|0.51912 / 0.51912|+10.708 / +10.708|
|11 EVOLVE|1.75|0.99645 / 0.99645|0.49443 / 0.49443|+9.375 / +9.375|
|12 KINDLE|2.05|0.99910 / 0.99910|0.25732 / 0.25732|+8.042 / +8.042|

相对于各段触发，以下为最终 AAC 的频带/宽带变化与同次实录的逐帧节点；秒数不混同引擎请求时刻、离散视觉帧和起音。中英文分别检测，完整逐段数据保留在 av-summary.json / beatdetail.json。
- KINDLE 首个火团 0.150s，中频上升 0.1525s。SMITH 响指/铜管局部能量上升 0.0527/0.3510s，镀金峰所在视频帧 0.350s。CLONE 首团烟 0.133s，低频嘭声 0.1285s。
- DIG 四个指定位窗内声学能量上升 0.072/0.246/0.420/0.591s，第四音与终片揭晓闪 0.583s 对应；前奏另有更早宽带变化，不将它当第一拍失步。COOK 挤压 0.067/0.267/0.467/0.667s、出锅峰 0.883s，AAC变化 0.060/0.262/0.460/0.662/0.888s。
- RESTORE 表盘逆向速度峰 0.167/0.350/0.550/0.733/0.917/1.117/1.300/1.500s，约0.19s间隔，总转动 -6.283弧度；HATCH 蛋倾到位 0.133/0.500s，破壳亮峰 0.933s，AAC 0.128/0.508/0.928s；EVOLVE 四次白影 0.283/0.650/0.900/1.183s，AAC 0.288/0.648/0.910/1.188s。LIFT 铃/蓄力、MEND 上行和弦、HEAL 梦境属持续型声音，不指定不存在的硬拍。

## 6. 已覆盖并逐字节读回的五件成品

目录 work/dispatch/captures/。中、英文各一部完整11项+本语座2的有声实录，以及分别按本语标注背景/主体/前景的4×3帧拼板。座2高清对照图左中文、右英文；KINDLE 特例均展示 BONFIRE LIT，其余10项按 catalog 的相应语言逐字验证。
|文件|格式|字节|SHA-256|
|---|---|---:|---|
|final-seat2.png|1280×800 PNG|489,912|CF9CABEB1F953FE30174DAF4ADD7DCFE53C85871074667031DB6A7D58DE071BF|
|wo002_campfire_60fps_en.mp4|1280×800，H.264/yuv420p，60 fps，1944帧，32.400秒；AAC 48 kHz 立体声|14,671,544|D18EF7E1D8E74AC71E6B752B63FA80D4765FD73AD18025C687088ADF5230732E|
|wo002_campfire_60fps_zh.mp4|1280×800，H.264/yuv420p，60 fps，1944帧，32.400秒；AAC 48 kHz 立体声|14,623,945|058CAD58DE5C378242C553DDFDC2C0A5D83AAAD2A68696E7160444C2C2A0AE3E|
|wo002_campfire_proof_en.png|5120×2400 PNG|4,425,512|0B97FD8A62C72230ACB0A166974FCB5E3BA3E27F15FFB33EDFCC2913609C584F|
|wo002_campfire_proof_zh.png|5120×2400 PNG|4,336,346|C2BEA20D75D23FFF86DFCFEA951B585F5B1EFE3548B65A310EB17F34069D9620|

覆盖前实际读取五件原文件，哈希与 b9f4d2b:docs/workflow/WO-002R4-receipt.md 相符；上述五件均与 R4 旧文件不同：
- final-seat2.png EC6D4063D542F3492350AC018D999BDEE3C2C81646F8F1DB1A9862850EA39671
- wo002_campfire_proof_zh.png 9B5F24CAB0B4C25D0B6DC483A98835CB954F7EF5C1A2034E767007FD3D7685CD
- wo002_campfire_proof_en.png 3BAC4449B46B52FB03DE72231A2CE030F75B5BAFF404C96253D9A1FFED7A3FBC
- wo002_campfire_60fps_zh.mp4 3CA79F4D78653D0282F937854C6DF5332AA6239C7A3496B0F72434287FB31C4F
- wo002_campfire_60fps_en.mp4 DDBC3939105000A4C624B688F3EE451390785EA80C9D7A964FF6DCACF58DA982

证据：work/dispatch/logs/wo002r5_verify/frozen/，初验遮耳证据在同级 final/。固定60fps是文件帧率；本单未实装游戏、联机或测试 Steam Deck 持续性能。视觉丰富度、致敬程度、音色和主观响度仍交总控目视/听审。
