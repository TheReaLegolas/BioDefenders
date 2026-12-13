@tool
extends Node2D
## Placeholder floor: tissue-colored rectangle with a faint grid.

@export var size: Vector2 = Vector2(1600, 960):
	set(value):
		size = value
		queue_redraw()
@export var cell: float = 32.0


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.96, 0.78, 0.76))
	var line := Color(0.88, 0.66, 0.66)
	var x := 0.0
	while x <= size.x:
		draw_line(Vector2(x, 0), Vector2(x, size.y), line, 1.0)
		x += cell
	var y := 0.0
	while y <= size.y:
		draw_line(Vector2(0, y), Vector2(size.x, y), line, 1.0)
		y += cell
