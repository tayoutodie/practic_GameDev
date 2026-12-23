using Godot;

public partial class Player : Area2D
{
    [Export] public float Speed { get; set; } = 280f;
    [Signal] public delegate void HitEventHandler();
    private AnimatedSprite2D _anim = null!;
    private CollisionShape2D _shape = null!;
    private bool _active = true;

    public override void _Ready()
    {
        _anim = GetNode<AnimatedSprite2D>("AnimatedSprite2D");
        _shape = GetNode<CollisionShape2D>("CollisionShape2D");
        BodyEntered += OnBodyEntered;
    }

    public override void _Process(double delta)
    {
        if (!_active) return;
        // GetVector ограничивает длину вектора единицей, в том числе по диагонали.
        Vector2 direction = Input.GetVector("move_left", "move_right", "move_up", "move_down");
        if (direction == Vector2.Zero) _anim.Play("idle");
        else if (Mathf.Abs(direction.X) >= Mathf.Abs(direction.Y))
        {
            _anim.FlipH = direction.X < 0;
            _anim.FlipV = false;
            _anim.Play("walk");
        }
        else
        {
            _anim.FlipH = false;
            _anim.FlipV = direction.Y > 0;
            _anim.Play("up");
        }

        Vector2 size = GetViewportRect().Size;
        Vector2 next = Position + direction * Speed * (float)delta;
        Position = new Vector2(Mathf.Clamp(next.X, 16, size.X - 16), Mathf.Clamp(next.Y, 80, size.Y - 16));
    }

    private void OnBodyEntered(Node2D body)
    {
        if (!_active) return;
        _active = false;
        Hide();
        _shape.SetDeferred(CollisionShape2D.PropertyName.Disabled, true);
        EmitSignal(SignalName.Hit);
    }

    public void Start(Vector2 position)
    {
        Position = position;
        _active = true;
        Show();
        _shape.SetDeferred(CollisionShape2D.PropertyName.Disabled, false);
    }
}
