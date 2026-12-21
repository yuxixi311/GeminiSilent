# v1.0.8 · 热修复安装与验证

[工坊订阅](https://steamcommunity.com/sharedfiles/filedetails/?id=3856169758) · [完整发布包](https://github.com/yuxixi311/GeminiSilent/releases/tag/v1.0.8) · [报告问题](https://github.com/yuxixi311/GeminiSilent/issues)

## 本版修复清单

1. **补齐近身挥刀光效**：为 `card_light_strike`、`card_heavy_predator`、`card_combo_skewer`、`card_combo_return`、`card_combo_drive` 补回刀刃拖影、新月主斩、速度线、冲击环与星芒五层斩击特效，并在专属演出接手时避开重复挥砍（`_using_dedicated_cut()`）。
2. **全 21 套动作大腿与膝盖全局修复**：重构 [attack_projection.py](../tools/spine_builder/attack_projection.py) 共享连续腿网格（`turn9_lead` / `turn9_support` 及同步 `turn10_lunge`），消除 `v=0.175~0.280` 纵向 6.7× 压缩悬崖、大腿异常增粗与膝盖-小腿中线偏折，补齐后膝柔和髌骨支撑，收敛 `turn4_quad` 弯膝幅度并重新校准 [attack_sock.py](../tools/spine_builder/attack_sock.py) 袜口贴合。
3. **脸型净修与发梢封口**：对 `hakimi.png` 中 `head_face_base` 右下脸颊内嵌划痕与 `hair_bangs_front` 抠图碎点/白块/平切发梢进行像素级清理并重导无损 `.ctex`，复归原版星形发卡 `hairpin_star_l` 消除右上发际断层。
4. **回归原版分层微骨骼待机表情与实时眼动追踪**：待机恢复 `head_face_base` + `face_micro_base`（非空槽位维持 `hakimi_director.gd` 实时光标眼动追踪）与微调后的粉金异色竖瞳、招牌小虎牙微扬及三段式自然眨眼。

## 安装排查

先确认启用了 BaseLib，且本地只装了一份 GeminiSilent。发布版初始化日志输出 `Initialized cleanly (v1.0.8, affects_gameplay=false).`。避免混用不同版本的 DLL 和 PCK。

## 验证范围

- `python tools/spine_builder/build_attack_poses.py godot/GeminiSilent/gemini_silent/skeleton/hakimi.spine-json --check`：`19 combat clips checked`（100% 确定性重建一致）。
- `python tests/StatusEffects/test_status_effects.py`：33 / 33 全项通过。
- 连续弯膝角度（`0°~115°` 含 `scaleY=1.25`）网格三角形防翻转扫描：`turn9_lead=0` / `turn9_support=0` / `turn10_lunge=0` / `turn13_lunge=0`。
- Godot 4.5.1 + Spine Vulkan 实机渲染验证：33 组多状态腿部/膝盖对照、8× 右脸颊与发际像素净修核验、5 类战斗↔待机表情混合过渡逐帧核查（`glitches=0`）。
- 构建打包复用已验真的 `v1.0.7` `GeminiSilentCards.pck`、`GeminiSilentIcons.pck`、`GeminiSilentText.pck`（保留图标包内未跟踪媒体），仅增量更新 `GeminiSilent.pck`（`.spjson`/`.spine-json`、`hakimi.png` `.ctex`、`hakimi_director.gd`）并重新编译 `.NET 9 Release` `GeminiSilent.dll`（0 Warning / 0 Error），通过 `tools/verify_pck.py` 全 4 包 PCK v3 校验。
- [下载校验值](https://github.com/yuxixi311/GeminiSilent/releases/download/v1.0.8/SHA256SUMS.txt)。如需回退，请停用订阅或移出手装副本后安装 [v1.0.7 完整包](https://github.com/yuxixi311/GeminiSilent/releases/tag/v1.0.7)。
