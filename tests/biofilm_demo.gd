extends Node
## Visual check: builds a biofilm under the skin on the wound route, with bacteria around it.
## Run with --write-movie to look at the slime area.

func _ready() -> void:
	DataLogger.save_enabled = false
	Sfx.enabled = false
	var scene: Node = load("res://maps/wound/wound_route.tscn").instantiate()
	add_child(scene)
	await get_tree().process_frame
	var route := get_tree().get_first_node_in_group(Route.GROUP) as Route
	var swarm := get_tree().get_first_node_in_group(SwarmManager.GROUP) as SwarmManager
	var under := route.regions[1]
	route.regions[0].set_state(Region.State.CAPTURED)
	route.front_index = 1
	route._refresh_gates()
	var spot := under.get_rect().get_center() + Vector2(-150, 60)
	swarm.commander.teleport(spot)
	swarm.teleport_army(spot)
	swarm.add_mutation(&"biofilm")
	await get_tree().create_timer(0.5).timeout
	swarm.commander.use_special()
	for i in 10:
		swarm.spawn_unit(swarm.config.form_slots[0], spot + Vector2.from_angle(i * 0.6) * randf_range(15, 50), false)
