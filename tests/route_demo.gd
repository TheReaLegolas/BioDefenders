extends Node
## Scripted droplet-route run for recording frames:
##   Godot --path . --write-movie <dir>/f.png --fixed-fps 30 --quit-after 900 res://tests/route_demo.tscn -- --test

const ROUTE := preload("res://maps/droplet/droplet_route.tscn")


func _ready() -> void:
	DataLogger.save_enabled = false
	GameState.participant_code = "T-1"
	var scene: Node2D = ROUTE.instantiate()
	add_child(scene)
	var swarm: SwarmManager = scene.get_node("Swarm")
	var commander: Commander = scene.get_node("Route/Commander")
	var nose: Region = scene.get_node("Route").regions[0]
	for i in 14:
		swarm.spawn_unit(swarm.config.form_slots[0], commander.global_position + Vector2(randf_range(-30, 30), randf_range(-30, 30)))
	await _wait(1.0)
	Input.action_press("move_right")
	await _wait(1.5)
	Input.action_release("move_right")
	var cells := nose.cells.duplicate()
	cells.sort_custom(func(a: HostCell, b: HostCell) -> bool:
		return a.global_position.distance_to(commander.global_position) < b.global_position.distance_to(commander.global_position))
	for i in 8:
		swarm.throw_selected(cells[i % 5].global_position)
		await _wait(0.2)
	await _wait(6.0)
	Input.action_press("whistle")
	await _wait(1.0)
	Input.action_release("whistle")
	Input.action_press("region_map")
	await _wait(0.1)
	Input.action_release("region_map")
	await _wait(3.0)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
