# WO-005 · 宿主与皮肤兼容评估

**结论：现装 v0.115.0 的补丁目标均可按当前签名解析；v0.111.1 与两款实际皮肤管理器未作真机认证。** 这不是启动安装版游戏、载入原生多人会话或发布验收。工程无版本硬锁，无额外模组依赖，未改包结构。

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

## 3. extra_pcks 分版本发布判断

现装 DLL：`ModManifest.hasPck` 明确映射 `has_pck`，`ModManifest.extraPcks` 的 `JsonPropertyNameAttribute` 为 `extra_pcks`。解码调用链：`ModManager.HasValidExtraFileNames` 引用 `extraPcks`；`ModManager.TryLoadMod` 引用 `hasPck`、`LoadResourcePack` 与 `LoadExtraPcks`；`LoadExtraPcks` 引用 `extraPcks` 并调用 `LoadResourcePack`。这是 **0.115.0 确实识别并尝试载入附加包**的证据，不保证任何不合规文件名或缺失资源能载入。

未获得合法独立的 0.111.1 DLL/宿主样本。不能把“旧宿主可能不识别该字段”说成事实，也不能用同一 DLL 的两个测试模式冒充双版本。建议轨 4 在隔离测试台用准确旧版本先跑相同挂点与装载器审计，再用可分发测试资源验证各资源路径确实可解析；若确证老版忽略附加包，另行评估合并资源包的向后兼容发行方案、冲突路径与包体增量。若不能验证，发布说明写清实测版本/未验证版本，不为推断擅改清单或强加最低版本。本单不打包、不安装、不发行。

## 4. 与第三方 Silent 皮肤共存

1. **无管理器/无显式其他选择**：空路径、原版 `res://animations/characters/silent/` 与自家 `res://gemini_silent/` 可按原流程替换。任何其他非空资源路径先行退让；相似前缀不能冒充自家路径。
2. **其他皮肤已接管**：现场资源证据优先，即使管理器仍报 vanilla 也不覆盖外部资源。仅扫描已加载、按名称匹配的管理器程序集；只读公开、明确指向 Silent 的选择字段/无参属性，或按 Silent 键读取已选择的角色映射；支持静态成员与公开 Instance 上的同类成员。不在扫描中装载管理器包、不改其配置、不订阅其 UI、不按单纯已安装推断接管。无法识别/字段异常时不猜，仍以现场骨架路径保护。
3. **切回原版/哈基米**：读取当前选择，绝不缓存上次选中值。制作泳道在前置与挂导演前均检查守护；Spine 提供失效信号时 deferred 重评（即使最初已经退让亦监听）。只撤下自家导演/关联显示和自己仍持有的外观状态，不改外部资源。同场实际替换资源及新角色 Ready 可触发回切。**未承诺**拦截任意管理器的私有 UI，或管理器仅修改不公开的内部选项且不触发任何资源变更时立即同步。
4. **证据区分**：20 项单测使用真实生产入口/守护、受控 Godot 替身与动态生成的命名管理器程序集；包含 null/原版/本模组/外部四类路径、明确显式选择、仅安装不接管、改选回切、多人其他角色键隔离、故障后续类可继续和根退出幂等。本机未取得两款指定管理器的真实 API 样本或 0.111.1 独立环境，不能据此宣称与任意第三方 UI、双版宿主或真实联机全部联调。未知 API 仍靠资源路径保护。

## 5. 退出所有权核查

主场景树根的退出信号只连接一次，释放回调幂等。限定释放入口处理 B3/原卡框、骨架/导演/预热模板、皮肤观察器；只清空本模组名称明确的卡面、角色 UI 纹理缓存及飞行卡牌 Shader 引用，不扫其他模组、也不 Dispose 宿主共享纹理。RelicIcon/EnergyOrb 复用角色 UI 缓存；场景字段主要是方法/字段元数据或 StringName；弱引用表不作为常驻强拥有者。真实进战退出时的资源、RID 与工作线程告警必须由独立 QA 的真实 Godot 进程验证，单元测试不是零泄漏的替代证据。
