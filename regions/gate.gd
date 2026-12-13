@tool
class_name Gate
extends Wall
## The passage between region `from_index` and the next one.
## Closed (blocks walking and throwing) until region `from_index` is captured.

@export var from_index: int = 0

var is_open: bool = false


func _ready() -> void:
	blocks_throws = true
	super._ready()
	set_open(false)


func set_open(value: bool) -> void:
	is_open = value
	collision_layer = 0 if value else (PhysicsLayers.WORLD | PhysicsLayers.THROW_BLOCK)
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(-size * 0.5, size)
	if is_open:
		# Faint outline of the opened membrane.
		draw_rect(rect, Color(0.55, 0.2, 0.3, 0.25), false, 1.0)
		return
	draw_rect(rect, Color(0.62, 0.22, 0.38))
	var stripe := Color(0.8, 0.4, 0.55)
	var y := rect.position.y
	while y < rect.end.y:
		draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y + 6.0), stripe, 1.0)
		y += 8.0
