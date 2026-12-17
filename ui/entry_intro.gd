class_name EntryIntro
extends Node2D
## A two-second entry moment at match start (design doc 10.1: "short entry animation"):
## particles fly in from off-screen and land on the army, and a banner says how you got in.
## The game never pauses for it.

const DURATION := 1.4
const COUNT := 26

var color: Color = Color(0.7, 0.85, 1.0, 0.85)
var _time := 0.0
var _starts: PackedVector2Array = []
var _delays: PackedFloat32Array = []


static func play(parent: Node, at: Vector2, route_id: StringName, tint: Color) -> EntryIntro:
	var intro := EntryIntro.new()
	intro.global_position = at
	intro.color = tint
	intro.z_index = 40
	parent.add_child(intro)
	var key := "entry." + String(route_id)
	if Texts.has(key):
		EventBus.radio.emit(Texts.get_text(key))
	return intro


func _ready() -> void:
	for i in COUNT:
		_starts.append(Vector2(-560 + randf_range(-80, 80), randf_range(-260, 260)))
		_delays.append(randf_range(0.0, 0.5))


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _time > DURATION + 0.6:
		queue_free()


func _draw() -> void:
	for i in COUNT:
		var t := clampf((_time - _delays[i]) / (DURATION - 0.5), 0.0, 1.0)
		if t <= 0.0 or t >= 1.0:
			continue
		var eased := 1.0 - pow(1.0 - t, 3.0)
		var p := _starts[i].lerp(Vector2.ZERO, eased) + Vector2(0, -sin(t * PI) * 60.0)
		var r := 3.0 + 3.0 * (1.0 - t)
		draw_circle(p, r, color)
		draw_circle(p + Vector2(-r * 0.3, -r * 0.3), r * 0.35, Color(1, 1, 1, 0.7))
	if _time < DURATION + 0.6:
		var splash := clampf((_time - DURATION + 0.3) / 0.6, 0.0, 1.0)
		if splash > 0.0:
			draw_arc(Vector2.ZERO, 10.0 + splash * 40.0, 0.0, TAU, 24, Color(color, 1.0 - splash), 2.0)
