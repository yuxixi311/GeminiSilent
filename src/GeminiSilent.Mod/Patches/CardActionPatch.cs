using System;
using System.Collections.Generic;
using System.Linq;
using System.Runtime.CompilerServices;
using System.Text;
using System.Threading;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Combat;
using MegaCrit.Sts2.Core.Commands;
using MegaCrit.Sts2.Core.Commands.Builders;
using MegaCrit.Sts2.Core.Multiplayer.Game;
using MegaCrit.Sts2.Core.Runs;
using MegaCrit.Sts2.Core.Context;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.Entities.Players;
using MegaCrit.Sts2.Core.Hooks;
using MegaCrit.Sts2.Core.GameActions.Multiplayer;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.CardPools;
using MegaCrit.Sts2.Core.Models.Cards;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Nodes.Combat;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using MegaCrit.Sts2.Core.Nodes.Vfx;

namespace GeminiSilent.Patches;

/// <summary>
/// 零玩法侵入的全量 92 张静默卡牌视觉演出 Hook（"affects_gameplay": false，Module B-1 / B-2 / B-3）：
/// - 仅在本地静默猎手打出 SilentCardPool 卡牌或衍生小刀（Shiv）时，通过只读 Postfix 规范化 cardKey
///   （优先 card.Id.Entry，兜底 CLR 类型名 snake_case）并安全采集单体目标与全场上可命中敌人的世界坐标，
///   调用 HakimiDirector.trigger_card_action_ex(cardKey, targetPositions, allEnemyPositions)（向下兼容 trigger_card_action）；
/// - 非静默/无色/诅咒/状态卡自动跳过或由 Director 安全返回 false，保持原版 Attack/Cast 演出不受干扰；
/// - 严守 EnableMod &amp;&amp; EnableSkeleton &amp;&amp; EnableCardDirector &amp;&amp; LocalPlayerOnly 联机隔离、try/catch 与
///   GodotObject.IsInstanceValid 铁律，绝不触碰任何数值、费用、效果、抽牌或随机数。
/// </summary>
[HarmonyPatch]
public static class CardActionPatch
{
    // Hold only presentation data. The game still owns the card, damage and victory sequence.
    // Target nodes may already be gone once a multi-target attack resolves.
    private sealed record FinaleCue(CombatId? Combat, Node Director, string Key,
        Godot.Collections.Array Targets, Godot.Collections.Array Enemies)
    {
        public readonly HashSet<DamageResult> Hits = new(ReferenceEqualityComparer.Instance);
        public readonly List<NDamageNumVfx> Numbers = new();
    }

    private static readonly ConditionalWeakTable<CardPlay, FinaleCue> Finales = new();

    // The picker darkens the battlefield. Start the flourish once the host
    // has resolved the selection, including an optional skip. Weak keys let
    // cancelled plays disappear without holding a scene, card or GUI open.
    private sealed record PickCue(CombatId? Combat, ulong DirectorId, string Key);
    private static readonly ConditionalWeakTable<CardPlay, PickCue> Picks = new();

    // The kill tracker releases the exact play on turn change, interruption or combat reset.
    private static FinaleCue? ActiveFinale()
    {
        var play = KillShowPatch.ResolvingFinale;
        return play != null && Finales.TryGetValue(play, out var cue)
            && CombatManager.Instance.IsCurrentLiveCombat(cue.Combat) ? cue : null;
    }

    // A card can be cancelled before AfterCardPlayed, and teammates may
    // overlap. Bind the pose to one play and its native attack, never a timer.
    private sealed record AttackCue(CombatId? Combat, Node Director,
        Godot.Collections.Array? Targets = null, Godot.Collections.Array? Enemies = null, string? ThrowKey = null)
    {
        public int Beat;
        public CardPlay? ContactPlay;
        public long ContactSerial;
        public int LastContact;
        public string? SkyKey;
        public long SkySerial;
        public Dictionary<Creature, int>? Contacts;
        public HashSet<DamageResult>? SeenDamage;
        public HashSet<CardModel>? Generated;
    }

    private static readonly ConditionalWeakTable<CardPlay, AttackCue> AttackCues = new();
    private static readonly AsyncLocal<AttackCue?> Swing = new();

    // The original async command captures its own scope across awaits.
    // Nested attacks must not consume a stroke belonging to the caller.
    [HarmonyPatch(typeof(AttackCommand), nameof(AttackCommand.Execute))]
    [HarmonyPrefix]
    private static void EnterAttack(AttackCommand __instance, out AttackCue? __state)
    {
        __state = Swing.Value;
        try
        {
            if (__state != null) Swing.Value = null;
            if (__instance.CardPlay is not { } play
                || !AttackCues.TryGetValue(play, out var cue)
                || cue.SkyKey is "blade_of_ink" or "fan_of_knives" or "memento_mori" or "cloak_and_dagger" or "up_my_sleeve"
                or "hidden_daggers" or "storm_of_steel"
                || !ReferenceEquals(__instance.ModelSource, play.Card)
                || !ReferenceEquals(__instance.Attacker, play.Player.Creature)
                || (cue.SkyKey is not ("dagger_spray" or "flick_flack" or "echoing_slash")
                    && cue.ThrowKey != "ricochet" && !ReferenceEquals(__instance.SingleTarget, play.Target))) return;
            Swing.Value = cue;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Native attack retained: {ex.Message}");
        }
    }

    [HarmonyPatch(typeof(AttackCommand), nameof(AttackCommand.Execute))]
    [HarmonyFinalizer]
    private static void LeaveAttack(AttackCue? __state)
    {
        if (!ReferenceEquals(Swing.Value, __state)) Swing.Value = __state;
    }

