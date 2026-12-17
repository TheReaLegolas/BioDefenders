class_name Art
## All character art, drawn in code: one look per microbe or cell, whoever controls it
## (the player's units, the immune AI, the defense-mode swarm, the commander).
## Shapes follow the real thing: spiky flu, bumpy norovirus, bullet-shaped rabies, rod bacteria
## with flagella, grape-cluster staph, crescent sporozoites, multi-lobed neutrophils...

const OUTLINE := Color(0.12, 0.04, 0.08, 0.85)
const EYE_WHITE := Color(1, 1, 1)
const PUPIL := Color(0.08, 0.04, 0.08)


## What to draw, read from a UnitStats / ImmuneStats / CommanderStats.
static func look_of(stats: Resource) -> StringName:
	var form: StringName = stats.get("form") if stats.get("form") != null else &""
	var antigen := String(stats.get("antigen")) if stats.get("antigen") != null else ""
	match form:
		&"macrophage", &"neutrophil", &"killer_t", &"b_cell", &"helper_t", &"good_bacteria", &"sporozoite", &"merozoite", &"biofilm":
			return form
		&"tb":
			return &"tb"
	if antigen == "csp":
		return &"sporozoite"
	if antigen == "mtb":
		return &"tb"
	if antigen == "rabies":
		return &"rabies"
	if antigen.begins_with("noro"):
		return &"noro"
	var microbe = stats.get("microbe_type")
	if microbe == UnitTags.MicrobeType.BACTERIA:
		return &"coccus" if stats.get("coccus") else &"rod"
	if microbe == UnitTags.MicrobeType.PARASITE:
		return &"merozoite"
	return &"flu"


## Draws the body centered on `c`. `face` is the direction the eyes look. `anim` is a running clock.
static func body(ci: CanvasItem, stats: Resource, c: Vector2, r: float, color: Color, anim: float, face: Vector2 = Vector2.ZERO) -> void:
	var look := look_of(stats)
	var form: StringName = stats.get("form") if stats.get("form") != null else &""
	match look:
		&"flu": _flu(ci, c, r, color, anim, form == &"mutant")
		&"noro": _noro(ci, c, r, color, form == &"mutant")
		&"rabies": _rabies(ci, c, r, color, face)
		&"rod": _rod(ci, c, r, color, anim, form, face)
		&"tb": _tb(ci, c, r, color, anim)
		&"coccus": _cocci(ci, c, r, color, form)
		&"biofilm": _biofilm(ci, c, r, color, anim, stats.get("coccus") == true)
		&"sporozoite": _sporozoite(ci, c, r, color, anim, face)
		&"merozoite": _merozoite(ci, c, r, color)
		&"macrophage": _macrophage(ci, c, r, color, anim)
		&"neutrophil": _neutrophil(ci, c, r, color, anim)
		&"killer_t": _killer_t(ci, c, r, color, anim)
		&"b_cell": _b_cell(ci, c, r, color)
		&"helper_t": _helper_t(ci, c, r, color)
		&"good_bacteria": _rod(ci, c, r, color, anim, &"good", face)
	if look in [&"macrophage", &"neutrophil", &"killer_t", &"b_cell", &"helper_t"]:
		eyes(ci, c + Vector2(0, -r * 0.15), r, face, true)
	elif look not in [&"biofilm", &"tb", &"sporozoite"]:
		eyes(ci, c + Vector2(0, -r * 0.05), r, face, false)


# --- Shared pieces ------------------------------------------------------------

static func shadow(ci: CanvasItem, at: Vector2, r: float, alpha: float = 0.28) -> void:
	ellipse(ci, at + Vector2(0, 1), Vector2(r, r * 0.42), Color(0, 0, 0, alpha))


# Circles are drawn as one quad with a round texture: far cheaper than draw_circle's
# 64-sided polygon, and quads batch together. This is what keeps 100+ units fast.
static var _disc: Texture2D


static func _disc_texture() -> Texture2D:
	if _disc == null:
		var size := 64
		var image := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
		var half := size * 0.5
		for y in size:
			for x in size:
				var d := Vector2(x + 0.5 - half, y + 0.5 - half).length()
				image.set_pixel(x, y, Color(1, 1, 1, clampf(half - d, 0.0, 1.0)))
		_disc = ImageTexture.create_from_image(image)
	return _disc


