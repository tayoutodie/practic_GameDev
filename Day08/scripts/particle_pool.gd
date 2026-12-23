extends Node2D
## Fixed capacity pool; no allocations for particle nodes during bursts.
const CAPACITY := 128
var particles: Array[Node2D] = []
var free_slots: Array[int] = []
var living: Array[int] = []
class Spark extends Node2D:
    var velocity := Vector2.ZERO
    var life := 0.0
    var tint := Color.WHITE
    func _draw() -> void:
        draw_circle(Vector2.ZERO, 3.0, tint)

func _ready() -> void:
    for i in range(CAPACITY):
        var p := Spark.new()
        p.hide()
        add_child(p)
        particles.append(p)
        free_slots.append(i)

func burst(where: Vector2, tint: Color) -> void:
    for i in range(12):
        if free_slots.is_empty():
            break
        var slot: int = free_slots.pop_back()
        var p := particles[slot] as Spark
        p.position = where
        p.velocity = Vector2.RIGHT.rotated(TAU * i / 12.0) * 100.0
        p.life = 0.45
        p.tint = tint
        p.modulate.a = 1.0
        p.show()
        p.queue_redraw()
        living.append(slot)

func step(dt: float) -> void:
    for i in range(living.size() - 1, -1, -1):
        var slot := living[i]
        var p := particles[slot] as Spark
        p.life -= dt
        if p.life <= 0.0:
            p.hide()
            p.velocity = Vector2.ZERO
            p.life = 0.0
            living.remove_at(i)
            free_slots.append(slot)
        else:
            p.position += p.velocity * dt
            p.modulate.a = clampf(p.life / 0.45, 0.0, 1.0)

func clear() -> void:
    step(1000.0)
