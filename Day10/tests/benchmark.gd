extends SceneTree
const PoolScript := preload("res://scripts/particle_pool.gd")
const FRAMES := 500
const BURSTS := 8
func _initialize() -> void:
    call_deferred("_test")
func _run(use_pool: bool, parent: Node2D) -> Vector2:
    var pool = PoolScript.new()
    parent.add_child(pool)
    var elapsed := 0
    var frame_elapsed := 0
    for frame in range(FRAMES + 50):
        var begin := Time.get_ticks_usec()
        if use_pool:
            for j in range(BURSTS):
                pool.burst(Vector2(j, j), Color.AQUA)
            pool.step(1.0)
        else:
            var generated: Array[Node2D] = []
            for j in range(BURSTS):
                for i in range(12):
                    var spark = PoolScript.Spark.new()
                    parent.add_child(spark)
                    spark.position = Vector2(j, j)
                    spark.velocity = Vector2.RIGHT.rotated(TAU*i/12.0)*100.0
                    spark.life = 0.45
                    spark.tint = Color.AQUA
                    spark.queue_redraw()
                    generated.append(spark)
            for spark in generated:
                spark.free()
        if frame >= 50:
            elapsed += Time.get_ticks_usec() - begin
        await process_frame
        if frame >= 50:
            frame_elapsed += Time.get_ticks_usec() - begin
    pool.free()
    return Vector2(float(elapsed), float(frame_elapsed)) / FRAMES / 1000.0
func _test() -> void:
    var parent := Node2D.new()
    root.add_child(parent)
    var raw: Array[Vector2] = []
    var pooled: Array[Vector2] = []
    for i in range(3):
        if i % 2 == 0:
            raw.append(await _run(false, parent))
            pooled.append(await _run(true, parent))
        else:
            pooled.append(await _run(true, parent))
            raw.append(await _run(false, parent))
    print("96 effects/frame, 500 measured frames x 3; (operation time, frame interval) ms")
    print("allocate/free: ", raw, " avg=", _mean(raw))
    print("pool reuse:    ", pooled, " avg=", _mean(pooled))
    print("operation time change %: ", (1.0 - _mean(pooled).x/_mean(raw).x)*100.0)
    quit()
func _mean(values: Array[Vector2]) -> Vector2:
    var total := Vector2.ZERO
    for value in values:
        total += value
    return total / values.size()
