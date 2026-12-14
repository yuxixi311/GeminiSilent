using BaseLib.Config;

namespace GeminiSilent;

public enum QualityPreset
{
    Low = 0,     // Steam Deck / 核显省电档：静态星夜渐变卡框、关闭高开销粒子
    Medium = 1,  // 均衡档：柔和星辉流光、适中粒子
    High = 2,    // 桌面满血档：完整幻彩棱镜闪光与高燃演出
}

/// <summary>
/// GeminiSilent 全模块独立开关配置面板（接入 BaseLib 设置 UI）。
/// 关闭任意开关均可干净回退《杀戮尖塔 2》原版静默猎手表现，零玩法侵入。
/// </summary>
public sealed class GeminiSilentConfig : SimpleModConfig
{
    public static GeminiSilentConfig Instance { get; private set; } = new();

    public GeminiSilentConfig()
    {
        Instance = this;
    }

    [ConfigSection("CoreModules")]
    public bool EnableMod { get; set; } = true;

    public bool EnableSkeleton { get; set; } = true;

    public bool EnableCardFrame { get; set; } = true;

    public bool EnableCardArt { get; set; } = true;

    public bool EnableIcons { get; set; } = true;

    public bool EnableTextOverride { get; set; } = true;

    [ConfigSection("PerformanceAndPresentation")]
    public bool EnableCardDirector { get; set; } = true;

    public bool EnableFullScreenFinisherEffects { get; set; } = true;

    public bool EnablePersistentStatusAuras { get; set; } = true;

    public bool EnableExtendedCombatVfx { get; set; } = true;

    public bool EnableCutIn { get; set; } = true;

    public bool EnableKillShow { get; set; } = true;

    [ConfigSlider(2, 8, 1, Format = "{0:0}")]
    public int ShivKillChainThreshold { get; set; } = 4;

    [ConfigSlider(10, 80, 5, Format = "{0:0}")]
    public int PoisonLethalDamageThreshold { get; set; } = 25;

    public QualityPreset EffectQuality { get; set; } = QualityPreset.High;

    [ConfigSlider(0.0, 2.0, 0.1, Format = "{0:0.0}x")]
    public double CardFrameShimmerSpeed { get; set; } = 1.0;

    [ConfigSection("Multiplayer")]
    public bool LocalPlayerOnly { get; set; } = true;
}
