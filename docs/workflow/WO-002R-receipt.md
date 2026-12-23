# WO-002R | 营火站睡比例、持物锚点与气泡节奏 · 独立验收回执
**工程验收通过，交 Gemini 目视签审。** 这是 Godot 独立项目及条件回归证据，不是已装游戏、真实联机或上线结果。
- 工作树：C:/Users/13531/.codex/worktrees/gs-b06-next/GeminiSilent，隔离分支 wip/b06-next，起点和交接 HEAD 5c886de9a1a000efec7aa34fdff8515440e0e180。
- 前置：读取 WO-002R.md 和项目约束。保留 WO-002 的全部既有未提交改动；本轮未提交/暂存/推送、发布、重打 PCK、启动已装游戏或写 Steam mods。

## 代理与改动上界
|分工|代理（实际模型/档位）|交付|
|---|---|---|
|WO-002R-Godot|/root/wo001_b62 · gpt-6.2-astra / ultra|唯一生产改动：godot/GeminiSilentIcons/gemini_silent_icons/scripts/hakimi_rest_site_sprite.gd；保留公共入口、按需资源、文字开关及释放。|
|WO-002R-Verify-60fps|/root/wo002_verify · gpt-6.2-astra / ultra|录制夹具 work/dispatch/logs/wo002_verify/godot/record.gd 统一相机；独立跑净构建、所有套件、额外几何/收招和十轮检查；在指定位置覆盖实录并保留 Seat 2 单帧与日志。|
- 除上表脚本外没有生产文件改动。此前 WO-002 在未提交工作树的 32 项（3 已跟踪修改 + 29 未跟踪）只是相对 Git 基线的累计清单，不是本轮新增 32 项。原补丁/测试/26 个导入文件的存在不意味着此次重写。最终 git diff --check 0；0 staged。验证开始和结束使用 git ls-files --cached --others --exclude-standard 按 *.cs / *.import 选取 424 个仓库源文件，对每个相对路径和文件 SHA-256 拼接进行集合哈希：15898C3F1DA07B6F88DE61BFFED202B1CAA01A721CEF2BAB7532CC7B4525B186，前后一致。生成的 bin/obj 与验证夹具不在仓库源文件集合。两份清单版本、依赖、affects_gameplay 未动，未新增素材/音轨或插播视频。

## 返工前后
- 生产脚本原 SHA256 132A32E2D508970D90A2AF6591A4FE9A0BD23EEEC4EC0D2BFF6462A1D908EA00；本次最终 22DE501C9796D3C5755EC93CF4704BB5AC115B98EEA24F5136C2A402E80EE744，渲染所用生产脚本与其逐字节一致。
- 主体 0.39 → 0.58。实施代理同源 918px 高度测算的站姿从 358.02 → 532.44 px；姿态非相同外框，而是统一舞台尺度。单人所有 11 段座位同用 (0.82,0.82)/y=480（去掉 HEAL 特例）；最后左右两幅均为同一 2 号位，(-0.76,0.76)/y=492，供中英并排比较。
- C 独立核对源锚点：KINDLE (512,-10), 0.54 基础、浮 20；LIFT (724,221), 0.48、64 基础上移；SMITH (745,365), 0.50；MEND (940,252), 0.32+0.34 smoothstep 并保留呼吸；DIG (512,-28), 0.56；HATCH (512,-16), 0.72；COOK (805,815), 0.78 基础；CLONE 水平位移 -210。RESTORE 环中心从常量改为当前 rig.transform × ((906,262) − FOOT)，半径 56/45。其余指定程序图元围绕当前锚点应用 1.42 倍变换，微小半径/全透明星形三角化保护仍在。
- CONTACT_Y 两姿为 267 / 284；独立 11 项×2 姿×9 个时间点检查，最大脚锁误差 0.000000。BODY_END 2.15 → 2.32；身体淡出区间 2.04–2.32s，气泡 2.08–2.36s。t=2.17s 身体/气泡 alpha 实测 0.55348/0.75647，t=2.32s 0/0.05539，2.36s 后清理。高道具气泡 (-46,-372)，普通站姿 (-46,-310)，HEAL 两姿 (25,-328) / (-214,-238) 保持不变。
- 实施代理报告前后各 251 帧及 1208/1208 检查；上述 C 的独立几何、锚点、两姿脚锁与收招检查为 514/514（非引用前案数据）。目视项目工程实录的宝箱/蛋/火团未遮挡额头、面部或猫耳；源画中央极细翘发边界可能与道具像素相邻或相叠，不代表每根发丝都无接触，不为扩大留空擅改总控指定坐标。

