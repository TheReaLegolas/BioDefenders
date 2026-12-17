extends Node2D
## Reticle where the next throw will land. Turns red when a region edge blocks the throw.
## top_level = true in the scene, so it ignores the commander's transform.

@onready var commander: Commander = get_parent()


func _process(_delta: float) -> void:
	global_position = commander.aim_landing
	queue_redraw()


func _draw() -> void:
	var color := Color(1.0, 0.35, 0.3) if commander.aim_blocked else Color(1.0, 1.0, 1.0, 0.9)
	draw_arc(Vector2.ZERO, 6.0, 0.0, TAU, 16, color, 1.0)
	draw_line(Vector2(-9, 0), Vector2(-3, 0), color, 1.0)
	draw_line(Vector2(3, 0), Vector2(9, 0), color, 1.0)
	draw_line(Vector2(0, -9), Vector2(0, -3), color, 1.0)
	draw_line(Vector2(0, 3), Vector2(0, 9), color, 1.0)
