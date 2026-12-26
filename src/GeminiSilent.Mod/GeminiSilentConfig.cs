using ConfigIgnore = System.Runtime.Serialization.IgnoreDataMemberAttribute;

namespace GeminiSilent;

public enum QualityPreset
{
    Low = 0,     // Steam Deck / 核显省电档：静态星夜渐变卡框、关闭高开销粒子
    Medium = 1,  // 均衡档：柔和星辉流光、适中粒子
    High = 2,    // 桌面满血档：完整幻彩棱镜闪光与高燃演出
}

/// <summary>
/// GeminiSilent 全模块独立开关与滑块配置面板（无外部依赖的运行时状态）。
/// 关闭任意开关均可干净回退《杀戮尖塔 2》原版静默猎手表现，零玩法侵入。
/// </summary>

public sealed class GeminiSilentConfig
{
    [ConfigIgnore]
    public static GeminiSilentConfig Instance { get; private set; } = new();

    public GeminiSilentConfig()
    {
        Instance = this;
    }

    public static bool EnableMod { get; set; } = true;

    // Transient presentation ownership must never change the saved BaseLib switch.
    internal static bool ManagerAllowsSkin { get; set; } = true;
    internal static bool PresentationEnabled => EnableMod && ManagerAllowsSkin;
    internal static bool ManagerAllowsCardArt { get; set; } = true;
    internal static bool CardArtEnabled => EnableCardArt && ManagerAllowsCardArt;

    public static bool EnableSkeleton { get; set; } = true;

    public static bool EnableCardFrame { get; set; } = true;

    public static bool EnableCardClassHint { get; set; } = true;

    public static bool EnableCardArt { get; set; } = true;

    public static bool EnableIcons { get; set; } = true;

    public static bool EnableTextOverride { get; set; } = true;

    public static bool EnableCardDirector { get; set; } = true;

    public static bool EnableFullScreenFinisherEffects { get; set; } = true;

    public static bool EnablePersistentStatusAuras { get; set; } = true;

    public static bool EnableExtendedCombatVfx { get; set; } = true;

    public static int CutInTriggerChance { get; set; } = 100;

    public static bool EnableKillShow { get; set; } = true;

    public static int ShivKillChainThreshold { get; set; } = 4;

    public static int PoisonLethalDamageThreshold { get; set; } = 40;

    public static QualityPreset EffectQuality { get; set; } = QualityPreset.High;

    public static double CardFrameShimmerSpeed { get; set; } = 1.0;

    public static bool ReplaceTeammateSilent { get; set; } = true;

    [ConfigIgnore]
    public static bool LocalPlayerOnly
    {
        get => !ReplaceTeammateSilent;
        set => ReplaceTeammateSilent = !value;
    }
}
