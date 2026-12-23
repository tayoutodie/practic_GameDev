using Godot;
using System.Collections.Generic;
public partial class BulletPool : Node2D
{
    [Export] public int InitialSize { get; set; } = 20;
    private readonly Queue<Bullet> _free = new();
    public int Available => _free.Count;
    public override void _Ready() { for (int i=0; i<InitialSize; i++) _free.Enqueue(CreateBullet()); }
    private Bullet CreateBullet()
    {
        Bullet bullet = new();
        AddChild(bullet);
        bullet.Initialize(this);
        return bullet;
    }
    public void Fire(Vector2 position, Vector2 direction, int damage)
    {
        Bullet bullet = _free.Count == 0 ? CreateBullet() : _free.Dequeue();
        bullet.Reset(position, direction, damage);
    }
    public void Return(Bullet bullet) { bullet.Deactivate(); _free.Enqueue(bullet); }
}
