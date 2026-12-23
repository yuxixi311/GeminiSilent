# WO-002R10｜Phase 0 / Phase 1 / Phase 2 独立真实数值场景验收回执

**结论：以下全部硬门槛、附加标题/聚焦说明模型、两分辨率、多席同屏与音画实录均通过，待总控主观美术、实际装机联机验证和备份。** 此次场景为100%原创程序化暗洞穴和火堆与只读实测数值重建的GPU mock，绝不是启动原游戏录屏。

工作树 C:\Users\13531\.codex\worktrees\gs-b06-next\GeminiSilent / wip/b06-next / HEAD 79aae50d4846816c02bb3cc05b35d851d2f4d327。读取完整 WO-002R10.md、适用AGENTS、catalog及技术规范。禁止 main/pull/push、提交、发行、PCK、Workshop、Steam mods、启动游戏及访问玩家存档。全部遵守，未导出或保存任何原版场景、贴图、代码或声音。

## 一、人员、实际模型与工作范围

- /root/wo002r10_phase0：gpt-6.2-astra / ultra，只读元数据/精确坐标及UI生命周期复核；0业务写入。
- /root/wo001_b62：gpt-6.2-astra / ultra，制作GDScript、灯光Shader与官方导入；第一冻结后由独立QC证实Header估计擦字，总控只授权GDScript局部防撞修正，再正式停写。
- /root/wo002_verify：gpt-6.2-astra / ultra，独立从空缓存两次验证、录制/逐帧/声道及文件验收，只写8件指定捕获、本回执和隔离日志。

实际业务工作树变更文件及 SHA-256：

- godot/GeminiSilentIcons/gemini_silent_icons/scenes/vfx/b06_vfx_ground_shadow.png：0D84DE36998023BE55901223FFE8BAECE543B5D8490E6AA60838136F89293BAD（总控此前新签收未跟踪PNG，不是本单生产修改）

- godot/GeminiSilentIcons/gemini_silent_icons/scenes/vfx/b06_vfx_ground_shadow.png.import：69FECDDB14667214DD0DDC3C749578AD07145D55A5D9B805AABA1B417DD9E7E8

- godot/GeminiSilentIcons/gemini_silent_icons/scripts/hakimi_rest_site_sprite.gd：4ED525D99CA29351F06F6A5EB44BEBF339B69BDF225D26A8915FFF818FD262CC

- godot/GeminiSilentIcons/gemini_silent_icons/shaders/hakimi_campfire_reaction.gdshader：5FF9CC268591014C2D185F6093A2B711FA796FB2FD2D7B883E6E92D20DDF2DFD

- godot/GeminiSilentIcons/gemini_silent_icons/shaders/hakimi_campfire_reaction.gdshader.uid：12798334979C3815C712EED507A7D67B880E1FE5C4BCA60266C4C32039359CEE

C#未改，两个manifest仍version1.0.9、dependencies=[]、affects_gameplay=false，不加任何游戏版本硬锁；无剧透隐藏斩杀、无玩法/联机状态/随机或结算变更。原R9所有签收PNG/WAV字节保持。旧版原有391份sidecar、61个C#、376个PNG、14个WAV Git索引/前后指纹一致（文本原CRLF单独识别）。

## 二、Phase 0 只读坐标测量（生产侧只使用数值）

STS2.dll SHA256 395DC11003EA6ABED934D9CE13CEC62C151715B30399A0D7805978A4E3BDBBF0。SlayTheSpire2.pck v3，2,163,073,192字节，SHA256 ECE1C4FC499C23D9CEC69DAA54D91BE70392BDB3508AAEBDB4585E1A8B2D6B8C；PEReader 指定方法元数据和PCK目录定点seek，仅数值属性/纹理头≤16字节入内存，不导出原版资产。

Run/RoomContainer/RestSiteRoom满视口，BgContainer定位(26,74)，本身scale1；Character_1..4均(0.5,0.5)，树序3、4、1、2。_Ready IL0205挂接，020B..0210角色Position归零，0217..021C奇数index FlipX（第二、四席镜向）；SilentRestSite原缩放 .760006保留。工单瞄准的真实1080p总倍率.380003。NRestSiteCharacter.GetRestSiteOptionAnchor 的左右分组并非镜像分组。Silent Hitbox [-234.2085,-419.73345,170.7915,275.26655]高695u，1080p 264.102px、Deck176.068px。
|参数|1920×1080物理px|1280×800原生16:10物理px|
|---|---|---|
|BgContainer原点|(26,74)|(17.333,89.333)|
|座1|(651,716)|(434,517.333)|
|座2|(1265.005,723)|(843.337,522)|
|座3|(776,659)|(517.333,479.333)|
|座4|(1118.005,657)|(745.337,478)|
|房间内容倍率|1.0|2/3 (y+40)|
|角色倍率|.380003|.253335|

