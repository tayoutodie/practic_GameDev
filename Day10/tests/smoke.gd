extends SceneTree
const GameScript := preload("res://scripts/game.gd")
func _initialize() -> void:
    call_deferred("_test")
func _test() -> void:
    var game = load("res://Main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    assert(game.hp == 3 and game.score == 0)
    assert(GameScript.can_see(Vector2.ZERO, Vector2.RIGHT, Vector2(50,0), 100))
    assert(not GameScript.can_see(Vector2.ZERO, Vector2.RIGHT, Vector2(-50,0), 100))
    assert(not GameScript.can_see(Vector2.ZERO, Vector2.RIGHT, Vector2(110,0), 100))
    var turn: Vector2 = GameScript.turn_towards(Vector2.RIGHT, Vector2.DOWN, 0.1)
    assert(turn.y > 0.0 and absf(turn.length()-1.0)<0.001)
    game.set_state(GameScript.GameState.PAUSED)
    var before: float = game.remaining
    game._physics_process(1.0)
    assert(game.remaining == before)
    game.set_state(GameScript.GameState.PLAYING)
    game.take_damage()
    game.take_damage()
    assert(game.hp == 2)
    assert(game.pool.living.size() == 12)
    game.pool.step(1.0)
    assert(game.pool.free_slots.size() == 128 and game.pool.living.is_empty())
    game.restart()
    for point in game.cores.duplicate():
        game.player_pos = point
        game._collect_cores()
    assert(game.score == 8 and game.state == GameScript.GameState.WON)
    game.restart()
    assert(game.score == 0 and game.cores.size() == 8 and game.hp == 3)
    for i in range(3):
        game.hurt_time = 0.0
        game.take_damage()
    assert(game.state == GameScript.GameState.LOST)
    print("PASS: game start, dot/cross, pause, pooled particles, damage cooldown, win/loss, restart")
    game.tone.stop()
    game.queue_free()
    await process_frame
    await process_frame
    quit()
