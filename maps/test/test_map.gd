extends Node2D
## Test arena for step 1. Spawns the starting army around the commander.
## Left half and right half are separate "regions": the dark wall between them is a region
## edge (can't throw across it, walk through the gap). Light blocks are low obstacles.

## Starting units per form slot (same order as the SwarmConfig's form_slots).
@export var start_counts: Array[int] = [20, 8, 6]

@onready var swarm: SwarmManager = $Swarm
@onready var commander: Commander = $Entities/Commander


func _ready() -> void:
	# Keep the camera inside the map.
	var camera: Camera2D = commander.get_node("Camera")
	var floor_size: Vector2 = $Floor.size
	camera.limit_left = -32
	camera.limit_top = -32
	camera.limit_right = int(floor_size.x) + 32
	camera.limit_bottom = int(floor_size.y) + 32

	var slots := swarm.config.form_slots
	for slot in mini(slots.size(), start_counts.size()):
		for i in start_counts[slot]:
			var offset := Vector2.from_angle(randf() * TAU) * randf_range(10.0, 40.0)
			swarm.spawn_unit(slots[slot], commander.global_position + offset)
