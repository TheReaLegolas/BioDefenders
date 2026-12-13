extends Camera2D
## Follows the commander (as its child, with smoothing) and leans a little toward the mouse,
## so you see more of where you are aiming.

@export var lookahead: float = 0.25
@export var max_lookahead: float = 90.0
@export var lean_speed: float = 6.0


func _process(delta: float) -> void:
	# Mouse offset from the screen center (screen space, so moving the camera can't feed back).
	var from_center := get_viewport().get_mouse_position() - get_viewport_rect().size * 0.5
	var wanted := (from_center * lookahead).limit_length(max_lookahead)
	offset = offset.lerp(wanted, 1.0 - exp(-lean_speed * delta))
