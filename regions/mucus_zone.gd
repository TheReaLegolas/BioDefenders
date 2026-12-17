@tool
class_name MucusZone
extends Area2D
## Mucus + cilia (design doc 9.1): slows pathogens and sweeps them along `flow`
## (outward, the way cilia move mucus). Immune cells are not affected.
## Rectangle centered on the node.

@export var size: Vector2 = Vector2(200, 120):
	set(value):
		size = value
		_rebuild()
## Direction and speed (px/s) of the sweep.
@export var flow: Vector2 = Vector2(-30, 0)
## Speed multiplier for pathogens inside.
@export_range(0.1, 1.0) var slow: float = 0.55
## Card and radio line the first time the commander enters (blood flow uses its own).
@export var card_id: StringName = &"mucus"
@export var fill_color: Color = Color(0.78, 0.85, 0.45, 0.35)
@export var line_color: Color = Color(0.55, 0.65, 0.25, 0.8)

var _phase := 0.0
var _announced := false
var _swarm: SwarmManager


func _ready() -> void:
	collision_layer = 0
	collision_mask = PhysicsLayers.RED_UNITS
	monitorable = false
	_rebuild()
	if not Engine.is_editor_hint():
		body_entered.connect(func(body: Node) -> void:
			if body is Commander and not _announced:
				_announced = true
				EventBus.card_requested.emit(card_id)
				EventBus.radio.emit(Texts.get_text("radio." + String(card_id))))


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
	if _swarm == null and not Engine.is_editor_hint():
		_swarm = get_tree().get_first_node_in_group(SwarmManager.GROUP) as SwarmManager
	_phase = fmod(_phase + delta * flow.length() / 16.0, 1.0)
	queue_redraw()
	if Engine.is_editor_hint():
		return
	# Neuraminidase (flu mutation) lets the virus slip through: less sweep, less slow-down.
	var grip := _swarm.mucus_multiplier if is_instance_valid(_swarm) else 1.0
	for body in get_overlapping_bodies():
		if body.has_method("apply_zone"):
			body.apply_zone(flow * grip, 1.0 - (1.0 - slow) * grip)


func _draw() -> void:
	var rect := Rect2(-size * 0.5, size)
	# A slimy pool: rounded, with a glossy rim and a few bubbles.
	var pool := StyleBoxFlat.new()
	pool.bg_color = fill_color
	pool.set_corner_radius_all(int(minf(minf(size.x, size.y) * 0.25, 40.0)))
	pool.border_color = Color(line_color, 0.55)
	pool.set_border_width_all(2)
	pool.anti_aliasing = true
	pool.draw(get_canvas_item(), rect)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(int(position.x), int(position.y)))
	for i in int(size.x * size.y / 2500.0):
		var p := rect.position + Vector2(rng.randf_range(12, size.x - 12), rng.randf_range(12, size.y - 12))
		var r := rng.randf_range(1.5, 4.0)
		draw_circle(p, r, Color(1, 1, 1, 0.16))
		draw_arc(p, r, PI * 1.1, PI * 1.6, 5, Color(1, 1, 1, 0.45), 1.0)
	# Moving chevrons show the sweep direction.
	if flow == Vector2.ZERO:
		return
	var dir := flow.normalized()
	var side := dir.orthogonal()
	var spacing := 24.0
	var cols := int(size.x / spacing)
	var rows := int(size.y / spacing)
	for cx in cols:
		for cy in rows:
			var base := rect.position + Vector2((cx + 0.5) * spacing, (cy + 0.5) * spacing)
			var p := base + dir * (_phase - 0.5) * spacing
			draw_line(p, p - dir * 4.0 + side * 3.0, line_color, 1.0)
			draw_line(p, p - dir * 4.0 - side * 3.0, line_color, 1.0)
