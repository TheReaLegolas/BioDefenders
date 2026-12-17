extends Node
## Plays the start of any route for recording frames:
##   Godot --path . --write-movie <dir>/f.png --fixed-fps 30 --quit-after 600 res://tests/any_route_demo.tscn -- --test --route=hands


func _ready() -> void:
	DataLogger.save_enabled = false
	GameState.participant_code = "T-1"
	var id := "droplet"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--route="):
			id = arg.trim_prefix("--route=")
	var scene: Node2D = load(Routes.get_route(StringName(id)).scene).instantiate()
	add_child(scene)
	var swarm: SwarmManager = scene.get_node("Swarm")
	var first: Region = scene.get_node("Route").regions[0]
	await _wait(1.0)
	Input.action_press("move_right")
	await _wait(2.2)
	Input.action_release("move_right")
	var target := first.global_position + first.exit_rect.get_center()
	for i in 12:
		swarm.throw_selected(target + Vector2(randf_range(-30, 30), randf_range(-50, 50)))
		await _wait(0.15)
	await _wait(1.5)
	var events := scene.get_node_or_null("Route/Events")
	if events and events.has_method("touch_face"):
		events.touch_face()
		await _wait(2.0)
		events.wash()
	await _wait(6.0)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