## 复验（停写后实际执行）
- .NET 9.0.321，dotnet clean src/GeminiSilent.Mod/GeminiSilent.Mod.csproj -c Release；dotnet build 同项目 -c Release，按前单设置 Sts2ManagedDir / BaseLibDir：各 exit 0，0 warnings / 0 errors。
- dotnet run --project tests/SettingsUi/SettingsUi.csproj -c Release：140/140；DamageImpact/Impact.csproj：53/53；IntentNumbers/IntentNumbers.csproj：418/418；CampfireMapRoutes/CampfireMapRoutes.csproj：1563/1563；python -B -m unittest discover -s tests/StatusEffects -v：35/35。各退出 0，合计 2209/2209。新增的 1563 是策略和已编译适配契约断言，不是 1563 场游戏。
- Godot 4.5.1 stable mono f62fdbde1。使用原项目隔离副本，保持生产资源相对路径；只更新生产脚本与验证夹具，不改项目 .import。--headless --verbose --audio-driver Dummy --fixed-fps 60 --script res://stress.gd：10 轮全部触发 11 项、交替中断/自然消失/活动离树、包括 2/4 号位基向、资源与双语；640/640，exit 0，0 SCRIPT ERROR。各轮 orphan=0，活动节点/音频节点/Tween 相对基线=0；等待真实混音线程清理后所有 WAV weakref 归零，0 退出泄漏。额外 --headless --script res://002r_geom.gd 实测几何 514/514，exit 0。
- OpenGL 3.3 / NVIDIA RTX 4070 Ti 真实 GPU；--rendering-method gl_compatibility --resolution 1280x800 --fixed-fps 60 --write-movie <temporary.avi> --script res://record.gd。全部 11 项依次真实步进 + 最后中英并排镜像，12×162=1944 内容帧，exit 0，GPU 日志 0 ERROR。全部 1833 个实录气泡矩形样本在画幅内，min_y=117.08，相对 y=111 标题线至少 6.08 px；水平范围 261.60–1073.38，镜像正向。第一次预览发现夹具脚注与靴子太近，仅将非游戏用的席位说明文字横移，再完整重录；镜头比例及生产文件不变。
- FFmpeg / ffprobe 9.1；H.264/AAC 转码并按全内容帧数截尾，未增插帧。最终 12 段角色区域均有动态画面，两语镜向、头顶气泡及 8 格关键帧人工复看；音频逐段有非零解码峰值。固定 60fps 实录不等于完整游戏持续 60fps 性能认证。

## 实物（覆盖后逐字节回读）
- `work/dispatch/captures/wo002_campfire_60fps.mp4` · 1280×800, 60/1 fps, 1944 帧, 32.400 s, H.264 yuv420p + AAC · 13,022,930 bytes · SHA256 F5218141C376CD2CE80BB00EBA5ED4E8995F7F602E3D3F6F8328B6675F44993A
- `work/dispatch/captures/wo002_campfire_proof_sheet.png` · (2560, 3200), 2,906,077 bytes · SHA256 E6186A0631305400BA50C2CEDE66B8CF2219FA428FA97B44209F3407BA78EA37
- `work/dispatch/captures/final-seat2.png` · (1280, 800), 474,019 bytes · SHA256 2061EE2A339AF531345DC069A347B30F2D31D658453E50DB0020ABC0453D33AD
- 新日志/辅助夹具：work/dispatch/logs/wo002r_verify/{clean.log,build.log,SettingsUi.log,DamageImpact.log,IntentNumbers.log,CampfireMapRoutes.log,StatusEffects.log,tenround-final.log,geometry.log,render-final.log,media-final.log,fingerprint.py,before.txt,after.txt,media.py,final-seat2.png,final-review.jpg,wo002_campfire_60fps_ffprobe.json}；其余 AVI、分段验证文件等仅为忽略区中间件，不作为发布材料。工作树原夹具目录中附独立几何检查 002r_geom.gd。
- 拼板：KINDLE/LIFT/SMITH/MEND/DIG/HEAL/HATCH/2号位双语。保留独立 final-seat2.png，便于原分辨率查看。游戏真实四席布局、联机和第三方性能不在此隔离验证范围。不写生产版本号，不发版。总控负责最终目视签收和备份。
