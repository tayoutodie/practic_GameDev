using Godot;
public partial class Main : Node2D
{
    private Player _player = null!;
    private Hud _hud = null!;
    private BulletPool _pool = null!;
    private GameState _state = GameState.Playing;
    private float _fireCooldown;
    public const int TargetCoins = 8;
    private bool _changing;
    private static Vector2 Pos(int x, int y) => new(32 + 32*x, 112 + 32*y);
    private static Texture2D Texture(string name) => GD.Load<Texture2D>($"res://Art/{name}.svg");
    private static Sprite2D Sprite(string name) => new() { Texture = Texture(name) };
    private static CollisionShape2D Shape(float radius) => new() { Shape = new CircleShape2D { Radius = radius } };
    public override void _Ready()
    {
        BuildMap();
        AddChest(4,4);
        AddCrate(8,7);
        AddTrap(9,4,"spikes",20,false);
        AddTrap(17,9,"spikes",20,false);
        AddTrap(7,11,"acid",5,true);
        AddTrap(20,5,"acid",5,true);
        foreach (var cell in new Vector2I[] {new(3,3),new(6,5),new(10,2),new(12,12),new(16,3),new(20,2),new(20,12),new(3,12)})
            AddPickup(cell.X,cell.Y,"coin");
        AddPickup(5,9,"health"); AddPickup(14,3,"shield"); AddPickup(15,11,"speed"); AddPickup(21,8,"power");
        AddEnemy(12,5,false); AddEnemy(18,9,true);
        _player = GD.Load<PackedScene>("res://Scenes/player.tscn").Instantiate<Player>();
        _player.Name = "Player";
        _player.Position = Pos(2,2);
        AddChild(_player);
        _pool = new BulletPool { Name = "BulletPool" }; AddChild(_pool);
        _hud = GD.Load<PackedScene>("res://Scenes/UI.tscn").Instantiate<Hud>();
        AddChild(_hud); _hud.Bind(_player,_pool);
        _hud.PauseRequested += TogglePause;
        _player.Died += () => SetState(GameState.Lost);
        _player.StatsChanged += () => { if (_player.Coins >= TargetCoins) SetState(GameState.Won); };
    }
    private void BuildMap()
    {
        var set = new TileSet { TileSize = new Vector2I(32,32) };
        set.AddPhysicsLayer();
        set.SetPhysicsLayerCollisionLayer(0,1);
        set.SetPhysicsLayerCollisionMask(0,2 | 4);
        var atlas = new TileSetAtlasSource { Texture = Texture("tiles"), TextureRegionSize = new Vector2I(32,32) };
        atlas.CreateTile(Vector2I.Zero);
        atlas.CreateTile(new Vector2I(1,0));
        set.AddSource(atlas,0);
        var tile = atlas.GetTileData(new Vector2I(1,0),0);
        tile.SetCollisionPolygonsCount(0,1);
        tile.SetCollisionPolygonPoints(0,0,new Vector2[]{new(-16,-16),new(16,-16),new(16,16),new(-16,16)});
        var floor = new TileMapLayer { Name="Floor", Position=new Vector2(16,96), TileSet=set };
        var walls = new TileMapLayer { Name="Walls", Position=new Vector2(16,96), TileSet=set };
        AddChild(floor); AddChild(walls);
        for(int x=0;x<24;x++) for(int y=0;y<15;y++)
        {
            floor.SetCell(new Vector2I(x,y),0,Vector2I.Zero);
            bool border = x==0||x==23||y==0||y==14;
            bool inner = (x==11 && y>=3 && y<=10 && y!=7) ||
                         (x>=15 && x<=20 && y==6 && x!=18) ||
                         (x>=3 && x<=6 && y==7 && x!=5);
            if(border||inner) walls.SetCell(new Vector2I(x,y),0,new Vector2I(1,0));
        }
    }
    private void AddChest(int x,int y)
    {
        var body = new StaticBody2D { Name="Chest", Position=Pos(x,y), CollisionLayer=1, CollisionMask=0 };
        body.AddChild(Sprite("chest"));
        body.AddChild(new CollisionShape2D { Shape=new RectangleShape2D { Size=new Vector2(30,26) } });
        AddChild(body);
    }
    private void AddCrate(int x,int y)
    {
        var body = new RigidBody2D { Name="Crate", Position=Pos(x,y), CollisionLayer=1, CollisionMask=7, GravityScale=0, LinearDamp=3, AngularDamp=6, LockRotation=true };
        body.AddChild(Sprite("crate"));
        body.AddChild(new CollisionShape2D { Shape=new RectangleShape2D { Size=new Vector2(28,28) } });
        AddChild(body);
    }
    private void AddTrap(int x,int y,string type,int damage,bool oneUse)
    {
        var trap = new Trap { Name=type, Position=Pos(x,y), Damage=damage, OneUse=oneUse, CollisionLayer=8, CollisionMask=2 };
        trap.AddChild(Sprite(type));
        trap.AddChild(Shape(14));
        AddChild(trap,true);
    }
    private void AddPickup(int x,int y,string type)
    {
        var item = new PickupItem { Name=type, Position=Pos(x,y), ItemType=type, CollisionLayer=8, CollisionMask=2 };
        Sprite2D sprite = Sprite(type); sprite.Name="Sprite2D";
        item.AddChild(sprite); item.AddChild(Shape(12));
        AddChild(item,true);
    }
    private void AddEnemy(int x,int y,bool moving)
    {
        EnemyStanding enemy = moving ? new EnemyPatrol() : new EnemyStanding();
        enemy.Name = moving ? "Patrol" : "Guard";
        enemy.CollisionLayer = 4;
        enemy.CollisionMask = 1|2;
        enemy.MotionMode = CharacterBody2D.MotionModeEnum.Floating;
        enemy.AddChild(Sprite("enemy")); enemy.AddChild(Shape(12));
        var zone = new Area2D { Name="AttackZone", CollisionLayer=0, CollisionMask=2 };
        zone.AddChild(Shape(27)); enemy.AddChild(zone);
        if (!moving) { enemy.Position=Pos(x,y); AddChild(enemy); }
        else
        {
            var curve = new Curve2D();
            curve.AddPoint(Vector2.Zero);
            curve.AddPoint(new Vector2(120,0));
            curve.AddPoint(new Vector2(120,80));
            var path = new Path2D { Position=Pos(x,y), Curve=curve, Name="PatrolRoute" };
            var follow = new PathFollow2D { Loop=false, Rotates=false };
            path.AddChild(follow); follow.AddChild(enemy); AddChild(path);
        }
    }
    public override void _PhysicsProcess(double delta)
    {
        if (_state != GameState.Playing) return;
        _fireCooldown -= (float)delta;
        if (Input.IsActionPressed("attack") && _fireCooldown <= 0)
        {
            _pool.Fire(_player.GlobalPosition + _player.Facing * 17,_player.Facing,_player.Power);
            _fireCooldown=.32f;
        }
    }
    public override void _Process(double delta)
    {
        if (_state==GameState.Playing && Input.IsActionJustPressed("ui_cancel"))
            TogglePause();
    }
    private void TogglePause()
    {
        if (_state == GameState.Playing) SetState(GameState.Paused);
        else if (_state == GameState.Paused) SetState(GameState.Playing);
    }
    private void SetState(GameState next)
    {
        if (_changing || _state==next) return;
        _state = next;
        GetTree().Paused = next == GameState.Paused;
        _hud.SetPaused(next==GameState.Paused);
        if (next is GameState.Won or GameState.Lost)
        {
            _changing=true;
            RunResult.Won=next==GameState.Won;
            RunResult.Score=_player.Score;
            RunResult.Coins=_player.Coins;
            Callable.From(()=>GetTree().ChangeSceneToFile("res://Scenes/GameOver.tscn")).CallDeferred();
        }
    }
}