四幕1080p AABB（仅数值，非原画实墨轮廓）：Overgrowth左右原木[545,624,855.5,825.15]、[1071,628,1373.85,820.6]，火堆[870,744,1058.55,868.65]、flame中心(965,780)、可见quad联合[866,644,1044.105,822.211]；Hive左右[534.68,620.6,853.021,825.344]、[1006.68,614.6,1371.72,806.772]，火堆[828.68,720.6,1048.24,889.873]、flame(941,755)、quad[856,637,1051.687,810.054]；Glory左右[544,621,854.5,822.15]、[1002,619,1389,842]、火堆[890,741,1041,865]；Underdocks左右[470,619,874.01,851.76]、[1004,632,1364.4,837.32]、火堆[834,745,1070,901]；后二幕火焰同Overgrowth。FireLight为Sprite2D.self_modulate。

ChoicesScreen/ChoicesContainer [561,255,1360,417.879]（Deck[374,210,906.667,318.586]）；Header同屏36u Label双向居中/outline15/框[460,154,1460,234]，英16/简7/繁6字；Description28u RichTextLabel、[549,513,1371,906]，默认透明，焦点赋文，失焦1s减淡，y513↔885另0.8s Tween；三者共随ChoicesScreen父0.5s fade。AfterSelectingOptionAsync IL0027hide/003E VFX/006E WhenAll，不等UI先完全收完；剩余选项才再次0.5s show，远端不关本机UI。

原生16:10 逻辑1920×1200，TopBar满锚点顶端，装饰底≈66.59px、交互底53.33px；房间居中+40不影响顶锚UI。锁16:9 letterbox上下40px，全内容随黑边+40，装饰底106.67px、交互底93.33px；默认1920×1080顶栏装饰底100、交互底80。独立同时检验直接物理布局和真实Window content_scale 逻辑→物理两种Deck档。

## 三、独立环境、回归与命令

Windows .NET9 SDK9.0.321；Godot4.5.1.stable.mono.official.f62fdbde1，RTX4070Ti/OpenGL3.3 NVIDIA610.88，ffmpeg/ffprobe9.1。D=work/dispatch/logs/wo002r10_verify；F=D/frozen；G=F/godot；PY=既有含scipy/Pillow的ComfyUI venv；ENGINE=Godot4.5.1 console；S/B=装机只读托管DLL路径。冷复制不带任何.godot，先实际editor import；所有以下最终命令exit0，异常详见§八。

```text
PY -B D/guard10.py pre.json; PY -B D/setup10final.py
ENGINE --headless --path G --editor --import
dotnet clean src/GeminiSilent.Mod/GeminiSilent.Mod.csproj -c Release -p:Sts2ManagedDir=S -p:BaseLibDir=B
dotnet build src/GeminiSilent.Mod/GeminiSilent.Mod.csproj -c Release [同上]
dotnet build src/GeminiSilent.Mod/GeminiSilent.Mod.csproj -t:Rebuild -c Release [同上]
dotnet run --project tests/SettingsUi/SettingsUi.csproj -c Release [同上]
dotnet run --project tests/DamageImpact/Impact.csproj -c Release [同上]
dotnet run --project tests/IntentNumbers/IntentNumbers.csproj -c Release [同上]
dotnet run --project tests/CampfireMapRoutes/CampfireMapRoutes.csproj -c Release [同上]
PY -B -m unittest discover -s tests/StatusEffects -v
ENGINE --headless --resolution 1920x1080 --path G --fixed-fps 60 --audio-driver Dummy --script res://<stress|geom|contract|bannercheck>.gd
ENGINE --path G --rendering-method gl_compatibility --resolution <1920x1080|1280x800> --fixed-fps 60 --disable-vsync --script res://<coop10|cross10|protect10|native10|focus10|detail10|texture7>.gd
  R10_DECK=0|1 ; native10 also tests R10_LETTERBOX=0|1
ENGINE --path <R9 or R10 isolated project> --rendering-method gl_compatibility --resolution 1920x1080 --fixed-fps 60 --script <timing10.gd> (actual deltas)
R10_LANG=zh|en ENGINE --path G --rendering-method gl_compatibility --resolution 1920x1080 --fixed-fps 60 --write-movie F/<lang>.avi --script res://record10.gd
PY -B D/media10.py zh ; PY -B D/media10.py en ; PY -B D/media10.py stills
ffmpeg -i <real Godot AVI> -map 0:v:0 -map 0:a:0 -frames:v 1944 -t 32.4 -c:v libx264 -crf 17 -preset veryfast -pix_fmt yuv420p -c:a aac -b:a 512k -aac_ms 0 -aac_pns 0 -aac_is 0 -cutoff 22000 -movflags +faststart <MP4>
ffprobe -show_streams -show_format -of json <MP4>; ffmpeg -i <MP4> -map 0:v:0 -f framemd5 -
PY -B D/{coldmeta10,summarize10,header10,stereo,tone,fluid10}.py [分别]
PY -B D/guard10.py post.json; PY -B D/finalmeta10.py; PY -B D/receipt10.py
```

