extends Node
## Balance check, no immune cells: how fast does the army take a region on its own?
##   Godot --headless --path . res://tests/balance_sim.tscn -- --test --route=mosquito --region=2 --form=1 --units=20


func _ready() -> void:
	DataLogger.save_enabled = false
	var args := {"route": "mosquito", "region": "2", "form": "1", "units": "20"}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and "=" in arg:
			var kv := arg.trim_prefix("--").split("=")
			args[kv[0]] = kv[1]
	var scene: Node2D = load(Routes.get_route(StringName(args.route)).scene).instantiate()
	add_child(scene)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var swarm: SwarmManager = scene.get_node("Swarm")
	var director: BodyDirector = scene.get_node("Body")
	var region: Region = scene.get_node("Route").regions[int(args.region)]
	director.set_physics_process(false)
	for u in director.units.duplicate():
		u.queue_free()
	for u in swarm.units.duplicate():
		swarm.consume_unit(u)
	var stats := swarm.config.form_slots[int(args.form)]
	swarm.unlock_form(stats.form)
	var c := region.get_rect().get_center()
	for i in int(args.units):
		swarm.spawn_unit(stats, c + Vector2(randf_range(-200, 200), randf_range(-150, 150)), false)
	var best := 0.0
	for second in 120:
		for f in 60:
			await get_tree().physics_frame
		region.update_control()
		best = maxf(best, region.control)
		if second % 10 == 9:
			print("t=%3ds control=%5.1f units=%d" % [second + 1, region.control, swarm.units.size()])
		if region.control >= 100.0:
			print("captured at t=%ds" % (second + 1))
			break
	print("best control %.1f" % best)
	get_tree().quit()
