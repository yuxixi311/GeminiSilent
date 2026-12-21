# v1.0.9 · 安装、更新内容与验证

[工坊订阅](https://steamcommunity.com/sharedfiles/filedetails/?id=3856169758) · [完整发布包](https://github.com/yuxixi311/GeminiSilent/releases/tag/v1.0.9) · [报告问题](https://github.com/yuxixi311/GeminiSilent/issues)

## 本版更新清单

1. **全 87 段动画零抽帧表情与轮廓对齐**：新增 [unified_face.py](../tools/spine_builder/unified_face.py) 将全套 87 段动画统一为 System 1 连续微骨骼面部（闭眼/闭唇 `sy=0.05` 桥接与 `10–18ms` 虹膜渐变遮蔽），对齐 83 段返待机动作的 58 个非臂/非脸骨骼通道与规范裙摆基线至 `idle_loop t=0`（0 处轮廓跳变），同步优化 `hakimi_skel_data.tres`（`default_mix=0.14`）与 `hakimi_director.gd`（`0.24s` 返待机混合 + 平滑眼动归零）。
2. **自然随动去僵硬、全 74 动作右肘封口与腿色校准**：解锁 15 段动作僵硬发束（全部达 `16/16` 活发链）、47 段颈头 `32%/74%` `+20ms` 滞后随动、手腕/匕首随动与轻肩部缓冲，柔化 `card_backflip` 空中直线段；扩展 [attack_fit.py](../tools/spine_builder/attack_fit.py) `seal_guard_elbows()` 覆盖全部 74 套护臂动作（0 新增翻转三角形），并统一 `hakimi_flex.png` / `hakimi_lunge.png` 双腿肤色与 `.ctex` 导入。
3. **多人联机队友静默同步显示**：将 BaseLib 联机配置项升级为默认开启的 `ReplaceTeammateSilent = true`（保留 `[ConfigIgnore]` 兼容属性 `LocalPlayerOnly` 并补齐 `GEMINISILENT-REPLACE_TEAMMATE_SILENT` 双语词条），老版本订阅者升级即自动生效；为联机队友同步挂载 `HakimiDirector`（边缘光、出牌分镜、状态光环与多人站位间距，远程强制关闭全屏大招 `fullscreen_finisher=false`），补齐 3–4 人营火 `NRestSiteCharacter.FlipX` 右侧镜像，并保持左侧 Cut-In 弹窗与全屏演出严格限定本地静默玩家。
4. **正常战斗阵亡与建筑师结局死亡动画修复**：根治 `NGameOverScreen.MoveCreaturesToDifferentLayerAndDisableUi` 调用 `Node.Reparent()` 触发 `hakimi_death_visual.gd._exit_tree()` 误销毁子节点并还原不透明材质的问题；`_exit_tree()` 改为仅在 `is_queued_for_deletion()` 时清理，补齐 `_enter_tree()`、`NOTIFICATION_PREDELETE` 与 `PROCESS_MODE_ALWAYS`；`DeathVisualPatch.cs` 新增 `MoveCreaturesPrefix` 精确映射（免疫多人 `Silent2` 重命名）、`IsHealthyDeathVisual` 健康校验、`clear_active_powers` 清理与读档已阵亡兜底，同时保持复活 `restore_for_revive()` 完整还原。

## 安装排查

先确认启用了 BaseLib，且本地只装了一份 GeminiSilent。发布版初始化日志输出 `Initialized cleanly (v1.0.9, affects_gameplay=false).`。避免混用不同版本的 DLL 和 PCK。

## 验证范围

- `python tools/spine_builder/build_attack_poses.py godot/GeminiSilent/gemini_silent/skeleton/hakimi.spine-json --check`：100% 确定性重建零差异。
- `python -m unittest discover -s tests/StatusEffects -v`：35 / 35 全项通过（含新增联机队友同步与跨层 Reparent 死亡动画回归用例）。
- `.NET 9 Release` `GeminiSilent.dll`：0 Warning / 0 Error；`tests/DamageImpact` 53 / 53、`tests/SettingsUi` 68 / 68、`tests/IntentNumbers` 418 / 418 全部通过。
- Godot 4.5.1 + Spine Vulkan 实机渲染验证：全 87 动画身体与 16 关键动作帧复核、3.2× 右肘封口全检、60fps 对比录屏 0 尖刺，以及普通战斗阵亡（t=0.15s Reparent）、建筑师结局击杀（t=0.70s Reparent）与复活还原实机通过。
- 构建打包复用已验真的 `v1.0.8` `GeminiSilentCards.pck`、`GeminiSilentText.pck` 与 `mod_image.png`，基于 `v1.0.8` 原始包增量重封 `GeminiSilent.pck`（更新 `.spjson`/`.spine-json`、`hakimi_skel_data.tres`、`hakimi_director.gd`、双腿 `.ctex`）与 `GeminiSilentIcons.pck`（仅替换 `hakimi_death_visual.gd`，100% 保留其余 195 项含全部音视频媒体），通过 `tools/verify_pck.py` 全 4 包 PCK v3 校验与 4-PCK 联合冒烟。
- [下载校验值](https://github.com/yuxixi311/GeminiSilent/releases/download/v1.0.9/SHA256SUMS.txt)。如需回退，请停用订阅或移出手装副本后安装 [v1.0.8 完整包](https://github.com/yuxixi311/GeminiSilent/releases/tag/v1.0.8)。
