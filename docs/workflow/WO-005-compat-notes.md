# WO-005 · 宿主与皮肤兼容评估

前两节保留 WO-005 的静态评估。宿主实测见 [WO-006](WO-006-dual-branch.md)，当前包布局与管理器复验见 [WO-007](WO-007-skin-managers.md)。

## 1. 数据、边界与复测

- 基线 `wip/b06-next@71c52b6`；现装 `release_info.json`：`v0.115.0`，游戏提交 `5b7e59a8`。`sts2.dll` SHA-256：`395DC11003EA6ABED934D9CE13CEC62C151715B30399A0D7805978A4E3BDBBF0`；MVID：`6672e056-6803-48b0-bd60-8036a84e7fbd`。
- 元数据对照：基线 59 类、158 个唯一方法；含本单 B3 的临时源码快照（.NET 9 Release，0 warning / 0 error）60 类、160 个唯一方法，8 个动态目标提供器。所有指定目标均唯一匹配，0 缺失、0 多解。B3 的 NCard.OnFreedToPool 已是既有目标，故 3 个挂点只增加 2 个唯一方法。
- `tests/CompatResilience/HostAudit.cs` 通过 MetadataLoadContext 读取实际模组注解，合并类/方法目标与显式参数，按元数据标识去重；8 个动态提供器按实际源码中的选择条件复核并在探针中列明。通过 PEReader 解码装载器 IL 操作数字段/调用引用。**不调用宿主方法，不装载 PCK，不实际安装 Harmony detour**。某方法可解析不等于宿主运行时语义或多人行为已认证。
- 建议独立 QA 在所有人停写后对其刚生成的实际 Release DLL 重跑下列两项，再核对本表。第一项正常输出 `CompatResilience passed=20/20`，第二项打印逐类实际签名、风险可见性、加载链，未解析/歧义或未审计的新动态提供器导致非零退出码。

```powershell
. ./tools/local_toolchain.ps1
$env:DOTNET_ROOT = Join-Path (Get-GeminiToolchain).Tools 'dotnet-9'
$env:DOTNET_ROLL_FORWARD = 'Major'
# Sts2ManagedDir 指向被测副本的 data_sts2_windows_x86_64。可选的 BaseLibDir 指向库目录。
$hostManaged = (Resolve-Path -LiteralPath $env:Sts2ManagedDir).Path
& "$env:DOTNET_ROOT\dotnet.exe" run --project tests/CompatResilience/CompatResilience.csproj -c Release
& "$env:DOTNET_ROOT\dotnet.exe" run --no-build --project tests/CompatResilience/CompatResilience.csproj -c Release -- --host-audit src/GeminiSilent.Mod/bin/Release/net9.0/GeminiSilent.dll $hostManaged
```

## 2. 失败边界与版本敏感项

`Assembly.GetTypes()` 遇到 `ReflectionTypeLoadException` 只保留可用类型，记录数量后继续。补丁仍按原有稳定次序安装，但**每一类**的 Harmony 处理都有自己的异常边界：记录类名、根因类型及去掉换行的消息，随后处理下一类。不承诺失败类内早已安装的钩子可以回滚，不影响其他类继续尝试。可选设置、即时刷新、退出清理也分别隔离；BaseLib 缺席/延迟加载不构成硬依赖。

- **[N] 非公开目标**优先回归，特别是 OnPlay、动画内部方法、数据结果计算、私有资源/图标 getter 和 Pile 动画；改名、签名/可见性变化都可能使该类挂装失败。
- **[P] 公开目标**仍不等于长期稳定 API。重点是带上下文/异步签名的 Hook、命令重载、VFX Create、卡牌池化、预热任务与角色 UI getter；签名匹配也不能证明新版本回调时机相同。
- **带主动探测的三类**：MapVoteSkin（含投票宿主字段）、RestSiteLocalSuccessPatch、RestSiteRemoteSuccessPatch 在 `HarmonyPrepare` 验证目标/签名，不支持时主动不装。其他类由逐类隔离兜底；缺少其私有依赖时某项展示降级，不声称每条路径都有主动探测。
- 公私可见性逐方法标在下面。此表只列技术挂点，不披露隐藏内容。

