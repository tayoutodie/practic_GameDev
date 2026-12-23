extends Node2D
## Signal Runner: collect energy cores and avoid the guardians.
signal snapshot_changed(score: int, hp: int, seconds: int, state_text: String)
enum GameState { PLAYING, PAUSED, WON, LOST }
enum GuardState { PATROL, CHASE, RECOVER }
const ARENA := Rect2(68, 100, 824, 470)
const REQUIRED := 8
const ParticlePool := preload("res://scripts/particle_pool.gd")
@export var player_speed := 230.0
@export var guard_speed := 128.0
@export var level_seconds := 60.0
@export var invulnerability := 1.2
@export var sight_distance := 210.0
var state := GameState.PLAYING
var score := 0
var hp := 3
var remaining := 60.0
var player_pos := Vector2(130, 320)
var hurt_time := 0.0
var shake := 0.0
var hit_stop := 0.0
var guard_positions: Array[Vector2] = []
var guard_headings: Array[Vector2] = []
var guard_states: Array[int] = []
var guard_cooldowns: Array[float] = []
var cores: Array[Vector2] = []
var pool: Node2D
var camera: Camera2D
var hud: Label
var message: Label
var tone: AudioStreamPlayer
var tick_value := -1

func _ready() -> void:
    pool = ParticlePool.new()
    add_child(pool)
    camera = Camera2D.new()
    camera.position = Vector2(480, 320)
    add_child(camera)
    camera.make_current()
    _make_hud()
    _make_audio()
    snapshot_changed.connect(_refresh_hud)
    restart()

func _make_hud() -> void:
    var overlay := CanvasLayer.new()
    add_child(overlay)
    hud = Label.new()
    hud.position = Vector2(32, 18)
    hud.add_theme_font_size_override("font_size", 25)
    overlay.add_child(hud)
    message = Label.new()
    message.position = Vector2(72, 590)
    message.add_theme_font_size_override("font_size", 19)
    overlay.add_child(message)

func _make_audio() -> void:
    tone = AudioStreamPlayer.new()
    var sound := AudioStreamWAV.new()
    sound.mix_rate = 22050
    sound.format = AudioStreamWAV.FORMAT_16_BITS
    var buffer := PackedByteArray()
    for i in range(2205):
        var value := int(sin(TAU * (620.0 + 300.0 * i / 2205.0) * i / 22050.0) * 9500.0 * (1.0 - i / 2205.0))
        buffer.append(value & 255)
        buffer.append((value >> 8) & 255)
    sound.data = buffer
    tone.stream = sound
    add_child(tone)

func restart() -> void:
    score = 0
    hp = 3
    remaining = level_seconds
    player_pos = Vector2(130, 320)
    hurt_time = 0
    hit_stop = 0
    shake = 0
    camera.offset = Vector2.ZERO
    guard_positions.assign([Vector2(385, 250), Vector2(645, 400), Vector2(780, 160)])
    guard_headings.assign([Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN])
    guard_states.assign([GuardState.PATROL, GuardState.PATROL, GuardState.PATROL])
    guard_cooldowns.assign([0.0, 0.0, 0.0])
    cores.assign([Vector2(180, 160), Vector2(270, 450), Vector2(350, 125), Vector2(430, 365),
        Vector2(530, 525), Vector2(600, 170), Vector2(760, 320), Vector2(845, 495)])
    pool.clear()
    tick_value = -1
    state = GameState.PLAYING
    _emit_snapshot()

func set_state(next: GameState) -> void:
    if state == next:
        return
    state = next
    _emit_snapshot()

func _unhandled_key_input(event: InputEvent) -> void:
    if event.is_pressed() and not event.is_echo() and event is InputEventKey:
        if event.keycode == KEY_ESCAPE:
            if state == GameState.PLAYING:
                set_state(GameState.PAUSED)
            elif state == GameState.PAUSED:
                set_state(GameState.PLAYING)
        if event.keycode == KEY_R:
            restart()

static func can_see(origin: Vector2, forward: Vector2, target: Vector2, radius: float) -> bool:
    var to := target - origin
    if to.length_squared() > radius * radius:
        return false
    return to.is_zero_approx() or forward.normalized().dot(to.normalized()) >= cos(deg_to_rad(50.0))

static func turn_towards(forward: Vector2, target: Vector2, delta: float) -> Vector2:
    if target.is_zero_approx():
        return forward
    var dir := target.normalized()
    var side := forward.cross(dir)
    var angle := acos(clampf(forward.dot(dir), -1.0, 1.0))
    var sign_dir := -1.0 if side < 0 else 1.0
    return forward.rotated(sign_dir * minf(angle, delta * 5.0)).normalized()

func _physics_process(delta: float) -> void:
    if state != GameState.PLAYING:
        return
    hurt_time = maxf(hurt_time - delta, 0.0)
    var actual_delta := delta
    if hit_stop > 0.0:
        hit_stop = maxf(hit_stop - delta, 0.0)
        actual_delta *= 0.15
    var direction := Vector2(
        float(Input.is_physical_key_pressed(KEY_D) or Input.is_action_pressed("ui_right")) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_action_pressed("ui_left")),
        float(Input.is_physical_key_pressed(KEY_S) or Input.is_action_pressed("ui_down")) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_action_pressed("ui_up"))
    ).limit_length(1.0)
    player_pos = _clamp_point(player_pos + direction * player_speed * actual_delta)
    remaining = maxf(remaining - actual_delta, 0.0)
    _step_guards(actual_delta)
    _collect_cores()
    if remaining <= 0.0 and state == GameState.PLAYING:
        set_state(GameState.LOST)
    if int(ceil(remaining)) != tick_value:
        _emit_snapshot()
    queue_redraw()

