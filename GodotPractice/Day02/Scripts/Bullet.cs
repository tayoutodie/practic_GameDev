using Godot;
public partial class Bullet : Node2D
{
    public Vector2 Velocity { get; private set; }
    public int Damage { get; private set; }
    private float _life;
    private BulletPool _pool = null!;
    public void Initialize(BulletPool pool) { _pool = pool; Hide(); SetPhysicsProcess(false); }
    public void Reset(Vector2 position, Vector2 direction, int damage)
    {
        GlobalPosition = position;
        Velocity = direction.Normalized() * 390f;
        Damage = damage;
        _life = 0.85f;
        Show();
        SetPhysicsProcess(true);
    }
    public void Deactivate() { Velocity = Vector2.Zero; Damage = 0; _life = 0; Hide(); SetPhysicsProcess(false); }
    public override void _Draw()
    {
        DrawCircle(Vector2.Zero, 7, new Color(.32f,.92f,.86f,.22f));
        DrawCircle(Vector2.Zero, 4, new Color(.6f,1f,.92f));
    }
    public override void _PhysicsProcess(double delta)
    {
        _life -= (float)delta;
        Vector2 end = GlobalPosition + Velocity * (float)delta;
        var ray = PhysicsRayQueryParameters2D.Create(GlobalPosition, end, 5);
        ray.HitFromInside = true;
        var hit = GetWorld2D().DirectSpaceState.IntersectRay(ray);
        if (hit.Count != 0)
        {
            if (hit["collider"].AsGodotObject() is EnemyStanding enemy)
                enemy.TakeDamage(Damage);
            _pool.Return(this);
        }
        else if (_life <= 0) _pool.Return(this);
        else GlobalPosition = end;
    }
}