| 补丁类 | v0.115.0 实际目标（参数为简单类型名） |
|---|---|
| `ApothecaryCue` | `Hook.AfterPowerAmountChanged(ICombatState,PlayerChoiceContext,PowerModel,Decimal,Creature,CardModel) [P]` |
| `BlurBlockVfxPatch` | `VfxCmd.PlayOnCreatureCenter(Creature,String,Boolean) [P]` |
| `BulletTimeBadge` | `NPowerAppliedVfx.Create(PowerModel,Int32,Boolean) [P]`<br>`NPowerAppliedVfx._Ready() [P]` |
| `BulletTimeSource` | `PowerCmd.Apply(PlayerChoiceContext,PowerModel,Creature,Decimal,Creature,CardModel,Boolean) [P]`<br>`PowerCmd.ModifyAmount(PlayerChoiceContext,PowerModel,Decimal,Creature,CardModel,Boolean) [P]` |
| `CardActionPatch` | `AttackCommand.Execute(PlayerChoiceContext) [P]`<br>`BladeOfInk.OnPlay(PlayerChoiceContext,CardPlay) [N]`<br>`CalculatedGamble.OnPlay(PlayerChoiceContext,CardPlay) [N]`<br>`CardPileCmd.Draw(PlayerChoiceContext,Decimal,Player,Boolean) [P]`<br>`CloakAndDagger.OnPlay(PlayerChoiceContext,CardPlay) [N]`<br>`CreatureCmd.GetDamageResults(IRunState,ICombatState,Creature,Decimal,ValueProp,Creature,CardModel,DamagePreviewTiming) [N]`<br>`EchoingSlash.OnPlay(PlayerChoiceContext,CardPlay) [N]`<br>`Expertise.OnPlay(PlayerChoiceContext,CardPlay) [N]`<br>`FanOfKnives.OnPlay(PlayerChoiceContext,CardPlay) [N]`<br>`HiddenDaggers.OnPlay(PlayerChoiceContext,CardPlay) [N]`<br>`Hook.AfterCardDrawn(ICombatState,PlayerChoiceContext,CardModel,Boolean) [P]`<br>`Hook.AfterCardGeneratedForCombat(ICombatState,CardModel,Player) [P]`<br>`Hook.AfterCardPlayed(ICombatState,PlayerChoiceContext,CardPlay) [P]`<br>`Hook.AfterDamageGiven(PlayerChoiceContext,ICombatState,Creature,DamageResult,ValueProp,Creature,CardModel) [P]`<br>`Hook.BeforeCardPlayed(ICombatState,CardPlay) [P]`<br>`LeadingStrike.OnPlay(PlayerChoiceContext,CardPlay) [N]`<br>`MementoMori.OnPlay(PlayerChoiceContext,CardPlay) [N]`<br>`NCreature.SetAnimationTrigger(String) [P]`<br>`NDamageNumVfx.Create(Creature,DamageResult) [P]`<br>`NGrandFinaleImpactVfx._Ready() [P]`<br>`NGrandFinaleVfx.Create(Creature) [P]`<br>`NGrandFinaleVfx._Ready() [P]`<br>`StormOfSteel.OnPlay(PlayerChoiceContext,CardPlay) [N]`<br>`UpMySleeve.OnPlay(PlayerChoiceContext,CardPlay) [N]` |
| `CardClassHintPatch` | `NCard.OnFreedToPool() [P]`<br>`NCard.Reload() [N]`<br>`NCard.UpdateVisuals(PileType,CardPreviewMode) [P]` |
| `CardFramePatch` | `CardPoolModel.get_FrameMaterial() [P]` |
| `CardLibrarySilentFilterPatch` | `NCardLibrary._Ready() [P]` |
| `CardPoolEnergyIconPathPatch` | `CardPoolModel.get_EnergyIconPath() [P]` |
| `CardPortraitPatch` | `CardModel.get_BigPortrait() [P]`<br>`CardModel.get_Portrait() [P]` |
| `CardTrailPatch` | `CardPileCmd.AppendPileLerpTween(Tween,NCard,PileType,Nullable<PileType>) [N]`<br>`NCardTrailVfx._Ready() [P]`<br>`NPlayerHand.Add(NCard,Int32) [P]` |
| `CharacterLoadWarmupPatch` | `PreloadManager.LoadRunAssets(IEnumerable<CharacterModel>) [P]` |
| `CharacterSelectScenePatch` | `CharacterModel.get_CharacterSelectBg() [P]`<br>`CharacterModel.get_CharacterSelectTransitionPath() [P]` |
| `CharacterUiPatch` | `CharacterModel.get_ArmPaperTexture() [P]`<br>`CharacterModel.get_ArmPointingTexture() [P]`<br>`CharacterModel.get_ArmRockTexture() [P]`<br>`CharacterModel.get_ArmScissorsTexture() [P]`<br>`CharacterModel.get_CharacterSelectIcon() [P]`<br>`CharacterModel.get_CharacterSelectIconPath() [N]`<br>`CharacterModel.get_CharacterSelectLockedIcon() [P]`<br>`CharacterModel.get_CharacterSelectLockedIconPath() [N]`<br>`CharacterModel.get_Icon() [P]`<br>`CharacterModel.get_IconOutlineTexture() [P]`<br>`CharacterModel.get_IconOutlineTexturePath() [N]`<br>`CharacterModel.get_IconTexture() [P]`<br>`CharacterModel.get_IconTexturePath() [N]`<br>`CharacterModel.get_MapMarker() [P]`<br>`CharacterModel.get_MapMarkerPath() [N]` |
| `CloakBlockVfxPatch` | `CreatureCmd.GainBlock(Creature,Decimal,ValueProp,CardPlay,Boolean) [P]`<br>`Hook.AfterBlockGained(ICombatState,Creature,Decimal,ValueProp,CardModel) [P]`<br>`VfxCmd.PlayOnCreatureCenter(Creature,String,Boolean) [P]` |
| `ContactForeground` | `AttackCommand.Execute(PlayerChoiceContext) [P]`<br>`BubbleBubble.OnPlay(PlayerChoiceContext,CardPlay) [N]`<br>`Hook.AfterDamageGiven(PlayerChoiceContext,ICombatState,Creature,DamageResult,ValueProp,Creature,CardModel) [P]`<br>`NDaggerSprayFlurryVfx.Create(Creature,Color,Boolean) [P]`<br>`NGaseousImpactVfx._Ready() [P]` |
| `CreatureDeathVisualHarmonyPatch` | `NCreature.AnimTempRevive() [N]`<br>`NCreature.StartDeathAnim(Boolean) [P]`<br>`NCreature.StartReviveAnim() [P]`<br>`NCreature._Ready() [P]` |
| `CreatureVisualsPatch` | `NCreature._Ready() [P]` |
| `CutInHookPatches` | `Hook.AfterCardDiscarded(ICombatState,PlayerChoiceContext,CardModel) [P]`<br>`Hook.AfterCardDrawn(ICombatState,PlayerChoiceContext,CardModel,Boolean) [P]`<br>`Hook.AfterCombatVictory(IRunState,ICombatState,CombatRoom) [P]`<br>`Hook.AfterDamageReceived(PlayerChoiceContext,IRunState,ICombatState,Creature,DamageResult,ValueProp,Creature,CardModel) [P]`<br>`Hook.AfterPowerAmountChanged(ICombatState,PlayerChoiceContext,PowerModel,Decimal,Creature,CardModel) [P]`<br>`Hook.AfterRestSiteHeal(IRunState,Player,Boolean) [P]`<br>`Hook.AfterSideTurnEnd(ICombatState,CombatSide,IEnumerable<Creature>) [P]`<br>`Hook.AfterSideTurnStart(ICombatState,CombatSide,IReadOnlyList<Creature>) [P]`<br>`Hook.BeforeCardPlayed(ICombatState,CardPlay) [P]`<br>`Hook.BeforeCombatStart(IRunState,ICombatState) [P]` |
| `DaggerFlurryPatch` | `AttackCommand.Execute(PlayerChoiceContext) [P]`<br>`NCreature.SetAnimationTrigger(String) [P]`<br>`NDaggerSprayFlurryVfx.Create(Creature,Color,Boolean) [P]` |
| `DreamForeground` | `NNightmareHandsVfx.Create() [P]`<br>`Nightmare.OnPlay(PlayerChoiceContext,CardPlay) [N]` |
| `EnergyCounterReadyPatch` | `NEnergyCounter._Ready() [P]` |
| `EnergyIconHelperGetPathPatch` | `EnergyIconHelper.GetPath(String) [P]` |
| `EscapeGuardPatch` | `CombatHistory.BlockGained(ICombatState,Creature,Int32,ValueProp,CardPlay) [P]`<br>`EscapePlan.OnPlay(PlayerChoiceContext,CardPlay) [N]` |
| `FakeMerchantCharacterPatch` | `NFakeMerchant._Ready() [P]` |
| `FlaskWarmupPatch` | `NGame.StartNewSingleplayerRun(Player,Boolean,IReadOnlyList<ActModel>,IReadOnlyList<ModifierModel>,String,GameMode,Boolean,Int32,Nullable<DateTimeOffset>) [P]` |
| `GameOverDeathVisualHarmonyPatch` | `NGameOverScreen.MoveCreaturesToDifferentLayerAndDisableUi() [N]` |
| `InlineEnergyIconPatch` | `LocString.GetFormattedText() [P]` |
| `KillShowHookPatches` | `Hook.AfterCardPlayed(ICombatState,PlayerChoiceContext,CardPlay) [P]`<br>`Hook.AfterCombatEnd(IRunState,ICombatState,CombatRoom) [P]`<br>`Hook.AfterCombatVictory(IRunState,ICombatState,CombatRoom) [P]`<br>`Hook.AfterDamageGiven(PlayerChoiceContext,ICombatState,Creature,DamageResult,ValueProp,Creature,CardModel) [P]`<br>`Hook.AfterSideTurnStart(ICombatState,CombatSide,IReadOnlyList<Creature>) [P]`<br>`Hook.BeforeCardPlayed(ICombatState,CardPlay) [P]`<br>`Hook.BeforeCombatStart(IRunState,ICombatState) [P]`<br>`Hook.BeforeSideTurnEnd(ICombatState,CombatSide,IEnumerable<Creature>,Action) [P]`<br>`Hook.BeforeSideTurnStart(ICombatState,CombatSide,IReadOnlyList<Creature>) [P]` |
| `LivingEffectScope` | `AfterimagePower.AfterCardPlayed(PlayerChoiceContext,CardPlay) [P]`<br>`AutomationPower.AfterCardDrawn(PlayerChoiceContext,CardModel,Boolean) [P]`<br>`BeaconOfHopePower.AfterBlockGained(Creature,Decimal,ValueProp,CardModel) [P]`<br>`CalamityPower.AfterCardPlayed(PlayerChoiceContext,CardPlay) [P]`<br>`ConcoctPower.AfterDamageGiven(PlayerChoiceContext,Creature,DamageResult,ValueProp,Creature,CardModel) [P]`<br>`CorrosiveWavePower.AfterCardDrawn(PlayerChoiceContext,CardModel,Boolean) [P]`<br>`EntropyPower.AfterPlayerTurnStart(PlayerChoiceContext,Player) [P]`<br>`MayhemPower.AfterAutoPrePlayPhaseEntered(PlayerChoiceContext,Player) [P]`<br>`NoxiousFumesPower.AfterSideTurnStart(CombatSide,IReadOnlyList<Creature>,ICombatState) [P]`<br>`PanachePower.AfterCardPlayed(PlayerChoiceContext,CardPlay) [P]`<br>`PlatingPower.BeforeSideTurnEndEarly(PlayerChoiceContext,CombatSide,IEnumerable<Creature>) [P]`<br>`PoisonPower.Trigger() [P]`<br>`PrepTimePower.AfterSideTurnStart(CombatSide,IReadOnlyList<Creature>,ICombatState) [P]`<br>`SneakyPower.AfterCardPlayed(PlayerChoiceContext,CardPlay) [P]`<br>`SpeedsterPower.AfterCardDrawn(PlayerChoiceContext,CardModel,Boolean) [P]`<br>`StratagemPower.AfterShuffle(PlayerChoiceContext,Player) [P]`<br>`WraithFormPower.AfterSideTurnStart(CombatSide,IReadOnlyList<Creature>,ICombatState) [P]` |
| `LocalizationPatch` | `LocManager.LoadTable(String) [N]` |
| `MapVoteSkin` | `NMultiplayerVoteContainer.RefreshPlayerVotes(Boolean) [P]` |
| `MerchantRoomCharacterPatch` | `NMerchantRoom._Ready() [P]` |
| `PassiveDosePatch` | `NCreature.OnPowerIncreased(PowerModel,Int32,Boolean) [N]`<br>`NGaseousImpactVfx._Ready() [P]`<br>`NPowerAppliedDebuffVfx._Ready() [P]`<br>`NPowerAppliedVfx._Ready() [P]` |
| `PassiveDoseScope` | `PowerCmd.Apply(PlayerChoiceContext,PowerModel,Creature,Decimal,Creature,CardModel,Boolean) [P]`<br>`PowerCmd.ModifyAmount(PlayerChoiceContext,PowerModel,Decimal,Creature,CardModel,Boolean) [P]` |
| `PoisonApplicationScope` | `PowerCmd.Apply(PlayerChoiceContext,PowerModel,Creature,Decimal,Creature,CardModel,Boolean) [P]`<br>`PowerCmd.ModifyAmount(PlayerChoiceContext,PowerModel,Decimal,Creature,CardModel,Boolean) [P]` |
| `PoisonCardScope` | `DeadlyPoison.OnPlay(PlayerChoiceContext,CardPlay) [N]`<br>`Haze.OnPlay(PlayerChoiceContext,CardPlay) [N]`<br>`Shiv.OnPlay(PlayerChoiceContext,CardPlay) [N]`<br>`Snakebite.OnPlay(PlayerChoiceContext,CardPlay) [N]` |
| `PoisonFlashPatch` | `NPowerFlashVfx._Ready() [P]` |
| `PoisonImpactPatch` | `Haze.SpawnVfx() [N]`<br>`NCreature.OnPowerIncreased(PowerModel,Int32,Boolean) [N]`<br>`NPoisonImpactVfx.Create(Creature) [P]`<br>`NPowerAppliedDebuffVfx._Ready() [P]`<br>`NPowerAppliedVfx._Ready() [P]`<br>`VfxCmd.PlayOnCreatureCenter(Creature,String,Boolean) [P]` |
| `PoisonPowerTriggerKillShowPatch` | `PoisonPower.Trigger() [P]` |
| `PooledCardVisualPatch` | `NCard.OnFreedToPool() [P]` |
| `PowerBadgePatch` | `NPowerAppliedVfx._Ready() [P]` |
| `PowerOpeningPatch` | `Hook.BeforeCardPlayed(ICombatState,CardPlay) [P]`<br>`Hook.BeforeCombatStart(IRunState,ICombatState) [P]`<br>`NCombatRoom.PositionPlayersAndPets(List<NCreature>,Single,Boolean) [P]` |
| `PowerStatusSyncPatch` | `Creature.ApplyPowerInternal(PowerModel) [P]`<br>`Creature.InvokePowerModified(PowerModel,Int32,Boolean) [P]`<br>`Creature.RemovePowerInternal(PowerModel) [P]`<br>`Hook.AfterCombatEnd(IRunState,ICombatState,CombatRoom) [P]`<br>`Hook.AfterCombatVictory(IRunState,ICombatState,CombatRoom) [P]`<br>`Hook.AfterSideTurnEnd(ICombatState,CombatSide,IEnumerable<Creature>) [P]`<br>`Hook.BeforeCombatStart(IRunState,ICombatState) [P]`<br>`NSerpentFormVfx.Create(Creature) [P]` |
| `PrismProcPatch` | `CombatHistory.PowerReceived(ICombatState,PowerModel,Decimal,Creature) [P]`<br>`Hook.AfterBlockGained(ICombatState,Creature,Decimal,ValueProp,CardModel) [P]`<br>`Hook.AfterCardChangedPiles(IRunState,ICombatState,CardModel,PileType,AbstractModel) [P]`<br>`Hook.AfterCardGeneratedForCombat(ICombatState,CardModel,Player) [P]`<br>`Hook.AfterDamageGiven(PlayerChoiceContext,ICombatState,Creature,DamageResult,ValueProp,Creature,CardModel) [P]`<br>`Hook.AfterFlush(ICombatState,Player,PlayerChoiceContext,IReadOnlyCollection<CardModel>,IReadOnlyCollection<CardModel>) [P]`<br>`Hook.AfterModifyingBlockAmount(ICombatState,Decimal,CardModel,CardPlay,IEnumerable<AbstractModel>) [P]`<br>`Hook.AfterModifyingDamageAmount(IRunState,ICombatState,CardModel,IEnumerable<AbstractModel>) [P]`<br>`Hook.AfterModifyingHandDraw(ICombatState,IEnumerable<AbstractModel>) [P]`<br>`Hook.AfterPowerAmountChanged(ICombatState,PlayerChoiceContext,PowerModel,Decimal,Creature,CardModel) [P]`<br>`Hook.BeforeCardPlayed(ICombatState,CardPlay) [P]`<br>`InfiniteBladesPower.BeforeHandDraw(Player,PlayerChoiceContext,ICombatState) [P]`<br>`MasterPlannerPower.AfterCardPlayed(PlayerChoiceContext,CardPlay) [P]`<br>`NostalgiaPower.AfterModifyingCardPlayResultLocation(CardModel,CardLocation) [P]`<br>`PlayerCombatState.GainEnergy(Decimal) [P]`<br>`PowerCmd.Apply(PlayerChoiceContext,PowerModel,Creature,Decimal,Creature,CardModel,Boolean) [P]`<br>`PowerModel.Flash() [N]`<br>`RollingBoulderPower.AfterPlayerTurnStart(PlayerChoiceContext,Player) [P]`<br>`Shiv.OnPlay(PlayerChoiceContext,CardPlay) [N]`<br>`WellLaidPlansPower.ShouldFlush(Player) [P]` |
| `PulseForeground` | `VfxCmd.PlayFullScreenInCombat(String,Creature) [P]` |
| `RelicIconPatch` | `RelicModel.get_BigIcon() [P]`<br>`RelicModel.get_BigIconPath() [N]`<br>`RelicModel.get_Icon() [P]`<br>`RelicModel.get_IconOutline() [P]`<br>`RelicModel.get_PackedIconOutlinePath() [N]`<br>`RelicModel.get_PackedIconPath() [P]`<br>`RelicModel.get_ResolvedBigIconPath() [N]` |
| `RestSiteCharacterFlipPatch` | `NRestSiteCharacter.FlipX() [P]` |
| `RestSiteCharacterPatch` | `NRestSiteCharacter._Ready() [P]` |
| `RestSiteLocalSuccessPatch` | `NRestSiteRoom.AfterSelectingOption(RestSiteOption) [P]` |
| `RestSiteRemoteSuccessPatch` | `NRestSiteRoom.OnAfterPlayerSelectedRestSiteOption(RestSiteOption,Boolean,UInt64) [N]` |
| `ShivFlightPatch` | `NShivThrowVfx.Create(Creature,Creature,Color) [P]` |
| `ShivStrikePatch` | `EnvenomPower.AfterDamageGiven(PlayerChoiceContext,Creature,DamageResult,ValueProp,Creature,CardModel) [P]`<br>`Hook.AfterDamageGiven(PlayerChoiceContext,ICombatState,Creature,DamageResult,ValueProp,Creature,CardModel) [P]`<br>`NShivThrowVfx._Ready() [P]`<br>`SerpentFormPower.AfterCardPlayed(PlayerChoiceContext,CardPlay) [P]`<br>`VfxCmd.PlayOnCreatureCenter(Creature,String,Boolean) [P]` |
| `SilentCardPoolEnergyOutlineColorPatch` | `SilentCardPool.get_EnergyOutlineColor() [P]` |
| `SilentEnergyLabelOutlineColorPatch` | `Silent.get_EnergyLabelOutlineColor() [P]` |
| `SilentThemeColorPatches` | `Silent.get_MapDrawingColor() [P]`<br>`Silent.get_NameColor() [P]`<br>`Silent.get_RemoteTargetingLineColor() [P]` |
| `StrangleCue` | `Creature.RemovePowerInternal(PowerModel) [P]`<br>`Hook.AfterDamageGiven(PlayerChoiceContext,ICombatState,Creature,DamageResult,ValueProp,Creature,CardModel) [P]`<br>`Hook.AfterPowerAmountChanged(ICombatState,PlayerChoiceContext,PowerModel,Decimal,Creature,CardModel) [P]` |
| `TopBarPortraitPatch` | `NTopBarPortrait.Initialize(Player) [P]` |
| `TransitionMaterialPatch` | `NTransition.FadeIn(Single,String,Nullable<CancellationToken>) [P]`<br>`NTransition.FadeOut(Single,String,Nullable<CancellationToken>) [P]` |
| `YummyCookieFlavorPatch` | `RelicModel.get_Flavor() [P]` |

