extends Node
## Scripted food-route run for recording frames:
##   Godot --path . --write-movie <dir>/f.png --fixed-fps 30 --quit-after 900 res://tests/food_demo.tscn -- --test

const ROUTE := preload("res://maps/food/food_route.tscn")


func _ready() -> void:
	DataLogger.save_enabled = false
	GameState.participant_code = "T-1"
	var scene: Node2D = ROUTE.instantiate()
	add_child(scene)
	var swarm: SwarmManager = scene.get_node("Swarm")
	var commander: Commander = scene.get_node("Route/Commander")
	var route: Route = scene.get_node("Route")
	for i in 16:
		var stats := swarm.config.form_slots[i % 2]
		swarm.spawn_unit(stats, commander.global_position + Vector2(randf_range(-30, 30), randf_range(-30, 30)))
	await _wait(1.0)
	var mouth := route.regions[0]
	var exit_center := mouth.global_position + mouth.exit_rect.get_center()
	for i in 12:
		swarm.throw_selected(exit_center + Vector2(randf_range(-30, 30), randf_range(-40, 40)))
		await _wait(0.15)
	await _wait(2.0)
	# Jump ahead to the small intestine to show colonies.
	var small := route.regions[2]
	commander.teleport(small.global_position + Vector2(200, 360))
	swarm.teleport_army(commander.global_position)
	await _wait(1.0)
	for i in 8:
		swarm.throw_selected(commander.global_position + Vector2(140, randf_range(-120, 120)))
		await _wait(0.2)
	await _wait(1.5)
	for i in 4:
		swarm.spawn_unit(swarm.config.form_slots[0], commander.global_position)
	swarm.unlock_form(&"biofilm")
	commander.use_special()
	await _wait(8.0)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