func _process(delta: float) -> void:
    if state == GameState.PAUSED:
        return
    shake = maxf(shake - delta * 24.0, 0.0)
    var noise := Vector2(sin(Time.get_ticks_msec() * 0.081), cos(Time.get_ticks_msec() * 0.062))
    camera.offset = camera.offset.lerp(noise * shake, 1.0 - exp(-22.0 * delta))
    pool.step(delta)

func _clamp_point(p: Vector2) -> Vector2:
    return p.clamp(ARENA.position + Vector2(16, 16), ARENA.end - Vector2(16, 16))

func _step_guards(delta: float) -> void:
    for i in range(guard_positions.size()):
        var pos := guard_positions[i]
        var heading := guard_headings[i]
        var to_player := player_pos - pos
        var distance := to_player.length()
        var sees := can_see(pos, heading, player_pos, sight_distance)
        guard_cooldowns[i] = maxf(guard_cooldowns[i] - delta, 0.0)
        if guard_states[i] == GuardState.RECOVER:
            if guard_cooldowns[i] <= 0.0:
                guard_states[i] = GuardState.PATROL
            continue
        if sees or (guard_states[i] == GuardState.CHASE and distance < sight_distance * 1.25):
            guard_states[i] = GuardState.CHASE
            heading = turn_towards(heading, to_player, delta)
        else:
            guard_states[i] = GuardState.PATROL
            heading = heading.rotated(delta * (0.25 + 0.15 * i))
        var new_pos := pos + heading * guard_speed * delta * (1.0 if guard_states[i] == GuardState.CHASE else 0.64)
        var clipped := _clamp_point(new_pos)
        if clipped.x != new_pos.x:
            heading.x *= -1
        if clipped.y != new_pos.y:
            heading.y *= -1
        guard_positions[i] = clipped
        guard_headings[i] = heading.normalized()
        if distance < 30.0:
            guard_states[i] = GuardState.RECOVER
            guard_cooldowns[i] = 1.0
            take_damage()

func take_damage() -> void:
    if state != GameState.PLAYING or hurt_time > 0.0:
        return
    hp -= 1
    hurt_time = invulnerability
    shake = 8.0
    hit_stop = 0.055
    pool.burst(player_pos, Color("#ff707d"))
    if hp <= 0:
        set_state(GameState.LOST)
    else:
        _emit_snapshot()

func _collect_cores() -> void:
    if state != GameState.PLAYING:
        return
    for i in range(cores.size() - 1, -1, -1):
        if player_pos.distance_to(cores[i]) < 26.0:
            pool.burst(cores[i], Color("#68ffe2"))
            cores.remove_at(i)
            score += 1
            shake = 2.5
            if DisplayServer.get_name() != "headless":
                tone.play()
            if score >= REQUIRED:
                set_state(GameState.WON)
            else:
                _emit_snapshot()

func _emit_snapshot() -> void:
    tick_value = int(ceil(remaining))
    snapshot_changed.emit(score, hp, tick_value, GameState.keys()[state])

func _refresh_hud(total: int, life: int, seconds: int, text: String) -> void:
    hud.text = "SIGNAL RUNNER   |   Cores %d/%d   |   HP %d   |   %02ds" % [total, REQUIRED, life, seconds]
    match text:
        "PLAYING": message.text = "WASD / Arrows: move     Esc: pause     R: restart"
        "PAUSED": message.text = "PAUSED — Esc to continue"
        "WON": message.text = "SIGNAL RESTORED!  R to play again"
        "LOST": message.text = "SIGNAL LOST — R to try again"
    queue_redraw()

func _draw() -> void:
    draw_rect(ARENA, Color("#132539"))
    for x in range(80, 890, 32):
        draw_line(Vector2(x, 100), Vector2(x, 570), Color("#1c344b"), 1)
    for y in range(112, 570, 32):
        draw_line(Vector2(68, y), Vector2(892, y), Color("#1c344b"), 1)
    draw_rect(ARENA, Color("#52879c"), false, 3.0)
    for core in cores:
        draw_circle(core, 16, Color("#175e65"))
        draw_colored_polygon(PackedVector2Array([core+Vector2(0,-12),core+Vector2(9,0),core+Vector2(0,12),core+Vector2(-9,0)]), Color("#68ffe2"))
    for i in range(guard_positions.size()):
        var pos := guard_positions[i]
        var head := guard_headings[i]
        draw_colored_polygon(PackedVector2Array([pos, pos + head.rotated(-0.87)*sight_distance, pos+head*sight_distance, pos+head.rotated(0.87)*sight_distance]), Color(1.0,0.3,0.3,0.08))
        var c := Color("#ff707d") if guard_states[i] == GuardState.CHASE else Color("#ffca75")
        draw_circle(pos, 14, c)
        draw_line(pos, pos + head*20, Color.WHITE, 3)
    var pcolor := Color("#b9dcff")
    if hurt_time > 0.0 and int(hurt_time * 12.0) % 2 == 0:
        pcolor = Color("#ff707d")
    draw_circle(player_pos, 13, pcolor)
    draw_circle(player_pos, 6, Color("#17294c"))
