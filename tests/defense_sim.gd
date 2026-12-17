extends Node
## Balance: how long until a passive player loses a defense match?
##   Godot --headless --fixed-fps 60 --path . res://tests/defense_sim.tscn -- --test --route=droplet


func _ready() -> void:
	DataLogger.save_enabled = false
	var id := "droplet"
	var antibiotic_at := -1.0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--route="):
			id = arg.trim_prefix("--route=")
		if arg.begins_with("--antibiotic="):
			antibiotic_at = float(arg.trim_prefix("--antibiotic="))
	var scene: Node2D = load("res://maps/defense/%s_defense.tscn" % id).instantiate()
	add_child(scene)
	var route: Route = scene.get_node("Route")
	var pathogen: PathogenAI = scene.get_node("Pathogen")
	EventBus.match_ended.connect(func(result: StringName, reason: StringName) -> void:
		print("END t=%.0fs day=%d result=%s reason=%s" % [GameState.match_time, GameState.day, result, reason])
		get_tree().quit())
	EventBus.region_captured.connect(func(region_id: StringName) -> void:
		print("  t=%.0fs pathogen took %s" % [GameState.match_time, region_id]))
	var defense: DefenseController = scene.get_node("Defense")
	while true:
		for i in 600:
			await get_tree().physics_frame
			if antibiotic_at >= 0.0 and GameState.match_time >= antibiotic_at:
				antibiotic_at = -1.0
				defense.give_antibiotic()
				print("  t=%.0fs antibiotic given" % GameState.match_time)
		var controls := []
		for r in route.regions:
			controls.append(int(r.control))
		print("t=%4.0fs control=%s pathogen units=%d" % [GameState.match_time, controls, pathogen.swarm.units.size()])
		if GameState.match_time > 900:
			print("no end after 900s")
			get_tree().quit()
