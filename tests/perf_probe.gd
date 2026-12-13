extends Node
## Speed check in real time: --scene=<path> [--units=N]. Fills the army to N, prints the frame
## rate every second for 20 s, then the lowest and average.

var _samples: Array[float] = []
var _label: Label


func _ready() -> void:
	var path := "res://maps/droplet/droplet_route.tscn"
	var units := 100
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--scene="):
			path = arg.trim_prefix("--scene=")
		elif arg.begins_with("--units="):
			units = int(arg.trim_prefix("--units="))
	var scene: Node = load(path).instantiate()
	add_child(scene)
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_label = UiKit.label("Speed check: building a 100-unit army...", 22, Color(1, 1, 0.6))
	_label.position = Vector2(220, 230)
	layer.add_child(_label)
	await get_tree().create_timer(1.0).timeout
	var swarm := get_tree().get_first_node_in_group(SwarmManager.GROUP) as SwarmManager
	if swarm:
		var at: Vector2 = swarm.units[0].global_position if not swarm.units.is_empty() else Vector2(200, 360)
		while swarm.units.size() < units:
			swarm.spawn_unit(swarm.config.form_slots[0], at + Vector2(randf_range(-60, 60), randf_range(-60, 60)), false)
	for i in 20:
		await get_tree().create_timer(1.0).timeout
		_samples.append(Engine.get_frames_per_second())
		print("fps ", Engine.get_frames_per_second(), " units ", swarm.units.size() if swarm else 0)
		_label.text = "Speed check: %d FPS now   (%d s left)" % [Engine.get_frames_per_second(), 19 - i]
	var total := 0.0
	for s in _samples:
		total += s
	print("PERF %s units=%d min=%d avg=%d" % [path.get_file(), units, int(_samples.min()), int(total / _samples.size())])
	_label.text = "Result: average %d FPS, lowest %d FPS" % [int(total / _samples.size()), int(_samples.min())]
	if not OS.has_feature("web"):
		get_tree().quit()
