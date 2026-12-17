@tool
class_name Wall
extends StaticBody2D
## A rectangle that blocks walking. With blocks_throws on, it is a region edge:
## thrown units can't fly over it. Without it, it is a low obstacle units can be thrown over.
## Origin is the rectangle's center. Placeholder drawing until real tiles exist.

@export var size: Vector2 = Vector2(64, 32):
	set(value):
		size = value
		_rebuild()
@export var blocks_throws: bool = false:
	set(value):
		blocks_throws = value
		_rebuild()


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_node_ready() and not is_inside_tree():
		return
	var shape_node := get_node_or_null("Shape") as CollisionShape2D
	if shape_node == null:
		shape_node = CollisionShape2D.new()
		shape_node.name = "Shape"
		add_child(shape_node)
	var rect := RectangleShape2D.new()
	rect.size = size
	shape_node.shape = rect
	collision_layer = PhysicsLayers.WORLD | (PhysicsLayers.THROW_BLOCK if blocks_throws else 0)
	collision_mask = 0
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(-size * 0.5, size)
	var base := Color(0.42, 0.12, 0.2) if blocks_throws else Color(0.74, 0.4, 0.46)
	var radius := int(clampf(minf(size.x, size.y) * 0.3, 3.0, 14.0))
	var box := StyleBoxFlat.new()
	box.bg_color = base
	box.set_corner_radius_all(radius)
	box.border_color = base.darkened(0.45)
	box.set_border_width_all(1)
	box.shadow_color = Color(0, 0, 0, 0.22)
	box.shadow_size = 3
	box.shadow_offset = Vector2(0, 3)
	box.anti_aliasing = true
	box.draw(get_canvas_item(), rect)
	# Lit top edge for the 3/4 view.
	var top := StyleBoxFlat.new()
	top.bg_color = base.lightened(0.22)
	top.set_corner_radius_all(radius)
	top.draw(get_canvas_item(), Rect2(rect.position + Vector2(2, 1), Vector2(size.x - 4, minf(7.0, size.y * 0.4))))
	# Fleshy speckles.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(int(position.x), int(position.y)))
	for i in int(size.x * size.y / 900.0):
		var p := rect.position + Vector2(rng.randf_range(4, size.x - 4), rng.randf_range(8, size.y - 4))
		draw_circle(p, rng.randf_range(1.0, 3.0), Color(base.darkened(0.15), 0.6))
