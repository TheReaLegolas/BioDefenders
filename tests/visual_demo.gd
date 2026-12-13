extends Node
## Scripted demo for recording frames (movie writer) without a human at the keyboard:
##   Godot --path . --write-movie /tmp/demo/frame.png --fixed-fps 30 --quit-after 300 res://tests/visual_demo.tscn

const TEST_MAP := preload("res://maps/test/test_map.tscn")


func _ready() -> void:
	var map: Node2D = TEST_MAP.instantiate()
	add_child(map)
	var swarm: SwarmManager = map.get_node("Swarm")
	var commander: Commander = map.get_node("Entities/Commander")
	await _wait(1.0)
	Input.action_press("move_right")
	await _wait(1.2)
	Input.action_release("move_right")
	# Throw a mix of forms at the nearest targets.
	var targets := [map.get_node("Entities/Target1"), map.get_node("Entities/Target3"), map.get_node("Entities/Target2")]
	for i in 12:
		swarm.select_slot(i % 3)
		swarm.throw_selected((targets[i % 3] as Node2D).global_position)
		await _wait(0.15)
	await _wait(1.5)
	commander.melee()
	await _wait(0.6)
	Input.action_press("whistle")
	await _wait(1.0)
	Input.action_release("whistle")
	await _wait(2.0)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
