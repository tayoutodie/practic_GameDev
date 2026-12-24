extends Node2D
var pulse := 0
var id := 0
func _ready() -> void:
    var syncer := MultiplayerSynchronizer.new()
    syncer.name = "Sync"
    syncer.root_path = NodePath("..")
    var config := SceneReplicationConfig.new()
    for property in [NodePath(".:position"), NodePath(".:pulse")]:
        config.add_property(property)
        config.property_set_spawn(property, true)
        config.property_set_replication_mode(property, SceneReplicationConfig.REPLICATION_MODE_ALWAYS)
    syncer.replication_config = config
    add_child(syncer)
func _process(_delta: float) -> void:
    queue_redraw()
func _draw() -> void:
    var color := Color(0.25, 0.9, 0.8) if id == 1 else Color(0.95, 0.6, 0.25)
    draw_circle(Vector2.ZERO, 15, color)
    if pulse > 0:
        draw_arc(Vector2.ZERO, 26, 0, TAU, 30, color, 3)
    draw_string(ThemeDB.fallback_font, Vector2(-22,-25), str(id), HORIZONTAL_ALIGNMENT_LEFT, -1, 15)