    private static string ToSnakeCase(string name)
    {
        if (string.IsNullOrEmpty(name)) return string.Empty;

        var sb = new StringBuilder(name.Length + 8);
        for (int i = 0; i < name.Length; i++)
        {
            char c = name[i];
            if (char.IsUpper(c))
            {
                if (i > 0 && name[i - 1] != '_' &&
                    (char.IsLower(name[i - 1]) || (i + 1 < name.Length && char.IsLower(name[i + 1]))))
                {
                    sb.Append('_');
                }
                sb.Append(char.ToLowerInvariant(c));
            }
            else
            {
                sb.Append(c);
            }
        }
        return sb.ToString();
    }

    private static bool IsSilentOrShivCard(CardModel card, string? idEntry)
    {
        try
        {
            if (card.VisualCardPool is SilentCardPool) return true;
        }
        catch
        {
            // Fall through to ID / CLR class checks
        }

        if (!string.IsNullOrEmpty(idEntry) && idEntry.Equals("SHIV", StringComparison.OrdinalIgnoreCase))
        {
            return true;
        }

        return card.GetType().Name.Equals("Shiv", StringComparison.OrdinalIgnoreCase);
    }

    private static string? ResolveCardKey(CardPlay cardPlay)
    {
        var card = cardPlay.Card;
        if (card == null) return null;

        string? entry = null;
        try
        {
            entry = card.Id?.Entry;
        }
        catch
        {
            // Fallback to CLR card class name below
        }

        // Only the verified regular pool opts into secondary visual routes. Preserve
        // the actual card, target and resolution; never claim a modded look-alike.
        if (card is Shockwave) return "shockwave";
        if (card.GetType().Assembly == typeof(Shockwave).Assembly && entry is (
                "ALCHEMIZE" or "ANOINTED" or "AUTOMATION" or "BEACON_OF_HOPE" or "BELIEVE_IN_YOU"
                or "BOLAS" or "CALAMITY" or "COORDINATE" or "DARK_SHACKLES" or "DISCOVERY"
                or "DRAMATIC_ENTRANCE" or "ENTROPY" or "EQUILIBRIUM" or "ETERNAL_ARMOR" or "FASTEN"
                or "FINESSE" or "FLASH_OF_STEEL" or "HAND_OF_GREED" or "IMPATIENCE" or "JACK_OF_ALL_TRADES"
                or "MASTER_OF_STRATEGY" or "MAYHEM" or "MIND_BLAST" or "NOSTALGIA" or "PANACHE"
                or "PANIC_BUTTON" or "PREP_TIME" or "PROWESS" or "PURITY" or "RALLY"
                or "ROLLING_BOULDER" or "SCRAWL" or "SECRET_TECHNIQUE" or "SECRET_WEAPON" or "STRATAGEM"
                or "THE_BOMB" or "THINKING_AHEAD" or "ULTIMATE_DEFEND" or "ULTIMATE_STRIKE"))
            return entry.ToLowerInvariant();
        // The remaining 26 share the voyage. Keep this list disjoint so an opt-in
        // cannot silently lose its own scene when the two lookups are reordered.
        if (card.GetType().Assembly == typeof(Shockwave).Assembly && entry is (
                "BEAT_DOWN" or "CATASTROPHE" or "FISTICUFFS" or "GANG_UP" or "GOLD_AXE"
                or "HIDDEN_GEM" or "HUDDLE_UP" or "INTERCEPT" or "JACKPOT" or "KNOCKDOWN"
                or "LIFT" or "MIMIC" or "MY_SHINIES" or "OMNISLICE" or "PRODUCTION"
                or "PROLONG" or "REND" or "RESTLESSNESS" or "SALVO" or "SEEKER_STRIKE"
                or "SPLASH" or "TAG_TEAM" or "THE_BALL" or "THE_GAMBIT" or "THRUMMING_HATCHET" or "VOLLEY"))
            return "neutral_voyage";
        if (!IsSilentOrShivCard(card, entry)) return null;

        if (!string.IsNullOrWhiteSpace(entry))
        {
            return entry.Trim().ToLowerInvariant();
        }

        string snake = ToSnakeCase(card.GetType().Name);
        return string.IsNullOrEmpty(snake) ? null : snake;
    }

    private static bool TryGetCreatureVfxPosition(NCombatRoom combatRoom, Creature? targetCreature, out Vector2 pos)
    {
        pos = Vector2.Zero;
        if (targetCreature == null) return false;
        try
        {
            var node = combatRoom.GetCreatureNode(targetCreature);
            if (node == null || !GodotObject.IsInstanceValid(node)) return false;

            try
            {
                var visuals = node.Visuals;
                if (visuals != null
                    && GodotObject.IsInstanceValid(visuals)
                    && visuals.VfxSpawnPosition != null
                    && GodotObject.IsInstanceValid(visuals.VfxSpawnPosition))
                {
                    pos = node.VfxSpawnPosition;
                    return true;
                }
            }
            catch
            {
                // Fall back to GlobalPosition below
            }

            pos = node.GlobalPosition;
            return true;
        }
        catch
        {
            return false;
        }
    }