五套自动化实际执行，Release clean/build/Rebuild 0W/0E；SettingsUi140/140（12+8+10+110）、DamageImpact53/53、IntentNumbers418/418、CampfireMapRoutes1701/1701、Python StatusEffects35/35，合计2347/2347。没有用静默的dotnet test冒充实际Exe：四Exe实际运行。独立10轮110动作640/640；每轮排空音频线程后节点/孤儿/Tween/音轨/WAV引用均0残留。geom517/517；18 locale与19绘画资源综合12061/12061；BONFIRE LIT 64/64，2/4正字，文本热关不干预动作/声音。

Shader 静态卫生：不含内置TIME、fragment()*COLOR、交互几何draw_rect/line/_draw_reaction/VideoStream，顶点varying传递调制。HDR材质只读环境色；单纯dt驱动u_time；光色混合75%默认琥珀+25%场景FireLight。GroundShadow原图/官方 mode0、无mipmap；Sprite峰17。54个签收相关源在隔离工程重新导入且缓存source_md5全对。19张重点纹理11,829,248个alpha、2,328,241个完全不透明RGB和全部alpha≥20 RGB差0；官方fix_alpha_border仅低alpha边RGB处理，地影源无差。11 WAV延续已签收mode2(QOA)、不强制单声道、无trim/normalize；不能称音频无压缩。

## 四、真实比例、四席、防撞、光影与原有时序

基准实拍身体 AABB，单席真实.380003、全画面1920×1080；睡姿221.23px，与Phase0 264.102px 原版命中框标尺并列；下列为独立实拍，不将略不同的艺术墨边和原版Hitbox物理高强行等同。

- SOLO SLEEP body px=[P: (520.8489, 596.603), S: (223.8218, 221.2302)] y=817.833190917969 t=0.0

- SOLO KINDLE body px=[P: (544.8842, 545.3286), S: (177.2713, 272.1322)] y=817.460815429688 t=0.75

- SOLO MEND body px=[P: (543.0003, 557.316), S: (173.4146, 260.1448)] y=817.460815429688 t=0.516666667

- SOLO COOK body px=[P: (535.9144, 614.936), S: (160.308, 202.5576)] y=817.493591308594 t=0.9

- SOLO EVOLVE body px=[P: (537.9769, 543.0658), S: (189.5344, 274.9275)] y=817.993286132813 t=1.25

- SOLO SMITH body px=[P: (514.666, 564.4487), S: (233.3456, 255.4037)] y=819.852355957031 t=0.4

ReactionStage统一平移=ground×(1−scale)，脚锁 ground 变换前后恒定；9项1.345（两后席乘.93即1.25085）/COOK1.40/HEAL1.00；后排HEAL仅缩小不放大。MEND手与法阵等原局部锚点不动；气泡与声音独立挂载。实际普通Label原生44、两尺寸与四席稳态物理18.48px（入场低alpha最小14.414，脉冲极端18.64），KINDLE原生72、稳态30.30–31.75px，窄内轨只重排字行/缩横带图，不降低字号。

- COOP (1920.0, 1080.0) frame-states=8520 pair_checks=51120 ui=34080 top=34080 foot=34080 size=34080 min_gap=13.9999389648438 max_overlap=0.0 max_ui=0.0 max_top=0.0 header=0.0 n_header=34080 focus_desc=0.0 n_desc=11360 min_top=172.864364624023 min_x=112.0 min_bottom=449.406311035156 sprites=17 checks=335928 fails=0

  - 席1: 实际净倍率=0.380003; stage=1.34500；最小ground=( 633.520, 817.461 )；新MEND高度250.37–265.86px；COOK高度194.24–202.91px（本范围含入场微动）。

  - 席2: 实际净倍率=0.380003; stage=1.34500；最小ground=( 1282.485, 824.461 )；新MEND高度250.37–265.86px；COOK高度194.24–202.91px（本范围含入场微动）。

  - 席3: 实际净倍率=0.380003; stage=1.25085；最小ground=( 758.520, 760.461 )；新MEND高度232.84–247.25px；COOK高度180.64–188.71px（本范围含入场微动）。

  - 席4: 实际净倍率=0.380003; stage=1.25085；最小ground=( 1135.485, 758.461 )；新MEND高度232.84–247.25px；COOK高度180.64–188.71px（本范围含入场微动）。

