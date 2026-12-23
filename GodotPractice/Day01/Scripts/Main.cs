using Godot;
public partial class Main : Node2D
{
    private Player _player = null!;
    private Label _status = null!;
    private Vector2 _start = new(240, 560);
    public override void _Ready()
    {
        _player = GetNode<Player>("Player");
        _status = GetNode<Label>("CanvasLayer/Status");
        _player.Hit += () => _status.Text = "Столкновение! R — повторить";
        _player.Start(_start);
    }
    public override void _Process(double delta)
    {
        if (Input.IsPhysicalKeyPressed(Key.R))
        {
            _player.Start(_start);
            _status.Text = "WASD / стрелки — движение";
        }
    }
}
