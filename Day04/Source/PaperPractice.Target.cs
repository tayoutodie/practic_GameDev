using UnrealBuildTool;
public class PaperPracticeTarget : TargetRules
{
    public PaperPracticeTarget(TargetInfo Target) : base(Target)
    {
        Type = TargetType.Game;
        DefaultBuildSettings = BuildSettingsVersion.V5;
        IncludeOrderVersion = EngineIncludeOrderVersion.Unreal5_4;
        ExtraModuleNames.Add("PaperPractice");
    }
}