    [HarmonyPatch(typeof(Hook), nameof(Hook.BeforeCardPlayed))]
    [HarmonyPostfix]
    public static void BeforeCardPlayedPostfix(CardPlay cardPlay)
    {
        try
        {
            if (!GeminiSilentConfig.EnableMod || !GeminiSilentConfig.EnableSkeleton || !GeminiSilentConfig.EnableCardDirector) return;
            if (cardPlay?.Player == null || cardPlay.Card == null) return;
            if (cardPlay.Player.Character is not Silent) return;
            if (GeminiSilentConfig.LocalPlayerOnly && !LocalContext.IsMe(cardPlay.Player)) return;

            string? cardKey = ResolveCardKey(cardPlay);
            if (cardKey == null) return;

            var combatRoom = NCombatRoom.Instance;
            if (combatRoom == null || !GodotObject.IsInstanceValid(combatRoom)) return;

            var creature = cardPlay.Player.Creature;
            if (creature == null) return;

            var director = CreatureVisualsPatch.PrepareCardDirector(combatRoom.GetCreatureNode(creature));
            if (director == null) return;

            if (cardKey is "secret_weapon" or "secret_technique" or "discovery" or "purity" or "thinking_ahead")
            {
                Picks.AddOrUpdate(cardPlay, new PickCue(CombatManager.Instance.CurrentCombatId,
                    director.GetInstanceId(), cardKey));
                return;
            }

            var targetPositions = new Godot.Collections.Array();
            var target = cardPlay.Target;
            var targetPos = Vector2.Zero;
            bool hasTarget = target != null && TryGetCreatureVfxPosition(combatRoom, target, out targetPos);
            if (cardKey is "beacon_of_hope" or "believe_in_you" or "coordinate" or "rally")
            {
                // These cues point only to live player seats. Never substitute the caster,
                // an enemy, or a fixed screen lane when an ally has left the battle.
                if (creature.CombatState is ICombatState party)
                {
                    bool wholeParty = cardKey is "beacon_of_hope" or "rally";
                    foreach (var ally in party.PlayerCreatures)
                    {
                        if (ReferenceEquals(ally, creature) || !ally.IsAlive || !ally.IsPlayer
                            || (!wholeParty && !ReferenceEquals(ally, target))) continue;
                        var seat = combatRoom.GetCreatureNode(ally);
                        if (seat == null || !GodotObject.IsInstanceValid(seat) || !seat.IsInsideTree()
                            || seat.IsQueuedForDeletion() || !ReferenceEquals(seat.Entity, ally)) continue;
                        // NCreature's floor anchor, not VfxSpawnPosition (which can be at the face).
                        if (seat.GlobalPosition.IsFinite()) targetPositions.Add(seat.GlobalPosition);
                    }
                }
            }
            else if (cardKey is "dark_shackles" or "bolas" or "flash_of_steel" or "hand_of_greed" or "mind_blast" or "ultimate_strike")
            {
                if (hasTarget && target is { IsEnemy: true, IsAlive: true } && targetPos.IsFinite())
                    targetPositions.Add(targetPos);
            }
            else if (hasTarget) targetPositions.Add(targetPos);

            var allEnemyPositions = new Godot.Collections.Array();
            try
            {
                IReadOnlyList<Creature>? hittableEnemies = null;
                if (creature.CombatState is CombatState cs)
                {
                    hittableEnemies = cs.HittableEnemies;
                }
                else if (creature.CombatState is ICombatState ics)
                {
                    hittableEnemies = ics.HittableEnemies;
                }

                if (hittableEnemies != null)
                {
                    foreach (var enemy in hittableEnemies)
                    {
                        if (enemy == null || !enemy.IsAlive) continue;
                        // Same synchronous snapshot. Do not look up the selected enemy twice.
                        if (hasTarget && ReferenceEquals(target, enemy))
                            allEnemyPositions.Add(targetPos);
                        else if (TryGetCreatureVfxPosition(combatRoom, enemy, out var enemyPos))
                            allEnemyPositions.Add(enemyPos);
                    }
                }
            }
            catch (Exception ex)
            {
                GD.PushWarning($"[{ModEntry.ModId}] Safe enemy position collection skipped: {ex.Message}");
            }

            if (cardPlay.Card is GrandFinale && GeminiSilentConfig.EnableKillShow
                && CreatureVisualsPatch.IsLocalSilentOwner(cardPlay.Player)
                && ResourceLoader.Exists(KillShowPatch.OverlayScriptPath))
            {
                Finales.AddOrUpdate(cardPlay, new FinaleCue(CombatManager.Instance.CurrentCombatId,
                    director, cardKey, targetPositions, allEnemyPositions));
                return;
            }

            if (cardPlay.Card is Skewer && director.HasMethod("trigger_skewer_beat"))
            {
                AttackCues.AddOrUpdate(cardPlay, new AttackCue(CombatManager.Instance.CurrentCombatId,
                    director, targetPositions, allEnemyPositions));
                return;
            }

            // Only Grand Finale and Skewer above need the managed arrays later.
            // GDScript takes its own native references during Call. Never Clear shared arrays.
            using var localTargets = targetPositions;
            using var localEnemies = allEnemyPositions;
            if (cardPlay.Card is Shiv && director.Get("_spine_sprite").AsGodotObject() is Node sprite
                && GodotObject.IsInstanceValid(sprite))
            {
                sprite.SetMeta("hakimi_shiv_flight", false);
                sprite.SetMeta("hakimi_shiv_single", cardPlay.Card.TargetType != TargetType.AllEnemies);
            }
            if (cardKey == "backflip")
                SetStarCapacity(director, cardPlay);

            // Cards in play are no longer in hand. Take a snapshot before later
            // draws or discards can change the width of this one cut.
            if (cardKey == "precise_cut" && director.HasMethod("trigger_precise_cut"))
            {
                director.Call("trigger_precise_cut", targetPositions, allEnemyPositions,
                    PileType.Hand.GetPile(cardPlay.Player).Cards.Count);
                return;
            }
            // Use the captured spend. Never run X-value modifiers a second time for visuals.
            if (cardPlay.Card is Malaise malaise && director.HasMethod("trigger_malaise_cast"))
            {
                int tension = malaise.EnergyCost.CapturedXValue + (malaise.IsUpgraded ? 1 : 0);
                director.Call("trigger_malaise_cast", targetPositions, allEnemyPositions, tension);
                return;
            }
            PlayAction(director, cardKey, targetPositions, allEnemyPositions);
            if (cardKey is "blade_of_ink" or "fan_of_knives" or "memento_mori" or "cloak_and_dagger" or "up_my_sleeve"
                or "hidden_daggers" or "storm_of_steel" or "calculated_gamble" or "expertise"
                && GeminiSilentConfig.EnableExtendedCombatVfx && director.HasMethod("ink_serial"))
            {
                var serial = director.Call("ink_serial", cardKey).AsInt64();
                if (serial > 0)
                    AttackCues.AddOrUpdate(cardPlay, new AttackCue(CombatManager.Instance.CurrentCombatId,
                        director) { SkyKey = cardKey, SkySerial = serial });
                return;
            }
            if (cardKey is "dagger_spray" or "flick_flack" or "leading_strike" or "echoing_slash" or "finisher"
                && GeminiSilentConfig.EnableExtendedCombatVfx && director.HasMethod("sky_serial"))
            {
                var serial = director.Call("sky_serial", cardKey).AsInt64();
                if (serial > 0)
                    AttackCues.AddOrUpdate(cardPlay, new AttackCue(CombatManager.Instance.CurrentCombatId,
                        director) { SkyKey = cardKey, SkySerial = serial });
                return;
            }
            if (cardKey is "flechettes" or "ricochet" && director.HasMethod("repeat_throw"))
            {
                var cue = new AttackCue(CombatManager.Instance.CurrentCombatId,
                    director, ThrowKey: cardKey);
                AttackCues.AddOrUpdate(cardPlay, cue);
                if (GeminiSilentConfig.EnableExtendedCombatVfx && director.HasMethod("throw_contact"))
                {
                    cue.ContactSerial = director.Call("throw_contact", cardKey, 0, 0, Vector2.Zero).AsInt64();
                    if (cue.ContactSerial > 0) cue.ContactPlay = cardPlay;
                }
            }
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Safe card action trigger skipped: {ex.Message}");
        }
    }

