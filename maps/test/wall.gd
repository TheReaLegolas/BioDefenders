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
	var base := Color(0.42, 0.12, 0.2) if blocks_throws else Color(0.78, 0.45, 0.5)
	draw_rect(rect, base)
	# Lighter top strip suggests the 3/4 view.
	draw_rect(Rect2(rect.position, Vector2(size.x, minf(6.0, size.y))), base.lightened(0.25))
	draw_rect(rect, base.darkened(0.4), false, 1.0)
