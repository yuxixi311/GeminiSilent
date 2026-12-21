using BaseLib.Config;

namespace GeminiSilent;

public enum QualityPreset
{
    Low = 0,     // Steam Deck / 核显省电档：静态星夜渐变卡框、关闭高开销粒子
    Medium = 1,  // 均衡档：柔和星辉流光、适中粒子
    High = 2,    // 桌面满血档：完整幻彩棱镜闪光与高燃演出
}

/// <summary>
/// GeminiSilent 全模块独立开关与滑块配置面板（接入 BaseLib 设置 UI，支持中英双语标签与悬停说明）。
/// 关闭任意开关均可干净回退《杀戮尖塔 2》原版静默猎手表现，零玩法侵入。
/// </summary>
[ConfigHoverTipsByDefault]
public sealed class GeminiSilentConfig : SimpleModConfig
{
    [ConfigIgnore]
    public static GeminiSilentConfig? Instance { get; private set; }

    public GeminiSilentConfig()
    {
        Instance = this;
    }

    [ConfigSection("CoreModules")]
    public static bool EnableMod { get; set; } = true;

    public static bool EnableSkeleton { get; set; } = true;

    public static bool EnableCardFrame { get; set; } = true;

    public static bool EnableCardArt { get; set; } = true;

    public static bool EnableIcons { get; set; } = true;

    public static bool EnableTextOverride { get; set; } = true;

    [ConfigSection("PerformanceAndPresentation")]
    public static bool EnableCardDirector { get; set; } = true;

    public static bool EnableFullScreenFinisherEffects { get; set; } = true;

    public static bool EnablePersistentStatusAuras { get; set; } = true;

    public static bool EnableExtendedCombatVfx { get; set; } = true;

    [ConfigSlider(0, 100, 5, Format = "{0:0}%")]
    public static int CutInTriggerChance { get; set; } = 100;

    public static bool EnableKillShow { get; set; } = true;

    [ConfigSlider(2, 8, 1, Format = "{0:0}")]
    public static int ShivKillChainThreshold { get; set; } = 4;

    [ConfigSlider(10, 120, 5, Format = "{0:0}")]
    public static int PoisonLethalDamageThreshold { get; set; } = 40;

    public static QualityPreset EffectQuality { get; set; } = QualityPreset.High;

    [ConfigSlider(0.0, 2.0, 0.1, Format = "{0:0.0}x")]
    public static double CardFrameShimmerSpeed { get; set; } = 1.0;

    [ConfigSection("Multiplayer")]
    public static bool ReplaceTeammateSilent { get; set; } = true;

    [ConfigIgnore]
    public static bool LocalPlayerOnly
    {
        get => !ReplaceTeammateSilent;
        set => ReplaceTeammateSilent = !value;
    }
}