    // The two star backs appear before draw resolution. Bound them by the
    // space and cards available at play time, without attributing other draws.
    private static void SetStarCapacity(Node director, CardPlay play)
    {
        try
        {
            if (director.Get("_spine_sprite").AsGodotObject() is not Node sprite
                || !GodotObject.IsInstanceValid(sprite)) return;
            var player = play.Player;
            int space = CardPile.MaxCardsInHand - PileType.Hand.GetPile(player).Cards.Count;
            int pool = PileType.Draw.GetPile(player).Cards.Count + PileType.Discard.GetPile(player).Cards.Count;
            // Do not dispatch ShouldDraw for a preview. Its implementations
            // can flash a relic or power and notify other mods.
            bool blocked = player.Creature.CombatState?.CurrentSide == player.Creature.Side
                && player.Relics.Any(relic => relic is MegaCrit.Sts2.Core.Models.Relics.Fiddle);
            int capacity = blocked || player.Creature.GetPower<MegaCrit.Sts2.Core.Models.Powers.NoDrawPower>() is { Amount: > 0 }
                ? 0 : Math.Clamp(Math.Min(space, pool), 0, 2);
            sprite.SetMeta("hakimi_star_capacity", capacity);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Backflip star capacity skipped: {ex.Message}");
        }
    }

    private static void PlayAction(Node director, string key, Godot.Collections.Array targets,
        Godot.Collections.Array enemies)
    {
        using Variant card = key;
        if (director.HasMethod("trigger_card_action_ex"))
        {
            using Variant selected = targets;
            using Variant all = enemies;
            director.Call("trigger_card_action_ex", card, selected, all);
        }
        else
            director.Call("trigger_card_action", card);
    }

    private static void FinishPick(CardPlay play)
    {
        if (!Picks.TryGetValue(play, out var pick)) return;
        Picks.Remove(play);
        try
        {
            if (!GeminiSilentConfig.EnableMod || !GeminiSilentConfig.EnableSkeleton ||
                !GeminiSilentConfig.EnableCardDirector || !CombatManager.Instance.IsCurrentLiveCombat(pick.Combat))
                return;
            var director = CreatureVisualsPatch.TryFindLocalSilentDirector(play.Player.Creature);
            if (director == null || !director.IsInsideTree() || director.GetInstanceId() != pick.DirectorId) return;

            // Selection skills never target an opponent. Supply no hit positions.
            using var targets = new Godot.Collections.Array();
            using var enemies = new Godot.Collections.Array();
            PlayAction(director, pick.Key, targets, enemies);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Search card visual skipped: {ex.Message}");
        }
    }

    // OnPlay has finished here. Decide before post-play effects can deal unrelated damage.
    // A kill alone is insufficient: the game may keep the fight alive (phases, other enemies).
    [HarmonyPatch(typeof(Hook), nameof(Hook.AfterCardPlayed))]
    [HarmonyPrefix]
    public static void ResolveFinalePrefix(CardPlay cardPlay)
    {
        if (cardPlay != null)
        {
            AttackCues.Remove(cardPlay);
            FinishPick(cardPlay);
        }
        if (cardPlay == null || !ReferenceEquals(cardPlay, KillShowPatch.ResolvingFinale)) return;
        try
        {
            var cue = ActiveFinale();
            Finales.Remove(cardPlay);
            // Clear partial kills even when the player disabled the card director.
            if (KillShowPatch.HasPendingFinale)
            {
                if (GeminiSilentConfig.EnableKillShow && CombatManager.Instance.IsOverOrEnding)
                    return; // Only AfterCombatVictory is allowed to launch the actual finisher.
                KillShowPatch.ClearPending();
            }

            // Ordinary hits keep their original number, tween, RNG consumption and lifetime.
            if (cue != null)
            {
                foreach (var number in cue.Numbers)
                    if (GodotObject.IsInstanceValid(number) && !number.IsQueuedForDeletion())
                        number.Visible = true;
            }

            if (cue == null || !GeminiSilentConfig.EnableMod || !GeminiSilentConfig.EnableSkeleton ||
                !GeminiSilentConfig.EnableCardDirector || !GodotObject.IsInstanceValid(cue.Director) ||
                !ReferenceEquals(cue.Director, CreatureVisualsPatch.TryFindLocalSilentDirector(cardPlay.Player.Creature)))
                return;

            PlayAction(cue.Director, cue.Key, cue.Targets, cue.Enemies);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Deferred card action skipped: {ex.Message}");
        }
    }

