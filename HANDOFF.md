# Handoff: GeminiSilent `mode 制作的 teamwork 2` → `mode 制作的 teamwork 3`（`v0.9.1` 即刻发布 + 斩杀动画 `v4.2/v4.3` 精修收口 + `v1.0.0` 正式版/创意工坊发布 + 后续动画迭代）

**Project root:** `E:\WorkSpace\GeminiSilent`  
**Checkpointed:** `2026-12-14 17:38 +08:00`  
**Git state:** branch `main`, HEAD `2c8632c` (*Milestone #13 `D-025`*, pushed to public `https://github.com/yuxixi311/GeminiSilent.git`); working tree **dirty** with **27 modified tracked files** (all Layer 3 Gate B `✅ APPROVE` `v0.9.1` hotfix changes + Kill-Show `v4.1` baseline) and **1 untracked directory** `release/` (Steam Workshop staging kit; **WARNING:** `release/steam_workshop/content/` contains built `.pck` binaries up to `111 MB` — exclude `release/steam_workshop/content/` before `git add`!). `git ls-files work/` == `0`.

## Objective and acceptance criteria

User explicitly paused `teamwork 2` (`eed8b375-a0da-4256-83f3-ac0a53bc2f2a`) to split cleanly into **`mode 制作的 teamwork 3`** with four prioritized objectives:

1. **Priority 1 — Immediately Deploy & Publish `v0.9.1` Hotfix Patch (already built & Layer 3 Gate B `✅ APPROVE`)**:
   - Copy already-verified `staging/` `9/9` files 1:1 (SHA-256 verified) to local Steam `D:\SteamLibrary\steamapps\common\Slay the Spire 2\mods\`.
   - Commit the `v0.9.1` changes cleanly to `main` (excluding `release/steam_workshop/content/` heavy binaries and `work/`) and push to `origin/main`.
   - Package `GeminiSilent-v0.9.1-STS2-v0.114.0.zip` and publish a public **GitHub Release `v0.9.1`** (`gh release create`), then **immediately notify the user** with the release link and SHA-256.
   - **HARD HOLD:** Do **NOT** upload to Steam Workshop for `v0.9.1`.
2. **Priority 2 — Kill-Show `v4.2 / v4.3` Maxed-VFX Animation Pipeline & User Sign-Off**:
   - Transcode the 3 **already-generated & visually inspected** `10s 1080p 24fps` Omni 1.2 Flash raw masters (`kill_shiv_v4_2_raw.mp4`, `kill_poison_v4_3_raw.mp4`, `kill_grand_finale_v4_3_raw.mp4`) into piecewise **`1.25×` combat / `1.00×` victory landing** (`1280×720 30fps` `action.ogv` + pixel-locked seamless `loop.ogv` + pitch-preserved `-14 LUFS` `.wav` + updated `hero_splash.png` / `eye_slice.png` from the 3 slender maxed-VFX ending poses).
   - Update `hakimi_killshow_overlay.gd` timing (~`8.0s` action duration) and optionally layer subtle live 60fps Godot ambient drifting fireflies (`流萤`) / prism ripples on the Victory Pose loop; rebuild PCKs, run `5/5` True PCK-Only Godot `4.5.1` smokes, record a **60fps full showcase MP4**, pass Layer 3 `ultimate_auditor` Gate B (`inherit`/`pro`), inspect via `read_file`, and present to the user for sign-off (iterating if the user requests further tweaks).
3. **Priority 3 — Ship `v1.0.0` Official Release (Milestone #14) + Steam Workshop (`AppID 2868840`)**:
   - Once the user approves the Kill-Show animations, deploy `v1.0.0` 1:1 to Steam `mods/`, commit & push `main`, publish **GitHub Release `v1.0.0`**, refresh `release/steam_workshop/` via `prepare_workshop_bundle.ps1`, and — **ONLY upon explicit user go-ahead** — assist/execute Steam Workshop upload via `publish_workshop_draft.ps1 -ConfirmUpload` (`steamcmd +workshop_build_item`, Private Draft `visibility=2` first).
4. **Priority 4 — All Subsequent Animation Updates & Polish**:
   - Handle any follow-up combat Spine/VFX animation polish, Kill-Show iterations, or optional redraw of any of the 11 conservative-zoom cards logged during `v1.1-zero-loss` (`D-025`).

## Current state

**Implemented & Verified**

- **Milestone #13 (`D-025`, Commit `2c8632c`) LIVE on Local Steam `mods/` & Public GitHub Release `v0.9.0-preview`**:
  - Public repo `https://github.com/yuxixi311/GeminiSilent` (`private: false`), release `v0.9.0-preview` (`188.94 MB` ZIP).
  - Full `92/92` active Silent cards (`184/184` lossless PNGs, `v1.1-zero-loss` subject-scale rebalance + native `5:7` vertical `Suppress` & `Wraith Form`), `55` Spine `4.2.43` animations (`110` bones / `96` slots / `16` zero-flip meshes / `23` persistent status auras covering `26` `*_POWER` IDs / `92` mechanism-boundary routes / `2.35s` fullscreen `Grand Finale`), Module C-1 `47/47` UI/co-op 4-hands/5-layer orb/10 relics, Module D `107`-key 6-table zhs localization, Map Marker Totem D, 14 Combat Cut-ins, Starlit Observatory Char Select + red-channel transition, 50/50 Campfire Dual Sleep Poses (`sleep2` purged), and 3/4 Crouching Merchant with twin orbiting stars.
- **`v0.9.1` Live Playtest Hotfix Patch — 100% Built in `staging/` & Layer 3 Gate B `✅ APPROVE`** (`work/qa/audit_v0_9_1_hotfix_gate_b_r01.md`):
  - **Issue #5 (Silent Exclusive Relic Icons):** Patched `RelicModel` `virtual` path getters (`PackedIconPath`, `PackedIconOutlinePath`, `BigIconPath`, `ResolvedBigIconPath`) defeating `.NET 9 RyuJIT` cross-mod inlining after BaseLib's `NRelic.Reload` patch + `LocalContext.NetId.HasValue` Run History guard + `RefreshRelicIconCache()` live toggle + removed null negative-caching (`RelicIconPatch.cs`, `CharacterUiPatch.cs`, `ModEntry.cs`).
  - **Issue #4 (Card Library Top-Left Silent Filter Icon):** Added `CardLibrarySilentFilterPatch` (`NCardLibrary._Ready` Postfix swapping ONLY `%SilentPool/Image` & `Image/Shadow`, never touching `SelectionReticle`, preserving originals for live toggle) + hardened 5 `CharacterModel` getters (`CharacterUiPatch.cs`).
  - **Issue #1 (Combat Hakimi Scale):** Idempotent `CombatVisualScaleMultiplier = 1.16f` (`282.6 px` vs vanilla `284.3 px`, within `0.6%`) via `_gemini_silent_orig_scale` meta (`CreatureVisualsPatch.cs`); `NCreatureVisuals` stays `(1, 1)` so `Bounds`/`VfxSpawnPosition`/`IntentPos` stay intact and `HakimiDirector` auto-scales all 6 VFX layers & 4 clones.
  - **Issue #2 (`Infinite Blades` 3D Orbiting Twin Shivs):** Upgraded `infinite_blades` persistent aura to tilted 3D elliptical waist orbit (`y=-355`, `0%` face occlusion) splitting front (`zone_b_layer`) & behind (`zone_c_layer`) depth passes with cyan/orchid orbital comet trails (`hakimi_cinema_auras.gd`).
  - **Issue #3 (Calibrated Campfire Dual Sleep Poses):** Calibrated Pose #1 to `0.45` at `(-32, 52)` and Pose #3 to `0.46` at `(-30, 64)` matching vanilla `154 px` hitbox & campfire logs, scaling rings/twin stars/Zzz/bubbles/particles proportionally (`hakimi_rest_site_sprite.gd`); RTX 4070 Ti GPU verified (`overall_pass=true`, `0` errors, luma `1.0143×`/`1.0165×`/`1.0145×`).
  - **Issue #6 (Cut-In Expression Label Removed):** Changed `_tag_lbl.text` to `"★ 哈基米"` (`hakimi_cutin_overlay.gd:L157`, zero expression descriptions, zero `✦` tofu risk).
  - **Bonus 1 (`BaseLib 3.4.7` Static Config):** Converted all `17/17` properties in `GeminiSilentConfig.cs` to `public static` + `[ConfigIgnore]` on `Instance` (updated all 12 patch callers).
  - **Bonus 2 (Kill-Show Overkill/Damage/Shiv-Tier Telemetry + `v4.1` Baseline):** `KillShowPatch.cs` computes `FullHitDamage = Blocked + Unblocked + Overkill` (fixing low-HP Poison undercounting since `sts2.dll` `TotalDamage` excludes `OverkillDamage`) and passes `(killShowId, primaryMetric, lethalDamage, overkillDamage, comboDamage)` to `hakimi_killshow_overlay.gd` (currently wired to `v4.1` `6.933s` OGV/WAV).
- **Steam Workshop Staging Kit — 100% Built & Deserialization-Verified (ZERO Upload Performed):**
  - `release/steam_workshop/`: `preview_cover.jpg` (`1280×720`, `250.4 KB < 1 MB`), `mod_image.png` (`512×512`), `gallery/01..06` (`1920×1080`), `workshop_item.vdf` (`appid "2868840"`, `"visibility" "2"` Private Draft, full bilingual BBCode + ZipZipPipe credit + BaseLib Workshop ID `3737335127`), `manifest_template.json` (UTF-8 clean `"extra_pcks"` = 3 PCKs, `"affects_gameplay": false`, live-verified against `sts2.dll` `ModManifest` deserializer), pure-ASCII `prepare_workshop_bundle.ps1`, safe dry-run `publish_workshop_draft.ps1` (requires explicit `-ConfirmUpload`), and `STEAM_WORKSHOP_READY_GUIDE.md`.
- **Kill-Show `v4.2 / v4.3` Maxed-VFX 10s 1080p Raw Masters & Victory Poses — Generated & Visually Inspected:**
  - All 3 ending poses upgraded to sleek 5.8–6.0 head mature teen-idol proportions WITH holographic phantoms (`幻影`) + dense fireflies (`流萤`) + underfoot prism ripples (`足底星芒光波`):
    - Shiv: `C:\Users\13531\.gemini\antigravity\brain\eed8b375-a0da-4256-83f3-ac0a53bc2f2a\kill_shiv_victory_pose_v4_2_vfx_1797237562272.jpg`
    - Poison: `C:\Users\13531\.gemini\antigravity\brain\eed8b375-a0da-4256-83f3-ac0a53bc2f2a\kill_poison_victory_pose_v4_2_vfx_1797238148275.jpg`
    - Grand Finale: `C:\Users\13531\.gemini\antigravity\brain\eed8b375-a0da-4256-83f3-ac0a53bc2f2a\kill_grand_finale_victory_pose_v4_2_vfx_1797238831460.jpg`
  - All 3 `10s 1080p 24fps` + native AAC raw Omni 1.2 Flash videos verified on 10-frame strips (roaming off-center Rule-of-Thirds camera, sleek proportions, visible blurred glowing-eyed dark-smoke enemy visibly shattering/dissolving, full-body phantoms/fireflies/ripples throughout all 10s, ornate ringed galaxy bubbles on Poison, 4-stage combo + clear shattering payoff on Grand Finale, 0 manga text):
    - `work/module_cd/omni_killshows/v4_2/kill_shiv_v4_2_raw.mp4` (`22,852,776 B`, SHA `e8a7b08479da3980`)
    - `work/module_cd/omni_killshows/v4_2/kill_poison_v4_3_raw.mp4` (`21,617,455 B`, SHA `8ec60722fb90894e`)
    - `work/module_cd/omni_killshows/v4_2/kill_grand_finale_v4_3_raw.mp4` (`25,675,135 B`, SHA `7f7eeb03d315c3fa`)

**In progress / unfinished**

- **`v0.9.1` Release Deployment (`Not run`):** 1:1 copy from `staging/` to Steam `mods/`, Git commit & push on `main`, ZIP packaging, and `gh release create v0.9.1`.
- **Kill-Show `v4.2 / v4.3` Transcode, Promotion & Verification (`Not run`):** Piecewise `1.25×` combat / `1.00×` victory transcode to `action.ogv` + pixel-locked `loop.ogv` + `-14 LUFS` `.wav`, promotion to `godot/GeminiSilentIcons/gemini_silent_icons/kill_show/`, `hakimi_killshow_overlay.gd` timing & optional live ambient VFX update, PCK rebuild, `5/5` smokes, 60fps showcase MP4, Layer 3 Gate B, and user sign-off.
- **`v1.0.0` Official Release & Steam Workshop Upload (`Not run`):** Blocked on user sign-off of Kill-Show `v4.3` and explicit user authorization to upload to Steam Workshop.

**Known issues and uncertainties**

- **Untracked heavy binaries inside `release/steam_workshop/content/`:** Holds copied `v0.9.0-preview` binaries (including `111 MB` `GeminiSilentCards.pck`). Do **NOT** `git add release/` blindly — add `release/steam_workshop/content/` to `.gitignore` (or stage only scripts/templates/docs/preview images) before committing `v0.9.1`. Note that `release/steam_workshop/content/` is also stale relative to `v0.9.1` and must be refreshed via `prepare_workshop_bundle.ps1` only when preparing `v1.0.0`.
- **Cross-conversation artifact references:** The 3 `v4.2` Victory Pose JPGs and `empty_godot_pck_only` smoke host live under the previous conversation's artifact folder `C:\Users\13531\.gemini\antigravity\brain\eed8b375-a0da-4256-83f3-ac0a53bc2f2a\` (readable on local disk; copy the 3 Victory Pose JPGs into `work/module_cd/omni_killshows/v4_2/poses/` when running the `v4.3` transcode for self-contained durability).
- **11 conservative-zoom `REDRAW` card candidates (`D-025`):** User has not yet requested redrawing them; keep tracked as optional post-`v1.0.0` polish unless user asks.

## Key files

| Path | Role | Current relevance |
| --- | --- | --- |
| `AGENTS.md` | Project engineering & 3-layer governance constitution (`P-001`–`P-006`) | Mandatory read; defines non-negotiable invariants & protected files |
| `DECISIONS.md` | Durable decision & asset-hash ledger (`D-001`–`D-026`, `P-001`–`P-006`) | Authoritative history of sealed hashes & rejected approaches |
| `PROJECT_STATE.md` | Project milestone snapshot | Keep synced on `v0.9.1` & `v1.0.0` ship |
| `work/qa/audit_v0_9_1_hotfix_gate_b_r01.md` | Layer 3 Gate B `✅ APPROVE` report for `v0.9.1` | Full independent forensic proof clearing `v0.9.1` for immediate deploy |
| `staging/{GeminiSilent,GeminiSilentCards,GeminiSilentIcons,GeminiSilentText}/*` | Built & Gate-B-approved `v0.9.1` 4-Pack output (`9` files) | Ready for immediate 1:1 SHA-256 copy to Steam `mods/` & `v0.9.1` ZIP |
| `src/GeminiSilent.Mod/{GeminiSilentConfig.cs,ModEntry.cs,Patches/*.cs}` | C# Harmony 2.4.2 `.NET 9` mod source (`72/72` verified) | Contains all `v0.9.1` fixes, static BaseLib config & Overkill Kill-Show telemetry |
| `godot/GeminiSilent/gemini_silent/scripts/hakimi_cinema_auras.gd` | 23 persistent status auras (including `v0.9.1` 3D orbiting `infinite_blades`) | Entry point for any future combat aura/animation polish |
| `godot/GeminiSilentIcons/gemini_silent_icons/scripts/{hakimi_rest_site_sprite.gd,hakimi_cutin_overlay.gd,hakimi_killshow_overlay.gd}` | Campfire (`0.45/0.46`), Cut-in (`★ 哈基米`), and Kill-Show overlay scripts | Update `hakimi_killshow_overlay.gd` timing (~`8.0s`) + optional loop fireflies for `v4.3` |
| `work/module_cd/omni_killshows/v4_2/{kill_shiv_v4_2_raw.mp4,kill_poison_v4_3_raw.mp4,kill_grand_finale_v4_3_raw.mp4}` | Visually inspected `10s 1080p` maxed-VFX Omni raw masters | Direct inputs for Priority 2 `v4.3` piecewise transcode |
| `work/module_cd/omni_killshows/v4_1/transcoded/build_v4_1_transcode.py` & `v4_1/showcase_host/{record_v4_1_showcase.gd,run_v4_1_showcase.py}` | Reference `v4.1` piecewise transcode + 60fps showcase recorder | Clone/adapt into `v4_3/` for `1.25×` combat / `1.00×` victory transcode & showcase |
| `release/steam_workshop/{prepare_workshop_bundle.ps1,publish_workshop_draft.ps1,workshop_item.vdf,manifest_template.json,STEAM_WORKSHOP_READY_GUIDE.md}` | Verified Steam Workshop `AppID 2868840` staging kit | Refresh & use ONLY at `v1.0.0` after explicit user approval |
| `tools/build_and_deploy.ps1`, `tools/verify_pck.py`, `tools/art_qc.py` | Official 4-Pack build/deploy pipeline & protected QC gates | **NEVER edit `verify_pck.py`, `art_qc.py`, `skeleton/*`, or `color-and-style-spec.md` §§2–4** |

## Constraints and important implementation details

- **Mandatory `.NET 9` Toolchain Env (EVERY Godot / `dotnet` command):**
  ```powershell
  $env:DOTNET_ROOT="E:\WorkSpace\GeminiSilent\work\tools\dotnet-9"
  $env:DOTNET_ROLL_FORWARD="Major"
  $env:PATH="$env:DOTNET_ROOT;$env:PATH"
  ```
  - Godot `4.5.1` Console: `E:\WorkSpace\GeminiSilent\work\tools\godot-4.5.1\Godot_v4.5.1-stable_mono_win64\Godot_v4.5.1-stable_mono_win64_console.exe`
  - Python venv: `E:\WorkSpace\GeminiSilent\work\ComfyUI\.venv\Scripts\python.exe`
  - FFmpeg: `C:\Users\13531\AppData\Local\Microsoft\WinGet\Packages\Gyan.FFmpeg_Microsoft.Winget.Source_8wekyb3d8bbwe\ffmpeg-9.1-full_build\bin\ffmpeg.exe`
  - Steam `mods/`: `D:\SteamLibrary\steamapps\common\Slay the Spire 2\mods\`
  - GitHub CLI: `gh 2.97.0` logged in as `yuxixi311` (`repo` scope); Steam account `yuxixi31` at `e:/steam`.
- **Hard Governance & Quality Rules (`AGENTS.md`, `P-001`–`P-006`, `D-009`):**
  - `"affects_gameplay": false`; 100% free non-commercial fan mod crediting **ZipZipPipe（胖次狐）** + non-Google / non-Mega Crit disclaimer; ZERO plagiarism of `ClaudeFool` or Mega Crit assets/code; NEVER commit `work/`, `staging/`, `release/steam_workshop/content/`, or files > 50 MiB.
  - **Three-Layer Governance:** Fresh conversation should define/spawn fresh subagents as needed; **NEVER downgrade Layer 3 `ultimate_auditor` below `inherit`/`pro`**; Coordinator MUST personally `read_file` inspect visual outputs before showing user.
  - **API Budget Rule (`D-009`):** Paid `GEMINI_API_KEY` is **STRICTLY DISABLED** for static images/cards (use built-in `image-generator` max 2 concurrent + pure Pillow Lanczos, `0%` RealESRGAN). ONLY the 3 Kill-Show videos have explicit authorization for `gemini-omni-1.2-flash` (`v1beta`, never print `GEMINI_API_KEY`).
  - **Godot 4 Shader / Runtime Invariants:** NEVER multiply `* COLOR` in `canvas_item` `fragment()` — always pass `varying vec4 v_modulate; void vertex() { v_modulate = COLOR; }` and multiply `* v_modulate`; always guard cross-frame nodes with `is_instance_valid()`; zero negative `z_index`; zero `draw_rect(`; zero GLSL `TIME` in frame-rate-independent VFX (use `u_time`).
  - **Windows PowerShell 5.1 & Font Traps:** Keep `.ps1` scripts pure ASCII (load UTF-8 JSON via `[System.IO.File]::ReadAllText(..., UTF8Encoding($false))`); Windows `msyhbd.ttc` lacks `✦` (`U+2726`) and renders tofu `[]` — use vector star polygons or `★` (`U+2605`).

## Decisions and rejected approaches

- **`.NET 9 RyuJIT` cross-mod inlining vs BaseLib (`DECISIONS.md` `D-026`):** Patching non-virtual `RelicModel.get_Icon/IconOutline/BigIcon` alone gets bypassed when BaseLib patches `NRelic.Reload()`. Always patch the `virtual` path getters (`PackedIconPath`, `PackedIconOutlinePath`, `BigIconPath`, `ResolvedBigIconPath`).
- **`BaseLib 3.4.7` `SimpleModConfig` (`D-026`):** Non-static config properties are silently ignored by BaseLib UI. Keep all 17 properties `public static` with `[ConfigIgnore]` on `Instance`.
- **`sts2.dll` `DamageResult.TotalDamage` excludes `OverkillDamage` (`D-026`):** Using `TotalDamage` directly undercounts lethal Poison on low-HP enemies; always compute `FullHitDamage = Blocked + Unblocked + Overkill`.
- **Kill-Show `v4.2 / v4.3` visual direction (`D-026`):** Rejected solid horned/armored enemies (unowned monsters), GoPro dead-center locked camera on Hakimi, squashed high-top-down chibi proportions, plain soap bubbles, and static endings. Standardized on blurred glowing-eyed dark-smoke mist enemy, roaming Rule-of-Thirds camera, 5.8–6.0 head slender teen-idol proportions, ornate galaxy bubbles, 4-stage Grand Finale combo with clear shattering payoff, and full-body phantoms (`幻影`) + fireflies (`流萤`) + underfoot ripples (`足底星芒光波`) throughout both combat and ending pose.
- **Abandoned `sleep2` campfire pose (`D-025`):** Permanently deleted including `.godot/imported/*sleep2*` orphans; never reintroduce.

## Evidence: commands and results

| Command / check | Result | Scope or caveat |
| --- | --- | --- |
| `dotnet build src/GeminiSilent.Mod/GeminiSilent.Mod.csproj -c Release` | Passed (`0W / 0E`) | `staging/GeminiSilent/GeminiSilent.dll` `86,528 B`, SHA-256 `73c10d4d8258c1aaece0a6615141bced678d130dafd4f85d89edbb333f7f3145` |
| `work/module_cd/VerifyWave2Harmony/bin/Release/net9.0/VerifyWave2Harmony.exe` | Passed (`72 / 72`) | Includes all 5 `PROOF_V091_*` live Harmony proofs against `sts2.dll v0.114.0` |
| `python tools/verify_pck.py staging` | Passed (`4 / 4 OK`) | `GeminiSilent.pck` (`f20bc30af7c1589b`, `22,358,708 B`), `GeminiSilentCards.pck` (`74495a7dd76683eb`, `111,133,828 B`), `GeminiSilentIcons.pck` (`3c41c1e9fae10cc2`, `71,222,248 B`, `184` files, `0` `sleep2`), `GeminiSilentText.pck` (`21f38070657e5ea9`, `15,428 B`) |
| `5 / 5` True PCK-Only Godot `4.5.1` Smokes (`smoke_module_c2_wave2_pck`, `smoke_module_cd_wave1_pck`, `smoke_cards_batch07_92cards`, `smoke_b2_55anims_pck`, `smoke_b3_full_rollout_pck`) | Passed (`5 / 5 EXIT=0`) | Run against isolated PCK hosts (`work/qa/pck_only_spine_host` & `.../scratch/empty_godot_pck_only`) |
| `work/module_cd/c2_qa/live_gpu_proof_host/run_live_gpu_proof.py` (RTX 4070 Ti Vulkan) | Passed (`overall_pass=true`) | Campfire `0.45/0.46` + Merchant live shader proof (`0` errors, luma `1.0143×`/`1.0165×`/`1.0145×`, `pck_sha256` exact match) |
| Layer 3 Gate B `work/qa/audit_v0_9_1_hotfix_gate_b_r01.md` | Passed (`✅ APPROVE`) | `7/7` delta checkpoints pass; `0` edits to protected skeleton/QC/spec files |
| `git ls-files work/` | Passed (`0` files) | Zero `work/` assets tracked in Git |
| `v0.9.1` 1:1 copy to Steam `mods/` + Git commit/push + `gh release create v0.9.1` | **Not run** | Immediate Step 1 in `teamwork 3` |
| Kill-Show `v4.2 / v4.3` piecewise transcode + PCK promotion + 60fps showcase + Gate B | **Not run** | Immediate Step 2 (parallel with Step 1) in `teamwork 3` |
| `v1.0.0` Release & Steam Workshop `AppID 2868840` upload | **Not run** | Blocked on user approval of Kill-Show `v4.3` + explicit upload command |

## Recommended next steps

1. **Reconcile Repo & Immediately Ship `v0.9.1` (Priority 1 — ALREADY GATE-B-APPROVED):**
   - Inspect `git status` and `staging/` SHA-256 hashes against the Evidence table above.
   - Add `release/steam_workshop/content/` to `.gitignore` (or keep `release/` staged cleanly without `content/*.pck` / `*.dll`), then copy `staging/` `9/9` files 1:1 to `D:\SteamLibrary\steamapps\common\Slay the Spire 2\mods\` and verify `9/9` SHA-256 parity.
   - Commit the `v0.9.1` fixes cleanly on `main` and `git push origin main`.
   - Build `GeminiSilent-v0.9.1-STS2-v0.114.0.zip` (same 4-folder layout as `v0.9.0-preview`), publish public **GitHub Release `v0.9.1`** (`gh release create v0.9.1 ...`), and **immediately reply/notify the user** with the live `v0.9.1` link, changelog of all 6 live playtest fixes + BaseLib config fix, and ZIP SHA-256 (ZERO Steam Workshop upload!).
2. **Transcode, Promote & Showcase Kill-Show `v4.2 / v4.3` (Priority 2 — Dual-Track):**
   - Copy the 3 `v4.2` Victory Pose JPGs into `work/module_cd/omni_killshows/v4_2/poses/` for durability.
   - Clone/adapt `work/module_cd/omni_killshows/v4_1/transcoded/build_v4_1_transcode.py` → `v4_3/build_v4_3_transcode.py` to transcode `kill_shiv_v4_2_raw.mp4`, `kill_poison_v4_3_raw.mp4`, and `kill_grand_finale_v4_3_raw.mp4` (`10s 24fps` → piecewise **`1.25×` combat / `1.00×` victory landing**, `1280×720 30fps` `action.ogv` + pixel-locked seamless `loop.ogv` + pitch-preserved `-14 LUFS` `.wav` + refreshed `hero_splash.png` / `eye_slice.png`).
   - Promote outputs into `godot/GeminiSilentIcons/gemini_silent_icons/kill_show/{kill_shiv,kill_poison,kill_grand_finale}/`, update `hakimi_killshow_overlay.gd` action timing (~`8.0s`) + optional live 60fps ambient fireflies/prism ripples on the Victory Pose loop, rebuild PCKs (with `DOTNET_ROOT` set!), run `tools/verify_pck.py staging` (`4/4 OK`) + all `5/5` True PCK-Only smokes (`EXIT=0`).
   - Record a fresh **60fps Kill-Show `v4.3` showcase MP4** (adapting `work/module_cd/omni_killshows/v4_1/showcase_host/run_v4_1_showcase.py`), inspect keyframe strips via `read_file`, run Layer 3 `ultimate_auditor` (`inherit`/`pro`) Gate B, and present the showcase to the user for sign-off.
3. **Ship `v1.0.0` (Milestone #14) & Steam Workshop Upload (Priority 3):**
   - After user approves Kill-Show `v4.3`, deploy `v1.0.0` 1:1 to Steam `mods/`, commit & push `main`, publish **GitHub Release `v1.0.0`**, refresh `release/steam_workshop/` with `prepare_workshop_bundle.ps1` (including updated `gallery/04_killshow_v4_trio.jpg`), verify `workshop_item.vdf`, and **only after user explicitly authorizes** execute `publish_workshop_draft.ps1 -ConfirmUpload`.
4. **Subsequent Animation Iterations (Priority 4):**
   - Continue any post-`v1.0.0` combat Spine/VFX or Kill-Show polish requested by the user under the same 3-layer governance & `P-005`/`P-006` constitution.

## Completion check

- **`v0.9.1` Done:** Steam `mods/` `9/9` SHA-256 match `staging/` + `origin/main` pushed (`git ls-files work/` == `0`, zero >50 MiB blobs) + public GitHub Release `v0.9.1` live + user notified.
- **Kill-Show `v4.3` Done:** `4/4` `verify_pck.py OK`, `5/5` True PCK-Only Godot `4.5.1` smokes `EXIT=0`, `72/72` Harmony PASS, 60fps showcase MP4 visually verified by Coordinator & Layer 3 `ultimate_auditor` Gate B `✅ APPROVE`, and user explicitly approves.
- **`v1.0.0` Done:** Steam `mods/` `9/9` SHA-256 1:1 + GitHub Release `v1.0.0` + `PROJECT_STATE.md` / `DECISIONS.md` synced + Steam Workshop `AppID 2868840` uploaded only upon explicit user sign-off.