- CROSS {"deck":false,"frames":286,"peak":[0.0,0.0,0.0,0.0],"samples":[4311866,926494,146172,2345200]}

- PROTECTION {"bad":0,"deck":false,"peaks":{"COOK":[0.0,0.0,0.0],"DIG":[0.0,0.0,0.0],"EVOLVE":[0.0,0.0,0.0],"HATCH":[0.0,0.0,0.0],"LIFT":[0.0,0.0,0.0],"MEND":[0.0,0.0,0.0],"SMITH":[0.0,0.0,0.0]},"points":{"COOK":[4657600,1362736,168220],"DIG":[5163120,1335544,167720],"EVOLVE":[2357200,1682520,164917],"HATCH":[4114592,1043864,169272],"LIFT":[3574992,1530971,167720],"MEND":[4440624,2110776,160990],"SMITH":[3777200,1055276,164914]},"states":7952}

- FOCUS {"checks":14624,"deck":false,"desc":0.0,"failed":0,"head":0.0,"max_panel_move_px_between_frames":267.516265869141,"pair":0.0}

- COOP (1280.0, 800.0) frame-states=8520 pair_checks=51120 ui=34080 top=34080 foot=34080 size=34080 min_gap=14.0 max_overlap=0.0 max_ui=0.0 max_top=0.0 header=0.0 n_header=34080 focus_desc=0.0 n_desc=11360 min_top=127.864372253418 min_x=22.3203125 min_bottom=340.259399414063 sprites=17 checks=335928 fails=0

  - 席1: 实际净倍率=0.253335; stage=1.34500；最小ground=( 422.347, 584.974 )；新MEND高度166.91–177.24px；COOK高度129.49–135.28px（本范围含入场微动）。

  - 席2: 实际净倍率=0.253335; stage=1.34500；最小ground=( 854.990, 589.641 )；新MEND高度166.91–177.24px；COOK高度129.49–135.28px（本范围含入场微动）。

  - 席3: 实际净倍率=0.253335; stage=1.25085；最小ground=( 505.680, 546.974 )；新MEND高度155.23–164.83px；COOK高度120.43–125.81px（本范围含入场微动）。

  - 席4: 实际净倍率=0.253335; stage=1.25085；最小ground=( 756.990, 545.641 )；新MEND高度155.23–164.83px；COOK高度120.43–125.81px（本范围含入场微动）。

- CROSS {"deck":true,"frames":286,"peak":[0.0,0.0,0.0,0.0],"samples":[4311866,917258,147890,1027026]}

- PROTECTION {"bad":0,"deck":true,"peaks":{"COOK":[0.0,0.0,0.0],"DIG":[0.0,0.0,0.0],"EVOLVE":[0.0,0.0,0.0],"HATCH":[0.0,0.0,0.0],"LIFT":[0.0,0.0,0.0],"MEND":[0.0,0.0,0.0],"SMITH":[0.0,0.0,0.0]},"points":{"COOK":[4657600,1363098,165098],"DIG":[5163120,1335710,166796],"EVOLVE":[2357200,1703714,167093],"HATCH":[4114592,1043976,165934],"LIFT":[3574992,1533430,165678],"MEND":[4440624,2127044,161046],"SMITH":[3777200,1098626,167092]},"states":7952}

- FOCUS {"checks":14624,"deck":true,"desc":0.0,"failed":0,"head":0.0,"max_panel_move_px_between_frames":331.653564453125,"pair":0.0}

- 原生Deck逻辑1920×1200→1280×800：NATIVE {"bad":0,"basis":[0.666666686534882,0.666666686534882],"checks":43736,"content_top":127.864379882813,"font":[14.414400100708,18.6398038864136],"letter":false,"logical":[1920.0,1200.0],"max_ui":0.0,"minx":22.3203125}

- 固定16:9 letterbox逻辑1920×1080→1280×720+40：NATIVE {"bad":0,"basis":[0.666666686534882,0.666666686534882],"checks":43736,"content_top":87.864372253418,"font":[14.414400100708,18.6398038864136],"letter":true,"logical":[1920.0,1080.0],"max_ui":0.0,"minx":22.3203125}

