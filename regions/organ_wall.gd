class_name OrganWall
extends StaticBody2D
## The outer edge of a body-shaped map: a closed outline that blocks walking and throwing.
## Drawn as a band of darker tissue along the outline.

## Closed outline in global coordinates (the node itself stays at the origin).
@export var boundary: PackedVector2Array = PackedVector2Array():
	set(value):
		boundary = value
		_rebuild()
@export var color: Color = Color(0.42, 0.12, 0.2)

const BAND := 28.0


func _ready() -> void:
	z_index = -9 # above the floors, below everything that moves
	z_as_relative = false
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	collision_layer = PhysicsLayers.WORLD | PhysicsLayers.THROW_BLOCK
	collision_mask = 0
	var shape := get_node_or_null("Shape") as CollisionPolygon2D
	if shape == null:
		shape = CollisionPolygon2D.new()
		shape.name = "Shape"
		shape.build_mode = CollisionPolygon2D.BUILD_SEGMENTS
		add_child(shape)
	var closed := boundary.duplicate()
	if not closed.is_empty():
		closed.append(closed[0])
	shape.polygon = closed
	queue_redraw()


func _draw() -> void:
	if boundary.size() < 3:
		return
	var closed := boundary.duplicate()
	closed.append(closed[0])
	draw_polyline(closed, color, BAND, true)
	draw_polyline(closed, color.lightened(0.25), 3.0, true)
