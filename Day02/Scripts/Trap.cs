using Godot;
public partial class Trap : Area2D
{
    [Export] public int Damage { get; set; } = 20;
    [Export] public bool OneUse { get; set; }
    private bool _spent;
    public override void _Ready() => BodyEntered += OnBodyEntered;
    private void OnBodyEntered(Node2D body)
    {
        if (_spent || !body.IsInGroup("player") || body is not Player player) return;
        player.TakeDamage(Damage);
        if (OneUse) { _spent = true; QueueFree(); }
    }
}
