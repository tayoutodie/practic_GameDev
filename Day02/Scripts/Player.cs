using Godot;
public partial class Player : CharacterBody2D
{
    [Export] public float Speed { get; set; } = 180f;
    [Export] public int MaxHealth { get; set; } = 100;
    [Signal] public delegate void StatsChangedEventHandler();
    [Signal] public delegate void DiedEventHandler();
    public int Health { get; private set; }
    public int Shield { get; private set; }
    public int Score { get; private set; }
    public int Coins { get; private set; }
    public int Power { get; private set; } = 1;
    public float BoostRemaining { get; private set; }
    public Vector2 Facing { get; private set; } = Vector2.Right;
    private bool _invulnerable;
    private AnimatedSprite2D _anim = null!;
    private Timer _invulnerabilityTimer = null!;
    public override void _Ready()
    {
        Health = MaxHealth;
        _anim = GetNode<AnimatedSprite2D>("AnimatedSprite2D");
        _invulnerabilityTimer = new Timer { OneShot = true, WaitTime = 0.8 };
        AddChild(_invulnerabilityTimer);
        _invulnerabilityTimer.Timeout += () => { _invulnerable = false; Modulate = Colors.White; };
        UpdateStats();
    }
    public override void _PhysicsProcess(double delta)
    {
        if (Health == 0) return;
        Vector2 direction = Input.GetVector("move_left", "move_right", "move_up", "move_down");
        if (direction != Vector2.Zero) Facing = direction;
        Velocity = direction * (Speed + (BoostRemaining > 0 ? 75 : 0));
        MoveAndSlide();
        // Физический ящик перемещается импульсом, а не изменением Position.
        for(int i = 0; i < GetSlideCollisionCount(); i++)
        {
            var hit = GetSlideCollision(i);
            if (hit.GetCollider() is RigidBody2D box)
                box.ApplyCentralImpulse(-hit.GetNormal() * 12f);
        }
        if (direction == Vector2.Zero) _anim.Play("idle");
        else if (Mathf.Abs(direction.X) >= Mathf.Abs(direction.Y))
        {
            _anim.FlipH = direction.X < 0; _anim.FlipV = false; _anim.Play("walk");
        }
        else
        {
            _anim.FlipH = false; _anim.FlipV = direction.Y > 0; _anim.Play("up");
        }
        if (BoostRemaining > 0)
        {
            BoostRemaining = Mathf.Max(0, BoostRemaining - (float)delta);
            UpdateStats();
        }
    }
    public void TakeDamage(int amount)
    {
        if (_invulnerable || Health == 0 || amount <= 0) return;
        int absorbed = Mathf.Min(Shield, amount);
        Shield -= absorbed;
        Health = Mathf.Max(0, Health - (amount - absorbed));
        _invulnerable = true;
        Modulate = new Color(1f, 0.6f, 0.65f, 0.8f);
        _invulnerabilityTimer.Start();
        UpdateStats();
        if (Health == 0) Die();
    }
    private void Die() => EmitSignal(SignalName.Died);
    public void AddScore(int amount) { Score += amount; UpdateStats(); }
    public void AddCoin() { Coins++; AddScore(10); }
    public void Heal(int amount) { Health = Mathf.Min(MaxHealth, Health + amount); UpdateStats(); }
    public void AddShield(int amount) { Shield = Mathf.Min(100, Shield + amount); UpdateStats(); }
    public void BoostSpeed() { BoostRemaining = 5f; UpdateStats(); }
    public void AddPower() { Power += 1; UpdateStats(); }
    private void UpdateStats() => EmitSignal(SignalName.StatsChanged);
}
