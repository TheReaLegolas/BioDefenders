@tool
class_name DamageZone
extends Area2D
## A hazard that hurts pathogens standing in it, e.g. stomach acid (design doc 9.1).
## Rectangle centered on the node. Immune cells are not affected.

@export var size: Vector2 = Vector2(200, 120):
	set(value):
		size = value
		_rebuild()
@export var damage_type: StringName = DamageType.ACID
@export var damage_per_second: float = 2.0
@export var card_id: StringName = &"acid"
@export var color: Color = Color(0.75, 0.9, 0.3, 0.32)

var _tick := 0.0
var _bubbles: PackedVector2Array = []
var _phase := 0.0
var _announced := false

const TICK := 0.5


func _ready() -> void:
	collision_layer = 0
	collision_mask = PhysicsLayers.RED_UNITS
	monitorable = false
	_rebuild()
	for i in int(size.x * size.y / 1800.0):
		_bubbles.append(Vector2(randf_range(-0.5, 0.5) * size.x, randf_range(-0.5, 0.5) * size.y))
	if not Engine.is_editor_hint():
		body_entered.connect(func(body: Node) -> void:
			if body is Commander and not _announced:
				_announced = true
				EventBus.card_requested.emit(card_id))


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
	queue_redraw()


func _physics_process(delta: float) -> void:
	_phase += delta
	queue_redraw()
	if Engine.is_editor_hint():
		return
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = TICK
	for body in get_overlapping_bodies():
		var combatant := Combatant.of(body)
		if combatant and combatant.team == UnitTags.Team.RED:
			Damage.apply(combatant, DamageInfo.create(damage_per_second * TICK, damage_type))


func _draw() -> void:
	var rect := Rect2(-size * 0.5, size)
	var pool := StyleBoxFlat.new()
	pool.bg_color = color
	pool.set_corner_radius_all(int(minf(minf(size.x, size.y) * 0.25, 40.0)))
	pool.border_color = Color(color.darkened(0.3), 0.8)
	pool.set_border_width_all(2)
	pool.anti_aliasing = true
	pool.draw(get_canvas_item(), rect)
	for i in _bubbles.size():
		var p := _bubbles[i] + Vector2(0, -fmod(_phase * 12.0 + i * 7.0, 14.0))
		if rect.has_point(p):
			draw_arc(p, 2.0, 0.0, TAU, 8, Color(1, 1, 0.8, 0.6), 1.0)