两尺寸各15组×2语×2姿×142帧=8520同屏时刻（各4个角色）和51120对气泡。重点单席7项逐帧真实GPU前层及实物道具保护7952态/尺寸；并发交叉286态/尺寸，包含四同一KINDLE、混合DIG/SMITH/HATCH/LIFT等，并按实际alpha头部投影/面板、尖尾、原生Choice测RGB峰。初版LIFT宽框擦到衣领6/255（Deck2/255）不是脸耳，源点(517.5,345.5)目视确认为领口；更正头像ROI纳入真实耳尖，未修改产品或降低脸耳门槛。

原动作及时序：独立相同场景比例实际11项×两姿×142=3124状态，将局部各层参数和R9比较（见 timing-R9/R10.jsonl）。允许新增外层统一缩放和因视口定位而调整的特效保护位置，不伪称世界像素全相同。

局部轨迹逐字段对照差异计数：{}（如非空，按实说明；新stage/世界位置/灯光参数不作为旧局部轨迹字段）。

A/B在同一精确帧保持姿态、白闪、原绘材质纹理，光强u_light_strength由1→0且仅隐藏GroundShadow，非把人物重新画亮。全合成与局部身体隔离分别测量。

- LIGHT KINDLE body-layers=1；face: 382采样，亮度差+0.05%, red差+0.06%；outer: 1908采样，亮度差-2.96%, red差-3.48%；fire: 928采样，亮度差+3.64%, red差+4.72%

- LIGHT MEND body-layers=1；face: 382采样，亮度差+0.01%, red差+0.01%；outer: 1570采样，亮度差-2.93%, red差-3.48%；fire: 1121采样，亮度差+3.26%, red差+4.17%

- LIGHT COOK body-layers=2；face: 382采样，亮度差+0.67%, red差+0.85%；outer: 1219采样，亮度差-3.51%, red差-3.96%；fire: 605采样，亮度差+3.16%, red差+3.70%

- LIGHT EVOLVE body-layers=1；face: 356采样，亮度差+0.03%, red差+0.04%；outer: 2408采样，亮度差-1.32%, red差-1.58%；fire: 1651采样，亮度差+1.82%, red差+2.18%

实际四种模拟FireLight色温×4席×11动作、地影层次与逐dt更新896/896，实际与期望25%场景色混合四组逐分量一致：{"bad":0,"checks":896,"palette":[[0,[1.0,0.685000002384186,0.332500010728836],[1.0,0.685000002384186,0.332500010728836]],[1,[0.939999997615814,0.655000030994415,0.475000023841858],[0.939999997615814,0.654999971389771,0.475000023841858]],[2,[1.0,0.689999997615814,0.330000013113022],[1.0,0.689999997615814,0.330000013113022]],[3,[0.9375,0.725000023841858,0.470000028610229],[0.9375,0.725000023841858,0.470000028610229]]]}。首次附加夹具误用累计时间应等于单次.2s；引擎实际按逐步clamp并累计_idle时钟，改为两次.05s与真实累计量对照后通过（不改生产）。原生主体/实体道具使用实际光照材质，发光魔法物保留发射，不将全角色粗暴乘暗色；地影位于PaintedBackdrop首Sprite，照片可辨接地点。A/B画面在全合成中同帧比较，并不冒称已验证原版各幕的真实皮肤观感。

## 五、Header / Description 特别复核及返修证据

第一冻稿7BBCE27...的所有原始日志/媒体保存在D/preheader，未覆盖正式成品。硬工单TopBar/Choices/泡区为0；独立用Phase0的36u、水平垂直居中、近似真实字符数量构造独立标题（非原版文字，模拟字体），估墨迹框英297×49、简252×49加15描边。在可见f12–120原1080p有6322演员态与估墨矩形相交，Deck 9592；原混合英Seat4 EVOLVE f75框[967,173.50,1272.76,234.40]确盖中心标题右侧。描述最初默认透明、焦点时可能相交1080 872/Deck3488，不能将其大透明容器误作有效墨迹。已由总控授权窄修Header中心带/条件说明，不改其它业务或图声。终版脚本4ED525D9...，第一次有效Header避让复测每尺寸34080标题模型零碰、11360可见焦点说明零碰；初版QC只8个HEAL f0假阳性：先触发再启用默认透明说明且尚未step、泡尚未显示，修正夹具为触发前已存在的远端焦点场景，全矩阵重跑335928/335928；另中途焦点变化独立测试14624/14624/尺寸，零相交。说明示意文字虽不被气泡覆盖，仍可与后面的EVOLVE亮光重叠，真实游戏中的说明文字对比/可读性须实机评估；不把该假想文字或透明大框当原版实测。焦点出现时安全轨道重新分配在相邻帧可产生明显位置跳变，最大实测1080p267.52px、Deck331.65px，保留遮字安全但非已证明平滑位移；角色/法阵旧时序参数没有跳变。最终使用Godot同名Label/RichTextLabel、字号/字数和真实焦点模拟，在§四附加断言零相交；native真正logical屏幕变换与focus出现/消退/513→885也检验。模拟字体/文字不是实际游戏资源，仍保留实际主机国际化、设定/字体及复杂原生UI实装待验边界。