    // Null is the game's existing "no intro" path. Omit only the optional 1.625 s
    // visual windup for single-player. Never skip OnPlay, the attack, or win checks.
    [HarmonyPatch(typeof(NGrandFinaleVfx), nameof(NGrandFinaleVfx.Create), new[] { typeof(Creature) })]
    [HarmonyPrefix]
    public static bool BeginSingleplayerFinalePrefix(Creature creature, ref NGrandFinaleVfx? __result)
    {
        try
        {
            if (ActiveFinale() == null || !ReferenceEquals(KillShowPatch.ResolvingFinale?.Player.Creature, creature)
                || RunManager.Instance.NetService?.Type != NetGameType.Singleplayer) return true;
            __result = null;
            return false;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Default card timing retained: {ex.Message}");
            return true;
        }
    }

    // Resolve only a confirmed hit in this exact local AttackCommand scope.
    // Skip previews, nested damage, redirection, old plays and detached views.
    // Neither the second pass of Echoing Slash nor a Shiv entering the hand
    // is a native Attack animation. Observe just the originating OnPlay task.
    private static readonly AsyncLocal<CardPlay?> SkySource = new();

    [HarmonyPrefix, HarmonyPatch(typeof(EchoingSlash), "OnPlay")]
    private static void BeginEcho(CardPlay cardPlay, out CardPlay? __state)
    {
        __state = SkySource.Value;
        SkySource.Value = cardPlay;
    }

    [HarmonyFinalizer, HarmonyPatch(typeof(EchoingSlash), "OnPlay")]
    private static void EndEcho(CardPlay? __state) => SkySource.Value = __state;

    [HarmonyPrefix, HarmonyPatch(typeof(LeadingStrike), "OnPlay")]
    private static void BeginLead(CardPlay cardPlay, out CardPlay? __state) => BeginEcho(cardPlay, out __state);

    [HarmonyFinalizer, HarmonyPatch(typeof(LeadingStrike), "OnPlay")]
    private static void EndLead(CardPlay? __state) => SkySource.Value = __state;

    [HarmonyPrefix, HarmonyPatch(typeof(MementoMori), "OnPlay")]
    private static void BeginMementoMori(CardPlay cardPlay, out CardPlay? __state) => BeginEcho(cardPlay, out __state);

    [HarmonyFinalizer, HarmonyPatch(typeof(MementoMori), "OnPlay")]
    private static void EndMementoMori(CardPlay? __state) => EndEcho(__state);

    [HarmonyPrefix, HarmonyPatch(typeof(CloakAndDagger), "OnPlay")]
    private static void BeginCloak(CardPlay cardPlay, out CardPlay? __state) => BeginEcho(cardPlay, out __state);

    [HarmonyFinalizer, HarmonyPatch(typeof(CloakAndDagger), "OnPlay")]
    private static void EndCloak(CardPlay? __state) => EndEcho(__state);

    [HarmonyPrefix, HarmonyPatch(typeof(UpMySleeve), "OnPlay")]
    private static void BeginSleeve(CardPlay cardPlay, out CardPlay? __state) => BeginEcho(cardPlay, out __state);

    [HarmonyFinalizer, HarmonyPatch(typeof(UpMySleeve), "OnPlay")]
    private static void EndSleeve(CardPlay? __state) => EndEcho(__state);

    [HarmonyPrefix, HarmonyPatch(typeof(BladeOfInk), "OnPlay")]
    private static void BeginBladeOfInk(CardPlay cardPlay, out CardPlay? __state) => BeginEcho(cardPlay, out __state);

    [HarmonyFinalizer, HarmonyPatch(typeof(BladeOfInk), "OnPlay")]
    private static void EndBladeOfInk(CardPlay? __state) => EndEcho(__state);

    [HarmonyPrefix, HarmonyPatch(typeof(FanOfKnives), "OnPlay")]
    private static void BeginFanOfKnives(CardPlay cardPlay, out CardPlay? __state) => BeginEcho(cardPlay, out __state);

    [HarmonyFinalizer, HarmonyPatch(typeof(FanOfKnives), "OnPlay")]
    private static void EndFanOfKnives(CardPlay? __state) => EndEcho(__state);

    [HarmonyPrefix, HarmonyPatch(typeof(HiddenDaggers), "OnPlay")]
    private static void BeginHiddenDaggers(CardPlay cardPlay, out CardPlay? __state) => BeginEcho(cardPlay, out __state);

    [HarmonyFinalizer, HarmonyPatch(typeof(HiddenDaggers), "OnPlay")]
    private static void EndHiddenDaggers(CardPlay? __state) => EndEcho(__state);

    [HarmonyPrefix, HarmonyPatch(typeof(StormOfSteel), "OnPlay")]
    private static void BeginStormOfSteel(CardPlay cardPlay, out CardPlay? __state) => BeginEcho(cardPlay, out __state);

    [HarmonyFinalizer, HarmonyPatch(typeof(StormOfSteel), "OnPlay")]
    private static void EndStormOfSteel(CardPlay? __state) => EndEcho(__state);

    // OnPlay receives a fresh branching context. The requested count is
    // only a ceiling. A successful entry into hand is the only release.
    private sealed record DealScope(CardPlay Play, AttackCue Cue, PlayerChoiceContext Context, int Limit)
    {
        public int Seen;
        public bool Claimed;
    }
    private static readonly AsyncLocal<DealScope?> PendingDeal = new();
    private static readonly AsyncLocal<DealScope?> DrawingDeal = new();

