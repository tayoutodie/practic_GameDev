extends SceneTree
# Automated route trials through real physics and guard behavior.
const G := preload("res://scripts/game.gd")
func _initialize() -> void:
    call_deferred("_test")
func _release() -> void:
    for action in ["ui_left","ui_right","ui_up","ui_down"]:
        Input.action_release(action)
func _run(order: Array, speed: float) -> Dictionary:
    var g = load("res://Main.tscn").instantiate()
    root.add_child(g)
    g.set_physics_process(false)
    g.set_process(false)
    g.player_speed = speed
    var locations: Array = g.cores.duplicate()
    var target_index := 0
    var elapsed := 0.0
    var turns := 0
    var last_dir := Vector2.ZERO
    for i in range(60 * 65):
        if g.state != G.GameState.PLAYING:
            break
        if target_index >= order.size():
            break
        var target: Vector2 = locations[order[target_index]]
        if not g.cores.has(target):
            target_index += 1
            continue
        var offset: Vector2 = target - g.player_pos
        var direction := Vector2(signf(offset.x) if absf(offset.x)>7 else 0.0, signf(offset.y) if absf(offset.y)>7 else 0.0)
        if direction != last_dir:
            turns += 1
            last_dir = direction
        _release()
        if direction.x < 0: Input.action_press("ui_left")
        if direction.x > 0: Input.action_press("ui_right")
        if direction.y < 0: Input.action_press("ui_up")
        if direction.y > 0: Input.action_press("ui_down")
        g._physics_process(1.0/60.0)
        g.pool.step(1.0/60.0)
        elapsed += 1.0/60.0
    _release()
    var metrics := {"seconds": snappedf(elapsed, 0.01), "cores": g.score, "hp": g.hp, "turns": turns, "state": G.GameState.keys()[g.state], "speed": speed}
    g.tone.stop()
    g.queue_free()
    await process_frame
    await process_frame
    return metrics
func _test() -> void:
    print("Scripted trials; not a human playtest.")
    print("Route A: ", await _run([0,2,5,6,7,4,3,1], 230.0))
    print("Route B: ", await _run([1,4,7,6,5,3,2,0], 230.0))
    print("Route A (only speed 200): ", await _run([0,2,5,6,7,4,3,1], 200.0))
    quit()
