using Godot;
public partial class PickupItem : Area2D
{
    [Export] public string ItemType { get; set; } = "coin";
    private bool _picked;
    private Tween? _floatTween;
    public override void _Ready()
    {
        BodyEntered += OnBodyEntered;
        var sprite = GetNode<Sprite2D>("Sprite2D");
        _floatTween = CreateTween().SetLoops();
        _floatTween.TweenProperty(sprite, "position:y", -5f, 0.5).SetTrans(Tween.TransitionType.Sine);
        _floatTween.TweenProperty(sprite, "position:y", 5f, 0.5).SetTrans(Tween.TransitionType.Sine);
    }
    private void OnBodyEntered(Node2D body)
    {
        if (_picked || !body.IsInGroup("player") || body is not Player player) return;
        _picked = true;
        SetDeferred(Area2D.PropertyName.Monitoring, false);
        switch (ItemType)
        {
            case "coin": player.AddCoin(); break;
            case "health": player.Heal(20); break;
            case "shield": player.AddShield(30); break;
            case "speed": player.BoostSpeed(); break;
            case "power": player.AddPower(); break;
        }
        _floatTween?.Kill();
        Tween tween = CreateTween().SetParallel();
        tween.TweenProperty(this, "modulate:a", 0f, 0.25);
        tween.TweenProperty(this, "scale", new Vector2(1.7f, 1.7f), 0.25);
        tween.Finished += QueueFree;
    }
}
