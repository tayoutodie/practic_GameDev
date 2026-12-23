using Godot;
public partial class EnemyPatrol : EnemyStanding
{
    [Export] public float PatrolSpeed { get; set; } = 72f;
    private PathFollow2D _follow = null!;
    private float _length;
    private float _direction = 1;
    public override void _Ready()
    {
        base._Ready();
        _follow = (PathFollow2D)GetParent();
        _length = ((Path2D)_follow.GetParent()).Curve.GetBakedLength();
    }
    public override void _PhysicsProcess(double delta)
    {
        base._PhysicsProcess(delta);
        float next = _follow.Progress + _direction * PatrolSpeed * (float)delta;
        if (next >= _length || next <= 0) _direction *= -1;
        _follow.Progress = Mathf.Clamp(next, 0, _length);
    }
}