## 六、音画、双语真实60fps与8件成品

单席按实机座坐标，1920×1080原生渲染不使用上一轮0.82×夸大镜头。每语12×162=1944帧，H.264 1920×1080、r/avg=60/1、32.400s；AAC-LC 48kHz双声道、显式关闭MS/IS/PNS。两片解码1944不同整帧（含HUD）；原生剧场真实运动由逐相邻帧RGB差及局部时序补验。11选项+Seat02双语各一片；12格直接取相应成片段内45/39/24/31/38/43/54/24/52/75/75/45帧，MEND真实.5167、EVOLVE1.25。拼板放在保持物理尺寸原生画幅，不误把影片固定帧率当真实游戏的持续性能。
|场景|中文 mean/P95/max/MidTail（0–255）|英文 mean/P95/max/MidTail|
|---|---|---|
|KINDLE|0.1760/0.4202/0.6036@11/0.1444|0.1759/0.4172/0.6004@11/0.1462|
|LIFT|0.2562/0.4584/0.5276@6/0.2420|0.2559/0.4561/0.5396@6/0.2419|
|SMITH|0.2631/0.7425/1.2512@20/0.1920|0.2618/0.7415/1.2473@20/0.1917|
|MEND|0.2676/0.5995/1.0946@14/0.1849|0.2674/0.5988/1.0928@14/0.1849|
|DIG|0.1663/0.4003/0.5374@4/0.1044|0.1645/0.4227/0.4823@3/0.1044|
|HEAL|0.1316/0.2668/0.4198@3/0.1140|0.1314/0.2821/0.4484@3/0.1132|
|COOK|0.2073/0.4323/0.4871@17/0.1233|0.2056/0.4279/0.4847@17/0.1232|
|CLONE|0.1945/0.5095/0.7310@11/0.1528|0.1978/0.5243/0.7314@11/0.1522|
|RESTORE|0.1998/0.3987/0.4941@6/0.1543|0.2007/0.3964/0.5152@6/0.1549|
|HATCH|0.1571/0.3323/0.4559@55/0.1162|0.1577/0.3402/0.4560@55/0.1165|
|EVOLVE|0.4653/0.8875/1.2650@75/0.4552|0.4680/0.8635/1.2403@75/0.4543|
|SEAT02|0.1760/0.4251/0.6125@11/0.1443|0.1751/0.4223/0.6075@11/0.1447|

24段真立体声L/R最低0.996930，L−R最低0.997266，最大绝对偏移10.7256ms，均满足.985/15ms；全24段无削波、无尾端截断。与签收原WAV比较独立左右声道及差分，不下混。maxTP -1.371 min cue corr 0.990076 maxHF 0.00056。
|语言/段|L/R/差分相关|偏移ms|首/末有声段相关最小值|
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

源最后20ms全数字静音，不把不同尾部统计窗混同；R10未改变11 WAV或源波形。COOK、DIG、HATCH、EVOLVE原音画峰时序由局部3124状态和实际影片双方证据核对。

