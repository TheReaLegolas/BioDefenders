extends Control
## Top-of-screen front line: one box per region with its control bar.
## Purple = captured, orange = fighting there, blue = still the body's.

var route: Route

const BOX := Vector2(118, 12)
const GAP := 22.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	EventBus.region_control_changed.connect(func(_id: StringName, _c: float) -> void: queue_redraw())
	EventBus.region_state_changed.connect(func(_id: StringName, _s: int) -> void: queue_redraw())
	EventBus.front_changed.connect(func(_id: StringName) -> void: queue_redraw())
	EventBus.act_started.connect(func(_a: int) -> void: queue_redraw())
	custom_minimum_size = Vector2(0, 34)


func _draw() -> void:
	if route == null or route.regions.is_empty():
		return
	var shown := visible_regions()
	var n := shown.size()
	var total := n * BOX.x + (n - 1) * GAP
	var x := (size.x - total) * 0.5
	var font := get_theme_default_font()
	if shown.size() < route.regions.size():
		var act_text := "Act %d/3" % route.front_region().act
		draw_string_outline(font, Vector2(x - 70, 28), act_text, HORIZONTAL_ALIGNMENT_LEFT, 64, 12, 4, Color.BLACK)
		draw_string(font, Vector2(x - 70, 28), act_text, HORIZONTAL_ALIGNMENT_LEFT, 64, 12, Color(1.0, 0.9, 0.6))
	for region in shown:
		var rect := Rect2(Vector2(x, 18), BOX)
		var fill := Color(0.62, 0.32, 0.82)
		var border := Color(0.35, 0.55, 0.95)
		match region.state:
			Region.State.CAPTURED:
				border = Color(0.75, 0.45, 0.95)
			Region.State.CONTESTED:
				border = Color(1.0, 0.65, 0.3)
		var is_front := region.index == route.front_index
		draw_rect(rect, Color(0.1, 0.06, 0.12, 0.85))
		draw_rect(Rect2(rect.position, Vector2(rect.size.x * region.control / 100.0, rect.size.y)), fill)
		draw_rect(rect, border, false, 2.0 if is_front else 1.0)
		var name_text := region.display_name + ("  %d%%" % int(region.control))
		var text_color := Color.WHITE if is_front or region.state == Region.State.CAPTURED else Color(1, 1, 1, 0.6)
		draw_string_outline(font, Vector2(x, 13), name_text, HORIZONTAL_ALIGNMENT_LEFT, BOX.x, 11, 4, Color.BLACK)
		draw_string(font, Vector2(x, 13), name_text, HORIZONTAL_ALIGNMENT_LEFT, BOX.x, 11, text_color)
		x += BOX.x
		if region != shown[-1]:
			var gate_open := false
			for gate in route.gates:
				if gate.from_index == region.index and gate.is_open:
					gate_open = true
			var c := Color(1, 1, 1, 0.8) if gate_open else Color(1, 1, 1, 0.25)
			var mid := Vector2(x + GAP * 0.5, rect.get_center().y)
			draw_line(mid + Vector2(-5, -4), mid + Vector2(1, 0), c, 2.0)
			draw_line(mid + Vector2(-5, 4), mid + Vector2(1, 0), c, 2.0)
		x += GAP


## The areas of the front's act (all of them on routes without acts).
func visible_regions() -> Array[Region]:
	var act := route.front_region().act
	var result: Array[Region] = []
	for region in route.regions:
		if region.act == act:
			result.append(region)
	return result
