# WO-001B | 路线角标和营火互动：技术与绘图交接
**供 Gemini 签审，非已验收实现。** 地图跳动的本机指针和普通联机的投票头像不是同一张图；角色镜像与气泡锚点使用两套席位分组。以下区分实证、制作建议与待测项。此次未运行游戏、未解包或修改 PCK、未制作新图、未触碰玩法。

## 1. 取证范围与复核入口
- wip/b06-next，HEAD b2bfaa0（父提交为工单基线 9cb1b4b）。本地 D:/SteamLibrary/steamapps/common/Slay the Spire 2/data_sts2_windows_x86_64/sts2.dll，10,914,816 字节；FileVersion 0.1.0.0 不是游戏发行版本；MVID 6672e056-6803-48b0-bd60-8036a84e7fbd；SHA-256 395dc11003ea6abed934d9ce13cec62c151715b30399a0d7805978a4e3bdbbf0。上述标识是证据坐标，绝不写成运行时版本门禁。
- 实测方式：git branch --show-current、git log -3 --oneline、PowerShell Get-FileHash、SDK 内 System.Reflection.MetadataLoadContext + PathAssemblyResolver 的 GetMethods/GetFields，以及 PEReader 对指定方法调用目标和分支常量的只读查询；不调用游戏类型。核对 src/GeminiSilent.Mod/Patches/CharacterUiPatch.cs 与 SceneCharacterPatch.cs、Godot 同仓脚本及 PNG；Pillow 实测 alpha。下列 IL 偏移仅用于复核当前 DLL，不是未来补丁定位方式。不附游戏源码、二进制。
- 文中 Player = MegaCrit.Sts2.Core.Entities.Players.Player；MapCoord = MegaCrit.Sts2.Core.Map.MapCoord；取消令牌为 System.Threading.CancellationToken。具体像素布局、性能、多人时序均不能由签名直接推出。

## 2. 地图：两条链，两个验收对象

**本机指针。** MegaCrit.Sts2.Core.Models.CharacterModel 的 string MapMarkerPath 由角色 ID 小写构成 packed/map/icons/map_marker_…png 路径，经缓存返回 Godot.CompressedTexture2D MapMarker。MegaCrit.Sts2.Core.Nodes.Screens.Map.NMapScreen.Initialize(RunState) 对本机玩家调用 NMapMarker.Initialize(Player player)。NMapMarker 是 TextureRect；Initialize IL 0x13–0x22 仅在单人或 GameMode.Blitz（当前枚举 4）启用；0x2E–0x33 设置纹理，初始隐藏。NMapScreen.InitMarker(MapCoord) → void NMapMarker.SetMapPoint(Control node)。_Ready 的基准偏移 (-控件宽/2, -35)，SetMapPoint 用目标宽的一半对中，加偏移，重启本身的缩放/位置 tween；约 0.2 s 入场、25 UI 单位弹跳、0.75 s 回落；Invert() 改变纵向符号，ResetMapPoint()/HideMapPoint() 控制隐藏。不要固定覆盖控件 Scale，不把 UI 单位写成实机屏幕像素。

**现有替图。** CharacterUiPatch.cs:38–39、约 400–432：Silent + EnableMod/EnableIcons 时，路径与纹理 getter 均优先 map_marker_silent_49x64.png，再 map_marker_silent_46x60.png；均缺则保留原结果。49/46 不是不同玩家、也不是同时叠两张。保留 CompressedTexture2D 无损导入和缺图回退。alpha 的左右边界都是满宽，下表为半开区间：

|PNG|alpha>0 外框|alpha≥128 外框|alpha≥128 占画布|
|---|---|---|---|
|49×64|[0,2,49,63]|[0,5,49,60]|46.27%|
|46×60|[0,2,46,59]|[0,4,46,56]|46.85%|

小面积内不到一半像素达到半不透明，细部在缩放后可能消失；这是可检验的解释，不是对社区截图的实机诊断。不要等比放大原稿再截边。首选同外框内重绘大剪影、明暗双边，四周 1 px 透明：主图最大建议有色框 47×62，回退 44×58；只保证纹理自身不切边。元数据不能证明场景端允许任何额外溢出；若仍不足，投影测四边、倒置、跳动极点的父级裁切矩形与邻节点空地，取最小余量再为纯视觉子层扩边。没测出余量就不扩大控件、不动点击热区。

**普通多人。** NMapScreen.OnPlayerVoteChangedInternal(Player,MapCoord?,MapCoord?) 刷新 NMapPoint.VoteContainer；MegaCrit.Sts2.Core.Nodes.CommonUi.NMultiplayerVoteContainer.RefreshPlayerVotes(bool animate) 按投票谓词读玩家集合，按玩家去重、增删 VoteIcon、保持已有条目，取消票时退场。新实例 ui/multiplayer_vote_icon 在 IL 0xED 获取 CharacterModel.IconTexture，0x118 取 IconOutlineTexture 写入 Outline；不是为每人堆叠 NMapMarker。GetVoteIndex(Player) 查询票集合索引。原生间距/叠放和缩放由节点场景/动画共同决定，不承诺固定像素或屏幕最终顺序。若要强化联机投票，只针对符合资格的该容器子视图，不在全局图标 getter 放大（会影响顶栏等）。同投、分投、改投、撤票独立于本机路线指针测。

