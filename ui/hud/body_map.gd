class_name BodyMap
extends Control
## The Tab body map: Ali's body with this route's regions placed where they really are,
## joined in the order the infection travels. Dots are numbered like the list beside it,
## colored by state, and the front line pulses.

const SIZE := Vector2(200, 300)

## Where each region sits on the body (in the 200x300 drawing, Ali facing you).
const SPOTS := {
	&"nostril": Vector2(104, 42), &"nasal_cavity": Vector2(98, 37), &"nasopharynx": Vector2(92, 48),
	&"pharynx": Vector2(100, 62), &"larynx": Vector2(100, 72), &"trachea": Vector2(100, 86),
	&"bronchi": Vector2(100, 99), &"bronchioles": Vector2(90, 110), &"alveoli": Vector2(112, 116),
	&"nose": Vector2(100, 44), &"mouth": Vector2(100, 55), &"throat": Vector2(100, 74), &"lungs": Vector2(100, 108),
	&"stomach": Vector2(114, 140), &"small_intestine": Vector2(100, 162), &"large_intestine": Vector2(78, 176),
	&"hand": Vector2(30, 204),
	&"blood": Vector2(40, 140), &"liver": Vector2(82, 132), &"red_blood_cells": Vector2(116, 104),
	&"bite": Vector2(170, 204), &"nerve": Vector2(160, 150), &"spinal_cord": Vector2(100, 120), &"brain": Vector2(100, 28),
	&"skin": Vector2(124, 250), &"subcutaneous": Vector2(122, 232), &"lymph_node": Vector2(112, 198),
}

const SKIN := Color(0.98, 0.84, 0.74)
const SKIN_EDGE := Color(0.55, 0.32, 0.3)
const ORGAN := Color(0.9, 0.55, 0.55, 0.45)
const STATE_COLORS := [Color(0.55, 0.8, 1.0), Color(1.0, 0.65, 0.25), Color(0.7, 0.35, 0.95)]

var route: Route
var _time := 0.0


func _init() -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time += delta
		queue_redraw()


func _draw() -> void:
	_draw_body()
	_draw_organs()
	if route == null:
		return
	# The path the infection takes.
	var points := PackedVector2Array()
	for region in route.regions:
		points.append(SPOTS.get(region.region_id, SIZE * 0.5))
	if points.size() > 1:
		draw_polyline(points, Color(1, 1, 1, 0.5), 3.0, true)
		draw_polyline(points, Color(0.3, 0.1, 0.2, 0.6), 1.0, true)
	var font := ThemeDB.fallback_font
	for region in route.regions:
		var p: Vector2 = SPOTS.get(region.region_id, SIZE * 0.5)
		var color: Color = STATE_COLORS[clampi(region.state, 0, 2)]
		if region.index == route.front_index:
			var pulse := 0.5 + 0.5 * sin(_time * 5.0)
			draw_arc(p, 10.0 + pulse * 4.0, 0.0, TAU, 20, Color(1, 1, 1, 0.9 - pulse * 0.5), 2.0, true)
		draw_circle(p, 8.0, Art.OUTLINE)
		draw_circle(p, 7.0, color)
		# Control fill: a ring that grows with the region's control.
		draw_arc(p, 5.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(region.control / 100.0, 0.0, 1.0), 16, color.darkened(0.45), 2.0)
		var number := str(region.index + 1)
		draw_string(font, p + Vector2(-3, 4), number, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.1, 0.03, 0.06))
	# Legend.
	var y := SIZE.y - 4.0
	var labels := ["body", "fighting", "infected"] if GameState.mode != &"defense" else ["healthy", "infected", "taken"]
	for i in 3:
		var x := 8.0 + i * 64.0
		draw_circle(Vector2(x, y - 4), 4.0, STATE_COLORS[i])
		draw_string(font, Vector2(x + 7, y), labels[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 1, 1, 0.8))


func _draw_body() -> void:
	var limbs := [
		[Vector2(64, 88), Vector2(42, 150), Vector2(32, 198)], # right arm (Ali's right, your left)
		[Vector2(136, 88), Vector2(158, 150), Vector2(168, 198)],
		[Vector2(86, 186), Vector2(84, 240), Vector2(82, 284)],
		[Vector2(114, 186), Vector2(118, 240), Vector2(120, 284)],
	]
	for pass_i in 2:
		var color := SKIN_EDGE if pass_i == 0 else SKIN
		var grow := 2.0 if pass_i == 0 else 0.0
		for limb in limbs:
			var width := 16.0 if limb[0].y > 150 else 13.0
			draw_polyline(PackedVector2Array(limb), color, width + grow * 2.0, true)
			for p: Vector2 in limb:
				draw_circle(p, (width + grow * 2.0) * 0.5, color)
		for hand: Vector2 in [Vector2(30, 206), Vector2(170, 206)]:
			draw_circle(hand, 8.0 + grow, color)
		var torso := StyleBoxFlat.new()
		torso.bg_color = color
		torso.set_corner_radius_all(22)
		torso.anti_aliasing = true
		torso.draw(get_canvas_item(), Rect2(Vector2(62, 78) - Vector2.ONE * grow, Vector2(76, 118) + Vector2.ONE * grow * 2.0))
		draw_rect(Rect2(Vector2(90, 58) - Vector2.ONE * grow, Vector2(20, 24) + Vector2.ONE * grow * 2.0), color)
		draw_circle(Vector2(100, 38), 25.0 + grow, color)
	# Face.
	draw_circle(Vector2(91, 36), 2.0, SKIN_EDGE)
	draw_circle(Vector2(109, 36), 2.0, SKIN_EDGE)
	draw_arc(Vector2(100, 46), 6.0, 0.3, PI - 0.3, 8, SKIN_EDGE, 1.5, true)


func _draw_organs() -> void:
	# Faint organs so the regions sit somewhere you recognize.
	draw_circle(Vector2(100, 28), 14.0, Color(0.95, 0.7, 0.75, 0.35)) # brain
	draw_line(Vector2(100, 60), Vector2(100, 182), Color(0.9, 0.85, 0.6, 0.45), 3.0) # spinal cord
	draw_set_transform(Vector2(88, 108), 0.0, Vector2(0.6, 1.0))
	draw_circle(Vector2.ZERO, 16.0, ORGAN) # lungs
	draw_set_transform(Vector2(112, 108), 0.0, Vector2(0.6, 1.0))
	draw_circle(Vector2.ZERO, 16.0, ORGAN)
	draw_set_transform(Vector2(82, 132), -0.3, Vector2(1.4, 0.7))
	draw_circle(Vector2.ZERO, 10.0, Color(0.6, 0.3, 0.25, 0.4)) # liver
	draw_set_transform(Vector2(115, 140), 0.5, Vector2(1.2, 0.7))
	draw_circle(Vector2.ZERO, 9.0, ORGAN) # stomach
	draw_set_transform(Vector2.ZERO)
	draw_arc(Vector2(100, 166), 16.0, 0.0, TAU, 20, ORGAN, 4.0, true) # intestines
	draw_arc(Vector2(100, 166), 8.0, 0.0, TAU, 14, ORGAN, 3.0, true)
	draw_circle(Vector2(116, 102), 6.0, Color(0.85, 0.2, 0.25, 0.45)) # heart
