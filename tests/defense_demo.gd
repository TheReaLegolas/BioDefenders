extends Node
## Records the start of a defense match:
##   Godot --path . --write-movie <dir>/f.png --fixed-fps 30 --quit-after 450 res://tests/defense_demo.tscn -- --test


func _ready() -> void:
	DataLogger.save_enabled = false
	GameState.participant_code = "T-1"
	var scene: Node2D = load("res://maps/defense/droplet_defense.tscn").instantiate()
	add_child(scene)
	var immune: SwarmManager = scene.get_node("Swarm")
	var route: Route = scene.get_node("Route")
	await _wait(1.0)
	Input.action_press("move_right")
	await _wait(1.5)
	Input.action_release("move_right")
	var nose := route.regions[0]
	for c in nose.cells:
		if c.is_infected():
			for i in 6:
				immune.throw_selected(c.global_position)
				await _wait(0.15)
			break
	var defense: DefenseController = scene.get_node("Defense")
	defense.toggle_fever()
	await _wait(10.0)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
