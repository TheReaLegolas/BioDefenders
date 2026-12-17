extends Camera2D
## Follows the commander (as its child, with smoothing) and leans a little toward the mouse,
## so you see more of where you are aiming.

@export var lookahead: float = 0.25
@export var max_lookahead: float = 90.0
@export var lean_speed: float = 6.0

var _lean := Vector2.ZERO
var _shake := 0.0


func _ready() -> void:
	EventBus.screen_shake.connect(func(strength: float) -> void: _shake = maxf(_shake, strength))


func _process(delta: float) -> void:
	# Mouse offset from the screen center (screen space, so moving the camera can't feed back).
	var from_center := get_viewport().get_mouse_position() - get_viewport_rect().size * 0.5
	var wanted := (from_center * lookahead).limit_length(max_lookahead)
	_lean = _lean.lerp(wanted, 1.0 - exp(-lean_speed * delta))
	var jitter := Vector2.ZERO
	if _shake > 0.1:
		jitter = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake
		_shake = lerpf(_shake, 0.0, 1.0 - exp(-8.0 * delta))
	offset = _clamp_to_limits(_lean) + jitter


## Godot adds `offset` after applying the camera limits, so the lean could show past the map
## edge. Keep the leaned view inside the limits.
func _clamp_to_limits(lean: Vector2) -> Vector2:
	var half := get_viewport_rect().size * 0.5 / zoom
	var low := Vector2(limit_left, limit_top) + half
	var high := Vector2(limit_right, limit_bottom) - half
	if low.x > high.x or low.y > high.y:
		return lean
	var center := global_position.clamp(low, high)
	return lean.clamp(low - center, high - center)