## 3. 当前发行布局

两个宿主都能按主清单的 `extra_pcks` 挂载四个包，参见 [WO-006 的宿主证据](WO-006-dual-branch.md)。RC17 的工坊内容和手装 ZIP 共用一个目录、七个文件。旧四目录可用于回归，但在 Gurio 下会导致选人列表缺项，升级请先移出旧目录。手装包由 `tools/pack_manual_release.py` 生成并回读校验。

## 4. 与第三方 Silent 皮肤共存

WO-007 已用两款管理器的真实源码和 DLL 替换早期的名称猜测。Gurio 读取角色选择和玩家范围，Sts2SkinManager 读取本次启动的选择和独立卡面开关。仅在对应角色归本包显示时应用外观，不改用户保存的全局配置。切出时还原本包拥有的节点、材质和文字，保留其他皮肤正在使用的资源。

两款管理器请任选其一，放在本包之前。Gurio 1.0.19.11 原版在 Beta v0.115.0 有独立的首回合异常。测试边界、外观切换路径和替代选择见 [WO-007 实机复验](WO-007-skin-managers.md)。

## 5. 退出所有权核查

主场景树根的退出信号只连接一次，释放回调幂等。限定释放入口处理 B3/原卡框、骨架/导演/预热模板、皮肤观察器；只清空本模组名称明确的卡面、角色 UI 纹理缓存及飞行卡牌 Shader 引用，不扫其他模组、也不 Dispose 宿主共享纹理。RelicIcon/EnergyOrb 复用角色 UI 缓存；场景字段主要是方法/字段元数据或 StringName；弱引用表不作为常驻强拥有者。真实进战退出时的资源、RID 与工作线程告警必须由独立 QA 的真实 Godot 进程验证，单元测试不是零泄漏的替代证据。
