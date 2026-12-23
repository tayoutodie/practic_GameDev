extends SceneTree

var failures := 0

func check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		printerr("FAIL: ", message)
		failures += 1

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	change_scene_to_file("res://Scenes/Main.tscn")
	await frames(5)
	var player := current_scene.get_node("Player") as Area2D
	var anim := player.get_node("AnimatedSprite2D") as AnimatedSprite2D
	var origin := player.position
	Input.action_press("move_right")
	await frames(20)
	Input.action_release("move_right")
	var x_dist := player.position.distance_to(origin)
	check(x_dist > 30, "horizontal movement")
	player.call("Start", origin)
	await frames(3)
	Input.action_press("move_right")
	Input.action_press("move_up")
	await frames(20)
	Input.action_release("move_right")
	Input.action_release("move_up")
	var diagonal_dist := player.position.distance_to(origin)
	check(absf(diagonal_dist - x_dist) < 5, "diagonal speed normalization")
	await frames(3)
	check(anim.animation == &"idle", "idle animation")
	player.call("Start", origin)
	Input.action_press("move_up")
	await frames(5)
	check(anim.animation == &"up", "vertical animation")
	Input.action_release("move_up")
	player.position = Vector2(240,335)
	await frames(6)
	check(not player.visible, "body_entered hides player")
	check((current_scene.get_node("CanvasLayer/Status") as Label).text.contains("Столкновение"), "custom Hit signal updates UI")
	player.call("Start", origin)
	await frames(4)
	check(player.visible and player.position == origin, "restart resets position and visibility")
	quit(failures)
