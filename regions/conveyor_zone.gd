@tool
class_name ConveyorZone
extends MucusZone
## The mucus escalator: cilia lining the windpipe beat mucus (and anything caught in it)
## steadily up toward the throat, where it is swallowed. A steady push along `flow` with only a
## little slow-down. Drawn as rows of beating cilia.


func _init() -> void:
	slow = 0.85
	flow = Vector2(0, -40)
	card_id = &"escalator"
	fill_color = Color(0.9, 0.82, 0.55, 0.28)
	line_color = Color(0.75, 0.6, 0.3, 0.8)


func _draw() -> void:
	var rect := Rect2(-size * 0.5, size)
	draw_rect(rect, fill_color)
	var dir := flow.normalized() if flow != Vector2.ZERO else Vector2.UP
	var side := dir.orthogonal()
	var step := 14.0
	var beat := sin(_phase * TAU) * 4.0
	# Cilia: short hairs along both long edges, leaning with the flow.
	var along := absf(rect.size.dot(dir.abs()))
	for edge in [-1.0, 1.0]:
		var base: Vector2 = side * (absf(rect.size.dot(side.abs())) * 0.5 - 4.0) * edge
		var t := -along * 0.5 + 6.0
		while t < along * 0.5 - 6.0:
			var root: Vector2 = base + dir * t
			draw_line(root, root - side * edge * 10.0 + dir * (5.0 + beat), line_color, 1.5)
			t += step
	# Moving bands of mucus show which way it flows.
	for k in 4:
		var t2 := fposmod(_phase + k / 4.0, 1.0) * along - along * 0.5
		var c := dir * t2
		draw_line(c - side * rect.size.x * 0.3, c + side * rect.size.x * 0.3, Color(line_color, 0.35), 3.0)