    [HarmonyPrefix, HarmonyPatch(typeof(CalculatedGamble), "OnPlay")]
    private static void EnterWager(CardPlay cardPlay, PlayerChoiceContext choiceContext, out DealScope? __state)
    {
        __state = PendingDeal.Value;
        PendingDeal.Value = null;
        try
        {
            if (!AttackCues.TryGetValue(cardPlay, out var cue) ||
                cue.SkyKey is not ("calculated_gamble" or "expertise") ||
                !ReferenceEquals(cardPlay.Card.Owner, cardPlay.Player) ||
                !ReferenceEquals(choiceContext.LastInvolvedModel, cardPlay.Card)) return;
            int limit = cardPlay.Card is CalculatedGamble
                ? PileType.Hand.GetPile(cardPlay.Player).Cards.Count : CardPile.MaxCardsInHand;
            if (limit > 0) PendingDeal.Value = new(cardPlay, cue, choiceContext, limit);
        }
        catch (Exception) { /* No estimate on failure. */ }
    }
    [HarmonyFinalizer, HarmonyPatch(typeof(CalculatedGamble), "OnPlay")]
    private static void LeaveWager(DealScope? __state) => PendingDeal.Value = __state;

    [HarmonyPrefix, HarmonyPatch(typeof(Expertise), "OnPlay")]
    private static void EnterLedger(CardPlay cardPlay, PlayerChoiceContext choiceContext, out DealScope? __state)
        => EnterWager(cardPlay, choiceContext, out __state);
    [HarmonyFinalizer, HarmonyPatch(typeof(Expertise), "OnPlay")]
    private static void LeaveLedger(DealScope? __state) => PendingDeal.Value = __state;

    // Mask every nested draw. An unrelated discard passive cannot claim
    // the parent's request, even if it draws for the same player.
    [HarmonyPrefix, HarmonyPatch(typeof(CardPileCmd), nameof(CardPileCmd.Draw),
        typeof(PlayerChoiceContext), typeof(decimal), typeof(Player), typeof(bool))]
    private static void StartDeal(PlayerChoiceContext choiceContext, decimal count, Player player,
        bool fromHandDraw, out DealScope? __state)
    {
        __state = DrawingDeal.Value;
        if (__state != null) DrawingDeal.Value = null;
        try
        {
            if (fromHandDraw || count <= 0 || PendingDeal.Value is not { Claimed: false } d ||
                !ReferenceEquals(d.Context, choiceContext) || !ReferenceEquals(d.Play.Player, player) ||
                !ReferenceEquals(choiceContext.LastInvolvedModel, d.Play.Card) ||
                (d.Play.Card is CalculatedGamble && count != d.Limit)) return;
            d.Claimed = true;
            DrawingDeal.Value = d;
        }
        catch (Exception) { /* Preserve the native command. */ }
    }
    [HarmonyFinalizer, HarmonyPatch(typeof(CardPileCmd), nameof(CardPileCmd.Draw),
        typeof(PlayerChoiceContext), typeof(decimal), typeof(Player), typeof(bool))]
    private static void EndDeal(DealScope? __state)
    {
        if (!ReferenceEquals(DrawingDeal.Value, __state)) DrawingDeal.Value = __state;
    }

    [HarmonyPrefix, HarmonyPatch(typeof(Hook), nameof(Hook.AfterCardDrawn))]
    private static void DealArrived(ICombatState combatState, PlayerChoiceContext choiceContext,
        CardModel card, bool fromHandDraw)
    {
        try
        {
            if (fromHandDraw || DrawingDeal.Value is not { } d || d.Seen >= d.Limit ||
                !ReferenceEquals(PendingDeal.Value, d) || !ReferenceEquals(choiceContext, d.Context) ||
                !ReferenceEquals(choiceContext.LastInvolvedModel, d.Play.Card) ||
                !ReferenceEquals(card.Owner, d.Play.Player) || card.Pile?.Type != PileType.Hand ||
                d.Cue.SkyKey is not { } key || !ReferenceEquals(LiveSky(d.Play, key, combatState), d.Cue) ||
                d.Cue.Director.Call("ink_serial", key).AsInt64() != d.Cue.SkySerial) return;
            d.Cue.Director.Call("ink_gift", key, d.Cue.SkySerial, ++d.Seen);
            if (System.Environment.GetEnvironmentVariable("GS_READABILITY_TRACE") == "1")
                Godot.GD.Print($"[Deal] {key} accepted {d.Seen}");
        }
        catch (Exception) { /* Missing or expired canvas: no card. */ }
    }

    private static AttackCue? LiveSky(CardPlay play, string key, ICombatState state)
    {
        if (!AttackCues.TryGetValue(play, out var cue) || cue.SkyKey != key ||
            !ReferenceEquals(play.Player.Creature.CombatState, state) ||
            !CombatManager.Instance.IsCurrentLiveCombat(cue.Combat) ||
            !GeminiSilentConfig.EnableMod || !GeminiSilentConfig.EnableSkeleton ||
            !GeminiSilentConfig.EnableCardDirector || !GeminiSilentConfig.EnableExtendedCombatVfx ||
            !CreatureVisualsPatch.IsEligibleLocalSilent(play.Player.Creature) || !GodotObject.IsInstanceValid(cue.Director) ||
            !cue.Director.IsInsideTree() ||
            !ReferenceEquals(cue.Director, CreatureVisualsPatch.TryFindLocalSilentDirector(play.Player.Creature))) return null;
        return cue;
    }

