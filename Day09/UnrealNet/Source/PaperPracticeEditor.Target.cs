using UnrealBuildTool;
public class PaperPracticeEditorTarget : TargetRules
{
    public PaperPracticeEditorTarget(TargetInfo Target) : base(Target)
    {
        Type = TargetType.Editor;
        DefaultBuildSettings = BuildSettingsVersion.V5;
        IncludeOrderVersion = EngineIncludeOrderVersion.Unreal5_4;
        ExtraModuleNames.Add("PaperPractice");
    }
}