8件点名交付（标题称7件但实际清单8；旧final-seat2.png不是本单交付目标、不覆盖）。四席1080p PNG并排独立中文、英文两个1920×1080真实本地画幅；Deck单幅1280×800原生16:10；A/B为真实原分辨局部裁区并排而非重造人物。
|文件|尺寸/规格|字节数|SHA256|
|---|---|---:|---|
|wo002_campfire_60fps_en.mp4|1920×1080 / 1944frames /32.4s /60fps|16,411,637|2CA6CE861ADA5A568AABBAA2FE0A5D7869435643436D1DFBF40C0063A3E8F6EC|
|wo002_campfire_60fps_zh.mp4|1920×1080 / 1944frames /32.4s /60fps|16,435,130|327367D29F9CFEB361EEEFDB4EDF468E097FC70622EF904EF08B014D94C98B3A|
|wo002_campfire_proof_en.png|7680×3240|4,197,593|58B76D649E042E9A9288503026B69773D7BC67C3F7917A3DD53C98B92DC6F8D7|
|wo002_campfire_proof_zh.png|7680×3240|4,147,039|47CA764929799599D639ED721FA91817E3E7AF7FF79E7555AF0B21FA9AF9ADE0|
|wo002r10_firelight_ab.png|1180×2084|1,025,501|143E89CF328D9E0BEAFF9E1A57D4F8FF1E4704A2C1B2B843F3629421E2CD88F2|
|wo002r10_scene_4p_coop_1080p.png|3840×1080|855,565|16F66995C215EC5529C3772F9807EEBED1AEE540AE8FC0E7FACD712CB19B38F4|
|wo002r10_scene_4p_deck.png|1280×800|440,136|ADA10ED2E9B86B14A91DE1831A4DB436B92904B072E0F808BCDE3BBDBD6F97CC|
|wo002r10_scene_solo_1080p.png|5760×2160|2,351,799|02162E066568A160F1A826C14623A211B136219435DB8DA1BC2B8DDB56B362C1|

## 七、源文件与冻结核验

- b06_camp_clone_body.png：A23886E628BD2A00EBEE2DD763BB3456E357BE71ED0FAEC53A88CB707447951D

- b06_camp_cook_body.png：633247C4912D5EE4CFAC10AA6F3F87615A0746CB905C0E7116171C7E494A47AE

- b06_camp_cook_pot.png：4E19A66318CDC3664A30CDC9CFC7709C48CBD44B57E725D7638B36F8601BC7F8

- b06_camp_dig_body.png：9C43A82DE1187EBB5E18F1F5B2A55F2D902ADC9941FD895A816B1A47E91887DF

- b06_camp_dig_chest.png：E89E60DA20DBFBECD190040313FC21FC57A26701A6152DC12B567712A9AE2E46

- b06_camp_evolve_body.png：0870F4280EFA4AF79EDBBE40DF385DF572C495C6BA94DD62C347999B997C1698

- b06_camp_hatch_body.png：EEF0D10287FD97EBE43E4D120D9CE54EC644BA3EEA7BB6170EEDAB03918B40BA

- b06_camp_hatch_egg.png：75BE519DB39DC61BE70D22EFAB13B42D78E73F0F1A04C4107901E94E6695A921

- b06_camp_hatch_egg_crack.png：4BC43851F2A81D08EB0CD72D78349223CF2C8B0177930907E2BE57DF6176CB6D

- b06_camp_hatch_shell_bottom.png：B25E78B4CB836777CD64683CBA62B823D7E4E73B59B230D721636419F03AC398

- b06_camp_hatch_shell_top.png：BAFE4CEA261B30449FB862659555D1B20C9921690833BC0CC437B46954B0AAF0

- b06_camp_hatch_spirit.png：A83ABA077874DDAFB59BCE3B4E62838BAB38610CB74ECF15DA0F85BFBAA10CB2

- b06_camp_kindle_body.png：463269B96BE9C7BEAD55D8CAD5C50AE00690ACE6253065B1268BBC652F6A1B99

- b06_camp_kindle_embers.png：0A44204E468BC73BA2FF5DAEE32186F51DE13874BF7D18B8DD2FBE6D3A0CAD5F

- b06_camp_kindle_flame.png：55997836E251351D94F618F8218D64866EEB602155C48665A8BEDFCCAF1368A5

- b06_camp_lift_body.png：316F2C4A6A2EF7F1FDFB58C3A310E86F205F56FC0C60E29699959CCA7242D5E8

- b06_camp_lift_starorb.png：E73580B1949631C1C144EDA7FEDE0D17B2A8AEC4E31825C7083AC1D890D6F447

- b06_camp_mend_body.png：ECA69511DBE93ACEC4012E0DA7EBD67EE1AA971CF8AF4A54F89B4341C2CB21CB

- b06_camp_mend_healring.png：FD8D044D54AA0798D893DF50FF42392230671C12254BB045C7A67F53ADF73AC2

- b06_camp_restore_body.png：CB27D26477DA7D390FC5DCE81F98767E8580C1851519DBAD7F8352FD360BB09C

- b06_camp_smith_body.png：0C770478DD9AFC7846A9FE4FE9BE4765F0D7BAF4FFB27408F81D8B39FDBC663F

- b06_camp_smith_card.png：0377BAF77C87D8D7ED5906E1C391E7701381BCC1C0DE02E62DD8A0EC62F4B2EA