    [HarmonyPrefix, HarmonyPatch(typeof(Hook), nameof(Hook.AfterCardGeneratedForCombat))]
    private static void SkyShiv(ICombatState combatState, CardModel? card, Player? creator)
    {
        try
        {
            if (card is not Shiv || SkySource.Value is not { } play || creator == null ||
                !ReferenceEquals(play.Player, creator) || !ReferenceEquals(creator, card.Owner) ||
                card.Pile?.Type != PileType.Hand) return;
            var key = play.Card switch
            {
                LeadingStrike => "leading_strike",
                CloakAndDagger => "cloak_and_dagger",
                UpMySleeve => "up_my_sleeve",
                BladeOfInk => "blade_of_ink",
                FanOfKnives => "fan_of_knives",
                HiddenDaggers => "hidden_daggers",
                StormOfSteel => "storm_of_steel",
                _ => null
            };
            if (key == null || LiveSky(play, key, combatState) is not { } cue ||
                !(cue.Generated ??= new(ReferenceEqualityComparer.Instance)).Add(card)) return;
            if (key == "leading_strike") cue.Director.Call("sky_shiv", cue.SkySerial, cue.Generated.Count);
            else cue.Director.Call("ink_gift", key, cue.SkySerial, cue.Generated.Count);
        }
        catch (Exception ex) { GD.PushWarning($"[{ModEntry.ModId}] Shiv cue skipped: {ex.Message}"); }
    }

    private static void EchoContact(CardPlay play, ICombatState state, Creature? target, DamageResult? result)
    {
        if (target?.IsEnemy != true || result == null || !ReferenceEquals(target, result.Receiver) ||
            !ReferenceEquals(target, result.OriginalTarget) || !ReferenceEquals(target.CombatState, state) ||
            LiveSky(play, "echoing_slash", state) is not { } cue) return;
        if (!(cue.SeenDamage ??= new(ReferenceEqualityComparer.Instance)).Add(result)) return;
        var hits = cue.Contacts ??= new(ReferenceEqualityComparer.Instance);
        hits.TryGetValue(target, out int pass);
        hits[target] = pass + 1;
        if (pass <= cue.LastContact || NCombatRoom.Instance is not { } room) return;
        cue.LastContact = pass;
        using var points = new Godot.Collections.Array();
        foreach (var foe in state.HittableEnemies)
            if (foe.IsAlive && TryGetCreatureVfxPosition(room, foe, out var pos)) points.Add(pos);
        if (!target.IsAlive && TryGetCreatureVfxPosition(room, target, out var last)) points.Add(last);
        if (points.Count > 0) cue.Director.Call("sky_echo", cue.SkySerial, pass, points);
    }

    [HarmonyPatch(typeof(Hook), nameof(Hook.AfterDamageGiven))]
    [HarmonyPrefix]
    private static void ThrowContact(ICombatState combatState, Creature? target, DamageResult? results,
        Creature? dealer, CardModel? cardSource)
    {
        try
        {
            // The game chooses the lowest-HP target itself. Never predict ties,
            // or substitute the first enemy when the played card has no target.
            if (cardSource is MementoMori && SkySource.Value is { } owner &&
                ReferenceEquals(owner.Card, cardSource) && ReferenceEquals(dealer, owner.Player.Creature) &&
                target?.IsEnemy == true && ReferenceEquals(target.CombatState, combatState) &&
                results != null && ReferenceEquals(target, results.Receiver) &&
                ReferenceEquals(target, results.OriginalTarget) &&
                LiveSky(owner, "memento_mori", combatState) is { LastContact: 0 } contact &&
                NCombatRoom.Instance is { } battle && TryGetCreatureVfxPosition(battle, target, out var at))
            {
                contact.LastContact = 1;
                contact.Director.Call("ink_mark", contact.SkySerial, at);
            }
            if (cardSource is EchoingSlash && SkySource.Value is { } echo &&
                ReferenceEquals(echo.Card, cardSource) && ReferenceEquals(dealer, echo.Player.Creature))
                EchoContact(echo, combatState, target, results);
            if (Swing.Value is not { ThrowKey: { } key, ContactPlay: { } play, Beat: > 0 } cue ||
                cue.Beat <= cue.LastContact || !ReferenceEquals(cardSource, play.Card) ||
                !ReferenceEquals(dealer, play.Player.Creature) || !ReferenceEquals(dealer?.CombatState, combatState) ||
                !AttackCues.TryGetValue(play, out var current) || !ReferenceEquals(current, cue) ||
                !CombatManager.Instance.IsCurrentLiveCombat(cue.Combat) ||
                !GeminiSilentConfig.EnableMod || !GeminiSilentConfig.EnableSkeleton ||
                !GeminiSilentConfig.EnableCardDirector || !GeminiSilentConfig.EnableExtendedCombatVfx ||
                !CreatureVisualsPatch.IsLocalSilentOwner(play.Player) ||
                target?.IsEnemy != true || !ReferenceEquals(target.CombatState, combatState) ||
                results == null || !ReferenceEquals(target, results.Receiver) || !ReferenceEquals(target, results.OriginalTarget) ||
                (key == "flechettes" && !ReferenceEquals(target, play.Target)) ||
                (!target.IsAlive && !results.WasTargetKilled)) return;
            var room = NCombatRoom.Instance;
            if (room == null || !GodotObject.IsInstanceValid(room) ||
                !GodotObject.IsInstanceValid(cue.Director) || !cue.Director.IsInsideTree() ||
                !ReferenceEquals(cue.Director, CreatureVisualsPatch.TryFindLocalSilentDirector(play.Player.Creature))) return;
            var node = room.GetCreatureNode(target);
            if (node == null || !GodotObject.IsInstanceValid(node) || !node.IsInsideTree() ||
                node.IsQueuedForDeletion() || !ReferenceEquals(node.Entity, target)) return;
            var point = node.VfxSpawnPosition;
            if (!point.IsFinite()) return;
            cue.LastContact = cue.Beat;
            if (cue.Director.Call("throw_contact", key, cue.ContactSerial, cue.Beat, point).AsInt64() != 0)
                PoisonImpactPatch.Log("throw_contact", key,
                    FormattableString.Invariant($"beat={cue.Beat} x={point.X:F1} y={point.Y:F1}"));
        }
        catch (Exception ex) { PoisonImpactPatch.Fail(ex); }
    }

