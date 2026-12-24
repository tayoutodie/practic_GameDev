extends Node2D
const PORT := 7777
const PlayerScript := preload("res://Player.gd")
@onready var players := $Players
@onready var spawner := $MultiplayerSpawner
var directions := {}
var last_input := {}
var last_pulse := {}
var label: Label
var test_mode := false
var test_elapsed := 0.0
var did_pulse := false
var observed := false
var connected_once := false
var last_direction := Vector2.ZERO

func _ready() -> void:
    spawner.spawn_function = _spawn_player
    multiplayer.peer_connected.connect(_peer_joined)
    multiplayer.peer_disconnected.connect(_peer_left)
    multiplayer.connected_to_server.connect(func(): label.text = "Connected — WASD / arrows; Space: pulse")
    multiplayer.connection_failed.connect(_connection_failed)
    multiplayer.server_disconnected.connect(func(): label.text = "Server disconnected"; _disconnect())
    label = Label.new()
    label.position = Vector2(18, 12)
    add_child(label)
    var args := OS.get_cmdline_user_args()
    test_mode = "--test" in args
    if "--server" in args:
        host_game()
    elif "--client" in args:
        var index := args.find("--client") + 1
        join_game(args[index] if index < args.size() and not args[index].begins_with("--") else "127.0.0.1")
    else:
        label.text = "H: host   J: join localhost   WASD: move   Space: pulse"
    queue_redraw()

func host_game() -> void:
    var peer := ENetMultiplayerPeer.new()
    if peer.create_server(PORT, 8) != OK:
        label.text = "Cannot host: port busy"
        if test_mode: get_tree().quit(2)
        return
    multiplayer.multiplayer_peer = peer
    spawner.spawn(1)
    label.text = "Host :7777 — WASD / arrows; Space: pulse"
    print("HOST ready")

func join_game(ip: String) -> void:
    var peer := ENetMultiplayerPeer.new()
    if peer.create_client(ip, PORT) != OK:
        label.text = "Cannot connect"
        if test_mode: get_tree().quit(2)
        return
    multiplayer.multiplayer_peer = peer
    label.text = "Connecting…"

func _spawn_player(id: int) -> Node:
    var p := Node2D.new()
    p.set_script(PlayerScript)
    p.id = id
    p.name = str(id)
    p.position = Vector2(180 + (players.get_child_count() % 6) * 70, 260)
    # Server owns position and pulse; clients submit intentions only.
    p.set_multiplayer_authority(1)
    return p

func _peer_joined(id: int) -> void:
    if multiplayer.is_server():
        spawner.spawn(id)
        connected_once = true
        print("JOIN ", id)

func _peer_left(id: int) -> void:
    if not multiplayer.is_server(): return
    var p := players.get_node_or_null(str(id))
    if p: p.queue_free()
    directions.erase(id)
    last_input.erase(id)
    last_pulse.erase(id)
    print("LEAVE ", id)

func _connection_failed() -> void:
    label.text = "Connection failed"
    if test_mode: get_tree().quit(2)
    else: _disconnect()

func _disconnect() -> void:
    multiplayer.multiplayer_peer = null
    for p in players.get_children(): p.queue_free()

func _unhandled_key_input(event: InputEvent) -> void:
    if not event.is_pressed() or event.is_echo(): return
    if event is InputEventKey:
        if event.keycode == KEY_H and multiplayer.multiplayer_peer == null: host_game()
        if event.keycode == KEY_J and multiplayer.multiplayer_peer == null: join_game("127.0.0.1")
        if event.keycode == KEY_SPACE and multiplayer.multiplayer_peer != null: request_pulse.rpc_id(1)

@rpc("any_peer", "call_local", "unreliable_ordered")
func submit_input(direction: Vector2) -> void:
    if not multiplayer.is_server(): return
    var sender := multiplayer.get_remote_sender_id()
    if sender == 0: sender = 1
    if not is_instance_valid(players.get_node_or_null(str(sender))) or not direction.is_finite(): return
    directions[sender] = direction.limit_length(1.0)
    last_input[sender] = Time.get_ticks_msec()

@rpc("any_peer", "call_local", "reliable")
func request_pulse() -> void:
    if not multiplayer.is_server(): return
    var sender := multiplayer.get_remote_sender_id()
    if sender == 0: sender = 1
    var p = players.get_node_or_null(str(sender))
    if not p: return
    var now := Time.get_ticks_msec()
    if now - last_pulse.get(sender, -10000) < 1000: return
    last_pulse[sender] = now
    p.pulse = 1
    print("PULSE ", sender)
    await get_tree().create_timer(0.7).timeout
    if is_instance_valid(p): p.pulse = 0

func _physics_process(delta: float) -> void:
    if multiplayer.multiplayer_peer == null or multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED: return
    var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
    if Input.is_physical_key_pressed(KEY_A): direction.x -= 1
    if Input.is_physical_key_pressed(KEY_D): direction.x += 1
    if Input.is_physical_key_pressed(KEY_W): direction.y -= 1
    if Input.is_physical_key_pressed(KEY_S): direction.y += 1
    if test_mode and players.get_child_count() >= 2:
        test_elapsed += delta
        direction = Vector2.RIGHT if multiplayer.is_server() else Vector2.DOWN
        if test_elapsed > 0.4 and not did_pulse:
            did_pulse = true
            request_pulse.rpc_id(1)
    submit_input.rpc_id(1, direction.limit_length(1.0))
    if multiplayer.is_server():
        for p in players.get_children():
            var d: Vector2 = directions.get(p.id, Vector2.ZERO) if Time.get_ticks_msec() - last_input.get(p.id, -10000) < 300 else Vector2.ZERO
            p.position = (p.position + d * 150.0 * delta).clamp(Vector2(30,75),Vector2(770,465))
    if test_mode: _test_check()

func _test_check() -> void:
    if players.get_child_count() >= 2:
        var host = players.get_node_or_null("1")
        var other = null
        for p in players.get_children():
            if p.id != 1: other = p
        if host and other and host.position.x > 205 and other.position.y > 285 and host.pulse == 1 and other.pulse == 1 and not observed:
            observed = true
            print("PASS movement + two pulses peer=", multiplayer.get_unique_id())
        if not multiplayer.is_server() and observed and test_elapsed > 1.5:
            get_tree().quit(0)
    if multiplayer.is_server() and connected_once and players.get_child_count() == 1:
        print("PASS disconnect cleanup")
        get_tree().quit(0 if observed else 3)

func _draw() -> void:
    draw_rect(Rect2(15,65,770,420), Color(0.09,0.16,0.24))
    for i in range(40,770,40): draw_line(Vector2(i,65),Vector2(i,485),Color(0.15,0.23,0.30))
