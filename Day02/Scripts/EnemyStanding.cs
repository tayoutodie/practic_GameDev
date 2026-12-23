using Godot;
public partial class EnemyStanding : CharacterBody2D
{
    [Export] public int Health { get; set; } = 3;
    private Area2D _zone = null!;
    private float _cooldown;
    public override void _Ready()
    {
        _zone = GetNode<Area2D>("AttackZone");
        _zone.BodyEntered += OnBodyEntered;
    }
    private void OnBodyEntered(Node2D body)
    {
        if (_cooldown <= 0 && body.IsInGroup("player") && body is Player player)
        {
            player.TakeDamage(10);
            _cooldown = 1.0f;
        }
    }
    public override void _PhysicsProcess(double delta)
    {
        _cooldown -= (float)delta;
        if (_cooldown > 0) return;
        foreach (Node2D body in _zone.GetOverlappingBodies()) OnBodyEntered(body);
    }
    public void TakeDamage(int amount)
    {
        Health -= amount;
        if (Health <= 0) { QueueFree(); return; }
        Modulate = new Color(1, .52f, .52f);
        CreateTween().TweenProperty(this, "modulate", Colors.White, .18);
    }
}