- rest_site_hakimi.png：3398845A5CCA42DAA0A0A6AC18B4017D87A6D8AC39DA306551F07AD6DE359385

- rest_site_hakimi_sleep3.png：30BC68F0F6C28AE5D92F7E1D56B20A467540EFA08E64DCA162DAB446E98F15C4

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

- b06_vfx_bonfire_banner.png：542092B9E23F1C0D4443B112646D80709D26D3C75047858A736685DFAFE6AC39

- b06_vfx_cloud_puff.png：3BE96160D48B9233619207B2EECC6AA16947713ADDA888D9760CB7D900177946

- b06_vfx_crystal_spark.png：0F1397259636A8ED97F459DD7AB19BE85CDE284763B760771D6EBA19612D2542

- b06_vfx_dream_butterfly.png：020E86CC89CDA4F7708451A58C76C67962493DDB0B04390BC8E49720F6F76284

- b06_vfx_evolve_circle.png：B0F2A1C57F7862B2291023F1B5767D6C2DA02D11A0E7BF7725329104A67EAD99

- b06_vfx_evolve_nova.png：44172F5F4EDBE213A7128082B32A18EDD5C42B7ADC7BDE6253FA76A9A550A338

- b06_vfx_evolve_pillar.png：27F7DE2F02A338EB9602911EAA9D03602B538F028F27E1EC732D730FD5BDDE3F

- b06_vfx_godray_beam.png：31A9FC76F4DF8D413146E19CB5FD9F2756EB121021D5F83052A859E402D7D1F5

- b06_vfx_ground_shadow.png：0D84DE36998023BE55901223FFE8BAECE543B5D8490E6AA60838136F89293BAD

- b06_vfx_heal_orb.png：A62198B551D00B4303893DD59415663AF8A1FF9A832B9B0F6A60501125EB002B

- b06_vfx_heal_petal.png：90A9A309A663B3797899AA931CAAED2437968BE4AA39B077A15B44B21BDD4FAF

- b06_vfx_mend_cutin.png：C678F4308ED93104F8426FB752187AF985A299FD6C40C91C41100EA914070EC0

- b06_vfx_p5_slash.png：CE0F2F2003370F9F5EA051B8C6541CA1C98B12FE9DF7F399DC2A081CB9F0C005

- b06_vfx_petal.png：D8243E88B7B02B693B1069DF5A3C27EC06A3C9F458740D04B288B233D75209EC

- b06_vfx_restore_clock.png：357ADF4750E4F1A7940092655296693ADBB5D044CEA1499D0789BCE81E28368D

- b06_vfx_smith_burst.png：DE03AD20D8003FCE890B7B5DB4A11C94C5747588E80B1930AF0633683B98FA25

- b06_vfx_starburst.png：BDC6AA8DC7938F5557B12B287B0DFC57A38D18274E1B7C860D0860DBEE2675A2

- b06_vfx_sun_star.png：08257F443D0B85D63A1C02F1A686D62E16FB27504849CB54EBCBCB1423290879

- b06_vfx_wind_ribbon.png：7A6FD543F536A788AA62A2AAA7B160AA98DC391A14614C4E0C0607BDCFC24F7B

全部前/后 guard JSON原字节相同，工作树授权路径以外无修改，基线及所有旧已签收资产不变。旧四件R9媒体SHA与终版均不同；新增四件已实际解析文件、原字节计数和散列。未触上一个R9的旧Seat02单独PNG。

## 八、失败过程、限制及总控待验

第一冻稿附加探针：LIFT过大的头像框采到衣领而非脸耳，修正源真头耳ROI（原实拍/日志保留），后两尺寸全部0。严格float直接相等的初稿地面断言误报162项，改为地面误差<.0001局部单位，与实际屏幕<.001px双重验证；头部及脚锁标准不放宽。旧合同对HATCH godray_beam增加世界遮挡Shader后遗漏同材质add合法类型36项，按实际混合语义补齐，同样12061/12061重跑；阶段化拼板PIL调用参数初稿type error，仅修QC工具，真实GPU重新导出。Header经独立确证可推断的风险由总控授权B做业务窄修，第一冻稿成品不交付；冻结终版冷复验为唯一接受证据。没有下调任何业务门槛。

未启动实际游戏，因此无宿主程序集真实场景挂载、实际本机/队友HUD/真实菜单字号、真实联机画面同步、用户电脑/SteamDeck硬件60fps持续性能或主观艺术签收结论。原版实际UI字体、语言和条件显隐仍以总控实机验收为准。严格不复制原版美术/场景/源码，原始GPU mock背景仅原创程序化、引用签收Gemini素材。
