using System.Reflection;
using MegaCrit.Sts2.Core.Commands.Builders;
using MegaCrit.Sts2.Core.Entities.Creatures;

namespace GeminiSilent;

// Resolve optional host members once. A missing MemberRef can otherwise break
// JIT compilation of a Harmony callback before its try/catch is ever reached.
internal static class CombatApi
{
    private static Func<T, TValue>? Getter<T, TValue>(string name)
    {
        var method = typeof(T).GetProperty(name, BindingFlags.Public | BindingFlags.Instance)?.GetMethod;
        return method != null && method.ReturnType == typeof(TValue) && method.GetParameters().Length == 0
            ? method.CreateDelegate<Func<T, TValue>>() : null;
    }

    private static readonly Func<AttackCommand, Creature?>? Target = Getter<AttackCommand, Creature?>("SingleTarget");
    private static readonly FieldInfo? LegacyTarget = Target == null
        ? typeof(AttackCommand).GetField("_singleTarget", BindingFlags.Instance | BindingFlags.NonPublic) : null;
    private static readonly Func<DamageResult, Creature?>? Original = Getter<DamageResult, Creature?>("OriginalTarget");
    private static readonly Func<DamageResult, int>? Intended = Getter<DamageResult, int>("IntendedHpLoss");

    public static Creature? SingleTarget(AttackCommand command) =>
        Target != null ? Target(command) : LegacyTarget?.GetValue(command) as Creature;

    // The older host passes the target to the damage hook separately. Callers
    // still require receiver identity, rejecting hits redirected to someone else.
    public static Creature? OriginalTarget(DamageResult result) =>
        Original != null ? Original(result) : result.Receiver;

    // Keep the observed damage (including overkill) as the lower bound.
    public static int IntendedHpLoss(DamageResult result) => Intended?.Invoke(result) ?? 0;
}
