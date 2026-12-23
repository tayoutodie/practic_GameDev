using Godot;
public partial class GameOver : Control
{
    public override void _Ready()
    {
        GetNode<Label>("Panel/Title").Text=RunResult.Won?"ПОБЕДА!":"ПОРАЖЕНИЕ";
        GetNode<Label>("Panel/Result").Text=$"Монеты: {RunResult.Coins}/8\nСчёт: {RunResult.Score}";
        GetNode<Button>("Panel/Retry").Pressed+=()=>GetTree().ChangeSceneToFile("res://Scenes/Main.tscn");
        GetNode<Button>("Panel/Menu").Pressed+=()=>GetTree().ChangeSceneToFile("res://Scenes/MainMenu.tscn");
    }
}