static func disc(ci: CanvasItem, c: Vector2, r: float, color: Color) -> void:
	ci.draw_texture_rect(_disc_texture(), Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, color)


static func ellipse(ci: CanvasItem, c: Vector2, radii: Vector2, color: Color) -> void:
	ci.draw_texture_rect(_disc_texture(), Rect2(c - radii, radii * 2.0), false, color)


## A ball with an outline, a darker lower half and a shine: reads as round at any size.
static func ball(ci: CanvasItem, c: Vector2, r: float, color: Color, outline: bool = true) -> void:
	if outline:
		disc(ci, c, r + 0.8, OUTLINE)
	disc(ci, c, r, color.darkened(0.22))
	disc(ci, c + Vector2(-r * 0.12, -r * 0.14), r * 0.84, color)
	disc(ci, c + Vector2(-r * 0.38, -r * 0.4), r * 0.28, color.lightened(0.45))


static func blob_points(c: Vector2, r: float, count: int, anim: float, amount: float, seed: float = 0.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in count:
		var a := i * TAU / count
		var wobble := 1.0 + amount * sin(anim + i * 1.7 + seed) + amount * 0.5 * sin(anim * 0.6 + i * 2.9)
		points.append(c + Vector2.from_angle(a) * r * wobble)
	return points


static func blob(ci: CanvasItem, c: Vector2, r: float, color: Color, anim: float, amount: float, count: int = 16) -> void:
	var outer := blob_points(c, r + 0.9, count, anim, amount)
	ci.draw_colored_polygon(outer, OUTLINE)
	ci.draw_colored_polygon(blob_points(c, r, count, anim, amount), color.darkened(0.18))
	ci.draw_colored_polygon(blob_points(c + Vector2(-r * 0.1, -r * 0.12), r * 0.82, count, anim, amount), color)
	disc(ci, c + Vector2(-r * 0.4, -r * 0.42), r * 0.22, color.lightened(0.4))


## A rounded rod (bacillus) from a to b.
static func capsule(ci: CanvasItem, a: Vector2, b: Vector2, r: float, color: Color) -> void:
	ci.draw_line(a, b, OUTLINE, r * 2.0 + 1.6)
	disc(ci, a, r + 0.8, OUTLINE)
	disc(ci, b, r + 0.8, OUTLINE)
	ci.draw_line(a, b, color.darkened(0.2), r * 2.0)
	disc(ci, a, r, color.darkened(0.2))
	disc(ci, b, r, color.darkened(0.2))
	var up := Vector2(0, -r * 0.25)
	ci.draw_line(a + up, b + up, color, r * 1.4)
	disc(ci, a + up, r * 0.7, color)
	disc(ci, b + up, r * 0.7, color)
	ci.draw_line(a + Vector2(r * 0.3, -r * 0.55), b + Vector2(-r * 0.3, -r * 0.55), color.lightened(0.4), maxf(r * 0.35, 1.0))


## Two small eyes. Immune cells get eyebrows (they're the ones hunting you).
static func eyes(ci: CanvasItem, c: Vector2, r: float, face: Vector2, stern: bool) -> void:
	var size := clampf(r * 0.26, 0.9, 2.4)
	var gap := maxf(r * 0.36, size * 1.2)
	var look := face.normalized() * size * 0.45 if face.length_squared() > 0.01 else Vector2.ZERO
	for side in [-1.0, 1.0]:
		var e := c + Vector2(side * gap, 0)
		disc(ci, e, size, EYE_WHITE)
		disc(ci, e + look, size * 0.55, PUPIL)
		if stern:
			ci.draw_line(e + Vector2(-side * size * 1.1, -size * 1.5), e + Vector2(side * size * 1.0, -size * 1.0), PUPIL, maxf(size * 0.5, 1.0))


# --- Viruses --------------------------------------------------------------------

## Influenza: a round envelope studded with spike proteins (HA and NA).
static func _flu(ci: CanvasItem, c: Vector2, r: float, color: Color, anim: float, mutant: bool) -> void:
	var spike := color.darkened(0.35) if not mutant else Color(0.95, 0.85, 0.3)
	for i in 10:
		var a := i * TAU / 10.0 + anim * 0.15
		var dir := Vector2.from_angle(a)
		ci.draw_line(c + dir * r * 0.8, c + dir * (r + 2.2), spike, 1.0)
		disc(ci, c + dir * (r + 2.2), 1.0 if i % 2 == 0 else 0.8, spike.lightened(0.2) if i % 2 == 0 else spike)
	ball(ci, c, r, color)


## Norovirus: no envelope, a bumpy shell made of cup-shaped protein knobs.
static func _noro(ci: CanvasItem, c: Vector2, r: float, color: Color, mutant: bool) -> void:
	disc(ci, c, r + 1.4, OUTLINE)
	var knob := color.darkened(0.1) if not mutant else Color(0.95, 0.85, 0.35)
	for i in 9:
		disc(ci, c + Vector2.from_angle(i * TAU / 9.0) * r * 0.92, r * 0.34, knob)
	ball(ci, c, r * 0.9, color, false)


## Rabies: bullet-shaped, flat at one end, round at the other.
static func _rabies(ci: CanvasItem, c: Vector2, r: float, color: Color, face: Vector2) -> void:
	var dir := face.normalized() if face.length_squared() > 0.01 else Vector2.RIGHT
	var side := dir.orthogonal()
	var tail := c - dir * r * 1.1
	var head := c + dir * r * 0.4
	var shape := PackedVector2Array([tail + side * r * 0.75, head + side * r * 0.75])
	for i in 9:
		var a := -PI * 0.5 + i * PI / 8.0
		shape.append(head + (dir * cos(a) + side * -sin(a)) * r * 0.75)
	shape.append(tail - side * r * 0.75)
	var outline := PackedVector2Array()
	for p in shape:
		outline.append(c + (p - c) * 1.15)
	ci.draw_colored_polygon(outline, OUTLINE)
	ci.draw_colored_polygon(shape, color)
	for i in 4:
		var t := tail + dir * r * 0.45 * i
		ci.draw_line(t + side * r * 0.75, t - side * r * 0.75, color.darkened(0.25), 0.8)


# --- Bacteria -------------------------------------------------------------------

## Rod bacteria (salmonella, good gut bacteria). Flagella whip behind; a capsule is a slimy halo;
## a toxin maker drips little droplets.
static func _rod(ci: CanvasItem, c: Vector2, r: float, color: Color, anim: float, form: StringName, face: Vector2) -> void:
	var dir := face.normalized() if face.length_squared() > 0.01 else Vector2.RIGHT
	if absf(dir.x) < 0.2:
		dir = Vector2(signf(dir.x) if dir.x != 0.0 else 1.0, dir.y * 0.4).normalized()
	var half := dir * r * 0.85
	if form == &"flagellated" or form == &"good":
		var count := 3 if form == &"flagellated" else 1
		for f in count:
			var start := c - half * 1.4 + dir.orthogonal() * (f - (count - 1) * 0.5) * r * 0.5
			var prev := start
			for i in 1 + 6:
				var p := start - dir * i * r * 0.55 + dir.orthogonal() * sin(anim * 3.0 + i * 1.3 + f) * r * 0.35
				ci.draw_line(prev, p, color.darkened(0.35), 0.8)
				prev = p
	if form == &"encapsulated":
		disc(ci, c, r * 1.55, Color(color.lightened(0.6), 0.35))
		ci.draw_arc(c, r * 1.55, 0.0, TAU, 18, Color(color.lightened(0.6), 0.8), 1.0)
	capsule(ci, c - half, c + half, r * 0.62, color)
	if form == &"toxin":
		for i in 3:
			var a := anim * 0.8 + i * TAU / 3.0
			var p := c + Vector2.from_angle(a) * r * 1.7
			disc(ci, p, 1.3, Color(0.75, 0.95, 0.25, 0.9))


## Tuberculosis: thin, slightly bent rods, often in small cords.
static func _tb(ci: CanvasItem, c: Vector2, r: float, color: Color, anim: float) -> void:
	for i in 2:
		var o := Vector2(0, (i - 0.5) * r * 0.9)
		var bend := Vector2(0, sin(anim * 0.5 + i) * r * 0.15)
		capsule(ci, c + o + Vector2(-r * 0.9, 0), c + o + Vector2(r * 0.9, 0) + bend, r * 0.32, color)
	ci.draw_arc(c, r * 1.2, 0.0, TAU, 14, Color(1, 0.95, 0.75, 0.35), 1.0) # waxy coat


## Staphylococcus: a bunch of grapes ("staphyle").
static func _cocci(ci: CanvasItem, c: Vector2, r: float, color: Color, form: StringName) -> void:
	var offsets := [Vector2(-0.5, 0.25), Vector2(0.5, 0.25), Vector2(0, 0.35), Vector2(-0.25, -0.4), Vector2(0.3, -0.38)]
	for o: Vector2 in offsets:
		ball(ci, c + o * r, r * 0.52, color)
	if form == &"toxin":
		for i in 3:
			disc(ci, c + Vector2.from_angle(i * TAU / 3.0 + 0.5) * r * 1.6, 1.2, Color(0.75, 0.95, 0.25, 0.9))


## Biofilm: a slime mound with bacteria stuck inside.
static func _biofilm(ci: CanvasItem, c: Vector2, r: float, color: Color, anim: float, coccus: bool) -> void:
	var slime := Color(color.lightened(0.35), 0.75)
	ci.draw_colored_polygon(blob_points(c + Vector2(0, r * 0.2), r * 1.55, 14, anim * 0.4, 0.08), OUTLINE)
	ci.draw_colored_polygon(blob_points(c + Vector2(0, r * 0.2), r * 1.45, 14, anim * 0.4, 0.08), slime)
	for i in 4:
		var p := c + Vector2.from_angle(i * 1.7 + 0.4) * r * 0.75
		if coccus:
			ball(ci, p, r * 0.34, color)
		else:
			capsule(ci, p - Vector2(r * 0.3, 0).rotated(i), p + Vector2(r * 0.3, 0).rotated(i), r * 0.24, color)
	disc(ci, c + Vector2(-r * 0.6, -r * 0.5), r * 0.22, Color(1, 1, 1, 0.45))


# --- Malaria parasite -------------------------------------------------------------

## Sporozoite: a slender crescent that glides.
static func _sporozoite(ci: CanvasItem, c: Vector2, r: float, color: Color, anim: float, face: Vector2) -> void:
	var dir := face.normalized() if face.length_squared() > 0.01 else Vector2.RIGHT
	var side := dir.orthogonal()
	var bend := 1.0 + 0.1 * sin(anim * 2.0)
	var points := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in 11:
		var t := -1.0 + i * 0.2
		var mid := c + dir * t * r * 1.5 + side * (1.0 - t * t) * r * bend
		var thick := (1.0 - t * t) * r * 0.26 + 0.35
		points.append(mid + side * thick)
		inner.insert(0, mid - side * thick)
	points.append_array(inner)
	var outline := PackedVector2Array()
	for p in points:
		outline.append(c + (p - c) * 1.12)
	ci.draw_colored_polygon(outline, OUTLINE)
	ci.draw_colored_polygon(points, color)
	disc(ci, c + side * r * bend - dir * r * 0.5, r * 0.18, color.darkened(0.35)) # nucleus
	eyes(ci, c + side * r * bend + dir * r * 0.35, r * 0.7, face, false)


## Merozoite: a small egg shape.
static func _merozoite(ci: CanvasItem, c: Vector2, r: float, color: Color) -> void:
	ci.draw_set_transform(c, 0.0, Vector2(0.85, 1.0))
	ball(ci, Vector2.ZERO, r, color)
	ci.draw_set_transform(Vector2.ZERO)
	disc(ci, c + Vector2(r * 0.2, r * 0.35), r * 0.28, color.darkened(0.4))


# --- Immune cells ------------------------------------------------------------------

## Macrophage: the big eater. Wobbly with pseudopods, a bean-shaped nucleus, grainy inside.
static func _macrophage(ci: CanvasItem, c: Vector2, r: float, color: Color, anim: float) -> void:
	blob(ci, c, r, color, anim, 0.14, 18)
	for i in 6:
		disc(ci, c + Vector2.from_angle(i * 2.4 + 0.3) * r * 0.6, 0.9, color.darkened(0.3))
	ellipse(ci, c + Vector2(r * 0.25, r * 0.3), Vector2(r * 0.34, r * 0.22), color.darkened(0.38))


## Neutrophil: round, with the famous multi-lobed nucleus and lots of granules.
static func _neutrophil(ci: CanvasItem, c: Vector2, r: float, color: Color, anim: float) -> void:
	blob(ci, c, r, color, anim, 0.06, 14)
	var nucleus := color.darkened(0.45)
	var lobes := [Vector2(-0.4, 0.35), Vector2(0.0, 0.5), Vector2(0.4, 0.35)]
	for i in lobes.size():
		disc(ci, c + (lobes[i] as Vector2) * r, r * 0.22, nucleus)
		if i > 0:
			ci.draw_line(c + (lobes[i - 1] as Vector2) * r, c + (lobes[i] as Vector2) * r, nucleus, 1.0)
	for i in 5:
		disc(ci, c + Vector2.from_angle(i * 1.3) * r * 0.55, 0.6, color.lightened(0.5))


## Killer T cell: round with fuzzy microvilli, ready to latch on.
static func _killer_t(ci: CanvasItem, c: Vector2, r: float, color: Color, anim: float) -> void:
	for i in 12:
		var dir := Vector2.from_angle(i * TAU / 12.0 + anim * 0.1)
		ci.draw_line(c + dir * r, c + dir * (r + 2.0 + sin(anim * 2.0 + i) * 0.6), color.darkened(0.35), 1.0)
	ball(ci, c, r, color)
	disc(ci, c + Vector2(r * 0.2, r * 0.35), r * 0.3, color.darkened(0.45))


## B cell: round, with Y-shaped antibodies on its surface.
static func _b_cell(ci: CanvasItem, c: Vector2, r: float, color: Color) -> void:
	var y := Color(1, 0.95, 0.7)
	for i in 5:
		var dir := Vector2.from_angle(i * TAU / 5.0 - PI * 0.5)
		var base := c + dir * (r + 0.5)
		var fork := base + dir * 2.0
		ci.draw_line(base, fork, y, 0.9)
		ci.draw_line(fork, fork + dir.rotated(0.6) * 1.6, y, 0.9)
		ci.draw_line(fork, fork + dir.rotated(-0.6) * 1.6, y, 0.9)
	ball(ci, c, r, color)


## Helper T cell: round with a soft glow (it boosts the cells around it).
static func _helper_t(ci: CanvasItem, c: Vector2, r: float, color: Color) -> void:
	disc(ci, c, r * 1.6, Color(color.lightened(0.4), 0.18))
	ball(ci, c, r, color)


# --- Body cells ---------------------------------------------------------------------

## A body cell (epithelium, gut lining, skin, nerve, brain...). `infected` adds purple and
## viruses forming inside; `dead` is a shriveled husk.
static func body_cell(ci: CanvasItem, c: Vector2, r: float, body: Color, nucleus: Color, liver: bool, factory_phase: float, factory: bool) -> void:
	var sides := 6 if liver else 20
	var outline := PackedVector2Array()
	var fill := PackedVector2Array()
	var light := PackedVector2Array()
	for i in sides:
		var a := i * TAU / sides + (PI / 6.0 if liver else 0.0)
		var wobble := 1.0 + (0.0 if liver else 0.04 * sin(i * 2.3))
		outline.append(c + Vector2.from_angle(a) * (r + 1.0) * wobble)
		fill.append(c + Vector2.from_angle(a) * r * wobble)
		light.append(c + Vector2(-r * 0.08, -r * 0.1) + Vector2.from_angle(a) * r * 0.82 * wobble)
	ci.draw_colored_polygon(outline, body.darkened(0.45))
	ci.draw_colored_polygon(fill, body.darkened(0.12))
	ci.draw_colored_polygon(light, body)
	# Organelles.
	for i in 4:
		disc(ci, c + Vector2.from_angle(i * 1.9 + 0.7) * r * 0.58, maxf(r * 0.07, 0.7), body.darkened(0.25))
	disc(ci, c + Vector2(r * 0.12, -r * 0.05), r * 0.33, nucleus)
	disc(ci, c + Vector2(r * 0.18, -r * 0.1), r * 0.1, nucleus.darkened(0.35))
	disc(ci, c + Vector2(-r * 0.4, -r * 0.45), r * 0.16, body.lightened(0.35))
	if factory:
		for i in 4:
			var a := factory_phase * 0.7 + i * TAU / 4.0
			disc(ci, c + Vector2.from_angle(a) * r * 0.6, 1.6, Color(0.95, 0.3, 0.35))
			disc(ci, c + Vector2.from_angle(a) * r * 0.6, 0.7, Color(1, 0.7, 0.7))


## Red blood cell: a biconcave disc, no nucleus.
static func red_blood_cell(ci: CanvasItem, c: Vector2, r: float, body: Color, infected: bool) -> void:
	ci.draw_set_transform(c, 0.0, Vector2(1.0, 0.85))
	disc(ci, Vector2.ZERO, r + 0.9, body.darkened(0.5))
	disc(ci, Vector2.ZERO, r, body.darkened(0.08))
	disc(ci, Vector2(0, -r * 0.05), r * 0.82, body)
	disc(ci, Vector2(0, r * 0.05), r * 0.42, body.darkened(0.18)) # the dip
	ci.draw_arc(Vector2.ZERO, r * 0.8, PI * 1.1, PI * 1.6, 8, body.lightened(0.35), 1.0)
	ci.draw_set_transform(Vector2.ZERO)
	if infected:
		# The ring-stage parasite inside.
		ci.draw_arc(c + Vector2(r * 0.2, 0), r * 0.3, 0.0, TAU, 10, Color(0.35, 0.1, 0.45), 1.5)
		disc(ci, c + Vector2(r * 0.2 + r * 0.3, 0), 1.0, Color(0.35, 0.1, 0.45))


# --- Sprite cache -------------------------------------------------------------------
# Units are many (100+), so each look is drawn once into a small texture and reused:
# one quad per unit instead of ~40 shapes. Keyed by stats, facing and whether it's airborne.

const SPRITE_SIZE := Vector2i(48, 48)
static var _sprites: Dictionary = {}
static var _sprite_holder: Node


class SpriteDrawer extends Node2D:
	var stats: Resource
	var facing := 1.0
	var with_shadow := true

	func _draw() -> void:
		var r: float = stats.radius
		var feet := Vector2(Art.SPRITE_SIZE) * Vector2(0.5, 0.75)
		if with_shadow:
			Art.shadow(self, feet, r * 0.9, 0.3)
		var center := feet + Vector2(0, -r)
		if stats.get("is_structure"):
			center.y += r * 0.4
		Art.body(self, stats, center, r, stats.color, 0.0, Vector2(facing, 0.15))


## The cached picture of a unit; draw it with its bottom-center point (feet) at the unit's feet.
static func sprite(stats: Resource, facing_left: bool, with_shadow: bool) -> Texture2D:
	var key := [stats.get_instance_id(), facing_left, with_shadow]
	if _sprites.has(key):
		return _sprites[key]
	if _sprite_holder == null or not is_instance_valid(_sprite_holder):
		_sprite_holder = Node.new()
		_sprite_holder.name = "ArtSprites"
		_sprite_holder.tree_exiting.connect(func() -> void: _sprites.clear())
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_sprite_holder)
		_sprites.clear()
	if _sprites.size() > 300:
		for child in _sprite_holder.get_children():
			child.queue_free()
		_sprites.clear()
	var viewport := SubViewport.new()
	viewport.size = SPRITE_SIZE
	viewport.transparent_bg = true
	viewport.disable_3d = true
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	var drawer := SpriteDrawer.new()
	drawer.stats = stats
	drawer.facing = -1.0 if facing_left else 1.0
	drawer.with_shadow = with_shadow
	viewport.add_child(drawer)
	_sprite_holder.add_child.call_deferred(viewport)
	var texture := viewport.get_texture()
	_sprites[key] = texture
	return texture


## Where to draw a cached sprite so its feet land on `feet`.
static func sprite_rect(feet: Vector2) -> Rect2:
	var size := Vector2(SPRITE_SIZE)
	return Rect2(feet - size * Vector2(0.5, 0.75), size)