    // Tag only the result objects the game already computed for this play. No second
    // damage preview or damage modification. The floating number precedes AfterDamageGiven.
    [HarmonyPatch(typeof(CreatureCmd), "GetDamageResults")]
    [HarmonyPostfix]
    public static void IdentifyFinaleHitsPostfix(CardModel? cardSource, DamagePreviewTiming timing,
        DamageResults __result)
    {
        if (cardSource is not GrandFinale || timing != DamagePreviewTiming.None ||
            !ReferenceEquals(cardSource, KillShowPatch.ResolvingFinale?.Card)) return;
        try
        {
            var cue = ActiveFinale();
            if (cue != null)
                foreach (var hit in __result.AllResults()) cue.Hits.Add(hit);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Could not identify card hit: {ex.Message}");
        }
    }

    [HarmonyPatch(typeof(NDamageNumVfx), nameof(NDamageNumVfx.Create),
        new[] { typeof(Creature), typeof(DamageResult) })]
    [HarmonyPostfix]
    public static void HoldFinaleNumberPostfix(DamageResult result, NDamageNumVfx? __result)
    {
        RicochetNumber.Observe(result, __result);
        if (KillShowPatch.ResolvingFinale == null || __result == null) return;
        try
        {
            var cue = ActiveFinale();
            if (cue == null || !cue.Hits.Remove(result) || !GodotObject.IsInstanceValid(__result)
                || !__result.Visible) return;
            cue.Numbers.Add(__result);
            __result.Visible = false;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Original damage number retained: {ex.Message}");
        }
    }

    // Multiplayer retains the native timing and spotlight. Suppress the duplicate effects.
    [HarmonyPatch(typeof(NGrandFinaleVfx), nameof(NGrandFinaleVfx._Ready))]
    [HarmonyPrefix]
    public static void PrepareFinalePrefix(NGrandFinaleVfx __instance)
    {
        try
        {
            if (ActiveFinale() == null) return;
            foreach (var name in new[] { "_anticipationParticles", "_slashParticles", "_endParticles" })
            {
                if (__instance.Get(name).AsGodotObject() is CanvasItem particles)
                    particles.Visible = false;
            }
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Native windup retained: {ex.Message}");
        }
    }

    [HarmonyPatch(typeof(NGrandFinaleImpactVfx), nameof(NGrandFinaleImpactVfx._Ready))]
    [HarmonyPrefix]
    public static void PrepareFinaleImpactPrefix(NGrandFinaleImpactVfx __instance)
    {
        try
        {
            if (ActiveFinale() != null) __instance.Visible = false;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Native impact retained: {ex.Message}");
        }
    }

    /// <summary>
    /// 防止 STS2 在打出卡牌后紧随其后的通用 "Attack"/"Cast" 触发器在 0.30s 窗口内立刻覆盖专属 card_&lt;id&gt; 动作；
    /// 绝不拦截 "Hit" / "Die" / "Idle" 等受击与战败状态，100% 纯视觉。
    /// </summary>
    [HarmonyPatch(typeof(NCreature), nameof(NCreature.SetAnimationTrigger))]
    [HarmonyPrefix]
    public static bool SetAnimationTriggerPrefix(NCreature __instance, string trigger)
    {
        try
        {
            if (!GeminiSilentConfig.EnableMod || !GeminiSilentConfig.EnableSkeleton || !GeminiSilentConfig.EnableCardDirector) return true;
            if (string.IsNullOrEmpty(trigger)) return true;

            bool isGenericCardAnim = trigger.Equals("Attack", StringComparison.OrdinalIgnoreCase)
                                  || trigger.Equals("Cast", StringComparison.OrdinalIgnoreCase);
            bool isPower = trigger.Equals("PowerUp", StringComparison.OrdinalIgnoreCase);
            bool isShiv = trigger.Equals("Shiv", StringComparison.OrdinalIgnoreCase);
            if (!isGenericCardAnim && !isPower && !isShiv) return true;

            var director = CreatureVisualsPatch.TryFindDirector(__instance);
            if (director == null) return true;

            // The native trigger follows our card cue. Leave a disabled, missing,
            // interrupted or failed custom route to the skeleton's native fallback.
            if (isShiv)
                return !director.HasMethod("is_shiv_pose_locked") ||
                       !director.Call("is_shiv_pose_locked").AsBool();

            // The game maps PowerUp to the generic cast on these two cards.
            // Never silence other powers or a fallback after a failed route.
            if (isPower)
                return !director.HasMethod("is_power_pose_locked") ||
                       !director.Call("is_power_pose_locked").AsBool();

            // The native Attack trigger occurs about 1.6 s into this card, beyond the usual lock.
            if (trigger.Equals("Attack", StringComparison.OrdinalIgnoreCase)
                && ReferenceEquals(director, ActiveFinale()?.Director)) return false;

            if (trigger.Equals("Attack", StringComparison.OrdinalIgnoreCase)
                && Swing.Value is { } swing && ReferenceEquals(swing.Director, director)
                && CombatManager.Instance.IsCurrentLiveCombat(swing.Combat))
            {
                // The opening was cued by the card hook. Each subsequent
                // native Attack belongs to this exact play, even beyond 300ms.
                if (swing.SkyKey is { } sky)
                    return !director.Call("sky_attack", sky, swing.SkySerial, swing.Beat++).AsBool();
                if (swing.ThrowKey is { } key)
                    return !director.Call("repeat_throw", key, swing.Beat++).AsBool();
                if (swing.Targets == null || swing.Enemies == null) return true;
                return !director.Call("trigger_skewer_beat", swing.Beat++, swing.Targets, swing.Enemies).AsBool();
            }

            bool locked = director.Call("is_card_action_locked").AsBool();
            return !locked;
        }
        catch
        {
            return true;
        }
    }
}
