using Godot;
public partial class Hud : Control
{
    [Signal] public delegate void PauseRequestedEventHandler();
    private Player _player = null!;
    private BulletPool _pool = null!;
    private Label _healthLabel=null!,_shieldLabel=null!,_stats=null!,_boost=null!,_poolCount=null!;
    private TextureProgressBar _healthBar=null!,_shieldBar=null!;
    private Button _pause=null!;
    private ColorRect _overlay=null!;
    private ulong _pauseFrame;
    public override void _Ready()
    {
        ProcessMode = ProcessModeEnum.Always;
        MouseFilter=MouseFilterEnum.Ignore;
        var layer=GetNode<CanvasLayer>("CanvasLayer");
        var background=new ColorRect { Color=new Color(.074f,.13f,.19f), Position=Vector2.Zero, Size=new Vector2(800,92), MouseFilter=MouseFilterEnum.Ignore };
        layer.AddChild(background);
        var row=new HBoxContainer { Position=new Vector2(18,9) };
        row.AddThemeConstantOverride("separation",24);
        layer.AddChild(row);
        var hp=new VBoxContainer(); var shield=new VBoxContainer(); var stats=new VBoxContainer(); var right=new VBoxContainer();
        row.AddChild(hp); row.AddChild(shield); row.AddChild(stats); row.AddChild(right);
        _healthLabel=new Label(); hp.AddChild(_healthLabel);
        _healthBar=Bar("health"); hp.AddChild(_healthBar);
        _shieldLabel=new Label(); shield.AddChild(_shieldLabel);
        _shieldBar=Bar("shield"); shield.AddChild(_shieldBar);
        _stats=new Label(); stats.AddChild(_stats);
        _boost=new Label(); stats.AddChild(_boost);
        _poolCount=new Label(); right.AddChild(_poolCount);
        _pause=new Button { Text="Пауза  [Esc]", CustomMinimumSize=new Vector2(132,28) }; right.AddChild(_pause);
        _pause.Pressed += ()=>EmitSignal(SignalName.PauseRequested);
        var hint=new Label { Position=new Vector2(18,67), Text="Соберите 8 монет • WASD / стрелки • пробел — магический импульс" };
        hint.AddThemeFontSizeOverride("font_size",14); layer.AddChild(hint);
        var arrows=new Node2D { Name="TouchControls" }; layer.AddChild(arrows);
        Arrow(arrows,"left",new Vector2(16,525));
        Arrow(arrows,"down",new Vector2(70,525));
        Arrow(arrows,"right",new Vector2(124,525));
        Arrow(arrows,"up",new Vector2(70,471));
        var attack=new TouchScreenButton { Name="Attack", Position=new Vector2(728,525), Action="attack", PassbyPress=true, TextureNormal=GD.Load<Texture2D>("res://Art/power.svg"), TexturePressed=GD.Load<Texture2D>("res://Art/power.svg"), Scale=new Vector2(2,2), VisibilityMode=TouchScreenButton.VisibilityModeEnum.TouchscreenOnly };
        arrows.AddChild(attack);
        _overlay=new ColorRect{Color=new Color(.02f,.04f,.07f,.88f),Size=new Vector2(800,600),Visible=false};
        layer.AddChild(_overlay);
        var panel=new VBoxContainer { Position=new Vector2(272,222), CustomMinimumSize=new Vector2(256,0) };
        _overlay.AddChild(panel);
        var label=new Label{Text="ПАУЗА",HorizontalAlignment=HorizontalAlignment.Center}; label.AddThemeFontSizeOverride("font_size",30);panel.AddChild(label);
        var resume=new Button{Text="Продолжить",CustomMinimumSize=new Vector2(0,42)};panel.AddChild(resume);resume.Pressed+=()=>EmitSignal(SignalName.PauseRequested);
        var menu=new Button{Text="В меню",CustomMinimumSize=new Vector2(0,42)};panel.AddChild(menu);
        menu.Pressed+=()=>{GetTree().Paused=false; GetTree().ChangeSceneToFile("res://Scenes/MainMenu.tscn");};
    }
    private static TextureProgressBar Bar(string name)
    {
        return new TextureProgressBar { MaxValue=100, Value=0,
            TextureUnder=GD.Load<Texture2D>("res://Art/bar_under.svg"),
            TextureOver=GD.Load<Texture2D>("res://Art/bar_over.svg"),
            TextureProgress=GD.Load<Texture2D>($"res://Art/bar_{name}.svg") };
    }
    private static void Arrow(Node2D parent,string direction,Vector2 position)
    {
        var b=new TouchScreenButton { Name=direction, Position=position, Action=$"move_{direction}", PassbyPress=true,
            TextureNormal=GD.Load<Texture2D>($"res://Art/{direction}_normal.svg"),
            TexturePressed=GD.Load<Texture2D>($"res://Art/{direction}_pressed.svg"),
            VisibilityMode=TouchScreenButton.VisibilityModeEnum.TouchscreenOnly };
        parent.AddChild(b);
    }
    public void Bind(Player player, BulletPool pool)
    {
        _player=player; _pool=pool; player.StatsChanged+=UpdateUi; UpdateUi();
    }
    private void UpdateUi()
    {
        _healthBar.Value=_player.Health;
        _healthLabel.Text=$"HP {_player.Health}/{_player.MaxHealth}";
        _shieldBar.Value=_player.Shield;
        _shieldLabel.Text=$"Щит {_player.Shield}";
        _stats.Text=$"Монеты: {_player.Coins}/8  •  Счёт {_player.Score}";
        _boost.Text=_player.BoostRemaining>0 ? $"Ускорение: {_player.BoostRemaining:F1} с  •  Сила {_player.Power}" : $"Сила {_player.Power}";
    }
    public void SetPaused(bool paused)
    {
        _overlay.Visible=paused;
        _pauseFrame=Engine.GetProcessFrames();
        _pause.Text=paused?"Продолжить":"Пауза  [Esc]";
    }
    public override void _Process(double delta)
    {
        if (_pool!=null) _poolCount.Text=$"Пул: {_pool.Available} свободно";
        if (_overlay.Visible && Engine.GetProcessFrames() > _pauseFrame && Input.IsActionJustPressed("ui_cancel"))
            EmitSignal(SignalName.PauseRequested);
    }
}