## 3. 营火：选择成功才表现，绝不接管结算

- 主类型：MegaCrit.Sts2.Core.Nodes.Rooms.NRestSiteRoom；MegaCrit.Sts2.Core.Nodes.RestSite.NRestSiteCharacter、NRestSiteButton；MegaCrit.Sts2.Core.Entities.RestSite.RestSiteOption 及其子类；MegaCrit.Sts2.Core.Multiplayer.Game.RestSiteSynchronizer。
- 建房：NRestSiteRoom.Create(RestSiteRoom room, IRunState runState)；void _Ready() 顺序取 BgContainer/Character_1…Character_4，按玩家序调用 NRestSiteCharacter.Create(Player player,int characterIndex)，挂对应容器，本地位置归零。当前 IL 0x215–0x21C 为零基序号取模 2 等于 1 时调 void FlipX()。一人 [原]、二人 [原,镜]、三人 [原,镜,原]、四人 [原,镜,原,镜]。仓库 SceneCharacterPatch.cs 旧注释“3、4 翻转”与实物冲突，以调用条件为准。独立的 Control GetRestSiteOptionAnchor() 判断索引 <2：前两席用 %ThoughtBubbleLeft，后两席 %ThoughtBubbleRight。不要把气泡分组当镜像条件；世界坐标/间距需看实际场景。
- 既有接入：SceneCharacterPatch.ApplyRestSiteHakimi 仅对合资格 Silent，按 LocalPlayerOnly 判断，隐藏而不删除原 Spine，把单一 HakimiRestSiteVisual (Node2D) 插在原 ControlRoot/Hitbox/SelectionReticle 之后的视觉层（子序 0）。缺专属资源保留既有回退。_Ready/FlipX 后置已接入；原版翻 Spine、直接 Sprite2D 和 ControlRoot，mod 自己镜像 Node2D 的 X scale/position。新增子件跟随这个容器，绝不能再次逐件翻转。
- 预览、选中、成功分离。角色 void ShowHoveredRestSiteOption(RestSiteOption option)、SetSelectingRestSiteOption(option)、ShowSelectedRestSiteOption(option)。前两者可取消；hover/按下不能演成成功。按钮 void OnRelease() → Task SelectOption(RestSiteOption option) → Task<bool> ChooseLocalOption(int index) → Task<bool> ChooseOption(Player player,int optionIndex)。后者状态机在 0x15B 附近通知 Before，0x182 调 Task<bool> RestSiteOption.OnSelect()，0x283 附近通知 After，带 success 和 playerId。
- 本地成功：按钮的 SelectOption 状态机在成功时调 void NRestSiteRoom.AfterSelectingOption(RestSiteOption option)，内部 Task AfterSelectingOptionAsync(option) 调 Task DoLocalPostSelectVfx(CancellationToken ct)。远端：void NRestSiteRoom.OnAfterPlayerSelectedRestSiteOption(RestSiteOption option,bool success,ulong playerId) 有多人门槛；0x41/0x50/0x58 表示成功时确认且仅非本机走 Task DoRemotePostSelectVfx()。供 WO-002：优选这对房间通知做只读 Postfix，本机走前者，远端只走后者且 success=true、Owner/席位身份一致；用 NRestSiteRoom.GetCharacterForPlayer(Player player) 取活节点。角色不存在/不在树中则不播。不要同时再挂各子类 VFX 或按钮，以免双触发；反射签名变化只停用该装饰，不锁版本。
- 离场：BeforeExitingRoom() 标记退出；_ExitTree() 取消房间 token 并解绑 PlayerHoverChanged、BeforePlayerOptionChosen、AfterPlayerOptionChosen；角色 _ExitTree() 取消自己的延迟任务。新增短演出只允许改专属节点纹理、位移、可见度；新动作替换时取消旧 tween、结束回 idle，退出/禁用时断开自有信号、停粒子、释放自有子树与引用。跨帧检查实例有效且仍在树，无静态强引用人物/房间；不取消游戏 token，不吞异常改变游戏控制流，不延长原任务，不调结算/网络同步方法。此设计不改 affects_gameplay:false；无泄漏/无联机影响仍需实机回归，不能写成 100% 已证。
- 本地枚举到的类 / OptionId：HealRestSiteOption / HEAL（休息），SmithRestSiteOption / SMITH（锻造升级），LiftRestSiteOption / LIFT（锻炼），KindleRestSiteOption / KINDLE（添火），DigRestSiteOption / DIG（挖掘）。均有本地与远端表现入口。还有 Clone、Cook、Evolve、Hatch、Mend、Restore 子类；**未检出 RecallRestSiteOption**，不可凭译名把 Restore 当 Recall。选项不保证每局存在，未知选项保留原样。无论如何不改 OnSelect、ChooseOption、伤害/治疗、卡牌选择、随机数、Proceed、网络消息及返回值。

