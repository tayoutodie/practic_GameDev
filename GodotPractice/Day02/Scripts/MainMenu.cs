using Godot;
public partial class MainMenu : Control
{
    public override void _Ready()
    {
        GetNode<Button>("Panel/Start").Pressed += ()=>GetTree().ChangeSceneToFile("res://Scenes/Main.tscn");
        GetNode<Button>("Panel/Settings").Pressed += ()=>GetNode<Label>("Panel/Hint").Text = "Управление: WASD, стрелки и пробел.\nEsc — пауза. На телефоне — кнопки.\nСоберите восемь монет.";
        GetNode<Button>("Panel/Exit").Pressed += ()=>GetTree().Quit();
    }
}
