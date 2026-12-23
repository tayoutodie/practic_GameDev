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
	change_scene_to_file("res://Scenes/MainMenu.tscn")
	await frames(5)
	check(current_scene.name == &"MainMenu", "menu entry")
	current_scene.get_node("Panel/Start").pressed.emit()
	await frames(7)
	var main := current_scene
	check(main.name == &"Main", "start button transitions to game")
	if main.name != &"Main":
		quit(1)
		return
	var player := main.get_node("Player") as CharacterBody2D
	check(player.get("Health") == 100, "initial health")
	var origin := player.position
	Input.action_press("move_left")
	await frames(60)
	Input.action_release("move_left")
	check(player.position.x < origin.x and player.position.x >= 47, "player moves and collides with wall tiles")
	player.position = Vector2(128,208) # coin at grid (3,3)
	await frames(10)
	check(player.get("Coins") == 1 and player.get("Score") == 10, "coin signal and score")
	player.position = Vector2(320,240) # spikes (9,4)
	await frames(10)
	check(player.get("Health") == 80, "spike contact causes 20 damage")
	player.call("TakeDamage",10)
	check(player.get("Health") == 80, "invulnerability blocks rapid repeat damage")
	await create_timer(0.9).timeout
	player.position = Vector2(256,464) # acid (7,11)
	await frames(10)
	check(player.get("Health") == 75, "acid causes 5 damage")
	player.position = Vector2(512,464) # speed (15,11)
	await frames(10)
	check(float(player.get("BoostRemaining")) > 4, "speed pickup activates timer")
	player.position = Vector2(192,400) # health (5,9)
	await frames(10)
	check(player.get("Health") == 95, "health pickup restores 20 HP")
	player.position = Vector2(480,208) # shield (14,3)
	await frames(10)
	check(player.get("Shield") == 30, "shield pickup")
	await create_timer(0.9).timeout
	player.position = Vector2(704,368) # power (21,8)
	await frames(10)
	check(player.get("Power") == 2, "power pickup")
	player.call("TakeDamage",10)
	check(player.get("Shield") == 20 and player.get("Health") == 95, "shield absorbs damage before health")
	var follow := main.get_node("PatrolRoute").get_child(0) as PathFollow2D
	var progress := follow.progress
	await frames(12)
	check(follow.progress != progress, "patrol follows path")
	await create_timer(0.9).timeout
	var guard := main.get_node("Guard") as CharacterBody2D
	player.position = guard.position + Vector2(30,0)
	await frames(10)
	check(player.get("Shield") == 10, "standing enemy attack zone")
	var crate := main.get_node("Crate") as RigidBody2D
	var crate_x := crate.position.x
	player.position = crate.position - Vector2(28,0)
	Input.action_press("move_right")
	await frames(25)
	Input.action_release("move_right")
	check(crate.position.x > crate_x, "rigid crate moves with player impulse")
	var pool := main.get_node("BulletPool")
	var available: int = pool.get("Available")
	pool.call("Fire", Vector2(100,140),Vector2.RIGHT,1)
	check(pool.get("Available") == available-1,"pool issues cached projectile")
	await create_timer(1.0).timeout
	check(pool.get("Available") == available,"projectile returns to pool")
	await process_frame
	main.get_node("Hud").emit_signal("PauseRequested")
	await frames(3)
	check(paused,"pause signal pauses tree")
	await process_frame
	main.get_node("Hud").emit_signal("PauseRequested")
	await frames(3)
	check(not paused,"resume unpauses tree")
	for i in 7:
		player.call("AddCoin")
	await frames(8)
	check(current_scene.name == &"GameOver","win transitions to result")
	check(current_scene.get_node("Panel/Title").text == "ПОБЕДА!", "result records victory")
	current_scene.get_node("Panel/Retry").pressed.emit()
	await frames(8)
	player=current_scene.get_node("Player")
	player.call("TakeDamage",100)
	await frames(8)
	check(current_scene.name == &"GameOver" and current_scene.get_node("Panel/Title").text == "ПОРАЖЕНИЕ", "death transitions to defeat")
	quit(failures)