## 4. WO-002 美术交接单（建议定稿坐标，不表示已绘制）
根路径 res://gemini_silent_icons/。透明 RGBA、源图左上为 (0,0)，+x 向右、+y 向下；主体朝本席火源，母版按未翻转时向右构图，镜面只依现有角色容器翻一次；若目标场景方向与构图假设不合，再在视觉根配准。旧两张睡姿继续供 idle、成功后归位，优先做 LIFT、KINDLE；HEAL/SMITH/DIG 专属图按总控选择，没审定用原版。每行是一个独立交付件。

|相对文件名|画布 px；锚点 px|制作/留白|
|---|---|---|
|ui_icons/map_marker_silent_49x64.png|49×64；(24,62) 指针落点|四边 1 px，全尺寸和 1× 同审；剪影、双边、尖端清楚。|
|ui_icons/map_marker_silent_46x60.png|46×60；(22.5,58) 落点|四边 1 px；对齐同款，独立校像素，不硬裁主图。|
|ui_icons/b06_vote_silent_face.png|64×64；(31.5,31.5) 居中|可选联机专用；4 px 留白，少量大色块，不改全局头像。|
|ui_icons/b06_vote_silent_outline.png|64×64；同上|同剪影/留白，深色外缘约 2 px、浅亮内缘约 1 px。|
|scenes/b06_camp_heal_rest.png|1024×1024；(512,970) 接地点|可选；双臂收拢的休息姿势，接现有呼吸。|
|scenes/b06_camp_lift_body.png|1024×1024；(512,970)|举重发力，手柄接点 (620,610)，主体不含器械。|
|scenes/b06_camp_lift_weight.png|384×256；(192,150) 手柄|独立重量道具，四边 ≥12 px，跟随抓点。|
|scenes/b06_camp_kindle_body.png|1024×1024；(512,970)|前倾伸手，接点 (700,670)，不画原生火堆。|
|scenes/b06_camp_kindle_log.png|384×192；(74,106) 手端|独立柴，四边 ≥12 px，短弧递送。|
|scenes/b06_camp_kindle_embers.png|256×256；(128,216) 发射点|四边 ≥12 px，少量暖火星，允许禁用，无屏闪。|
|scenes/b06_camp_smith_body.png|1024×1024；(512,970)|可选；明确举锤，手柄接点 (636,562)。|
|scenes/b06_camp_smith_hammer.png|384×384；(104,279) 手柄|可选；四边 ≥12 px，挥向画面右侧，不表现卡牌结果。|
|scenes/b06_camp_dig_body.png|1024×1024；(512,970)|可选；俯身，抓点 (630,680)，不预示奖励。|
|scenes/b06_camp_dig_spade.png|384×384；(100,92) 手柄|可选；四边 ≥12 px，朝右下，不遮气泡/按钮。|

营火所有主体左右 ≥48 px、顶 ≥48 px、底 ≥32 px 留透明空间，以实际 alpha 底线校准接地。既有脚本 hakimi_rest_site_sprite.gd::_apply_pose_transform 两张睡姿 position/scale 分别为 (-48,-29)/0.62、(-46,-18)/0.63；新图不要只按纹理中心对齐。建议时序 0.18 s 预备、0.24 s 位移、0.22 s 保持、0.28 s 归位，严格 delta 驱动。免文字、透明边无白垫，亮纸/暗背景各验一次；主体轮廓局部对比建议 ≥3:1，不靠细点发丝表达；所有拆件未翻转只画一版。原有原创/授权及署名边界不变，不搬运游戏贴图。

## 5. 总控目检与残余风险（未执行）
1. 1280×800 及 1920×1080、可用 UI 缩放极值、四角/密集节点、正向/Invert，录下角标入场、弹跳、回落；记录控件矩形与可见包围框，主图/回退/全缺/关图标四组对照，热区不变，边缘不裁。普通四人同点、分投、切票、撤票；Blitz 另测。不得从 PNG 尺寸反推最终物理 px。
2. 1/2/3/4 人分别核座，四席同屏记录 [原,镜,原,镜]，气泡 [左,左,右,右]；双 Silent + 非 Silent、本机/队友、开关两态；手与道具不脱离、不二次镜像、遮挡不越席。没有四人实机不写“联机已过”。
3. hover/按下/取消 Smith 选卡/失败均零次成功演出；成功各席每观察端恰 1 次；同时成功、不同选项、提前离房、关视觉、缺图都应原流程可继续。未知选项不加演出。单独检查原版选项与回合结果完全不变。
4. 连续进出十轮，记录活动 tween/节点数、Godot orphan/失效引用及日志是否归基线，复核中断退出时无回调残留。以 60 fps MP4（设备、分辨率、每一席、动作开始/结束）验收，不用概念图/截图替代。此文没有宣称运行态帧率、裁切上限、内存稳定性或多人兼容已经过关。
