class_name Region
extends Node2D
## One body region (e.g. Nose). Its rectangle starts at the node's position (top-left).
## Children it uses:
##   Cells  - HostCell instances (the cells you capture here)
##   Rally  - Marker2D where the army gathers after a retreat (optional)
##   Spawns - Marker2Ds where immune units enter (blood vessels) (optional)
## Control (0-100) depends on control_mode:
##   CELLS   - infected cells / cells needed (viruses capture host cells)
##   COLONY  - settled bacteria / colony size needed (bacteria settle and divide)
##   TRANSIT - pathogens waiting at the exit / number needed (a region you can only cross,
##             e.g. the stomach for salmonella). Once crossed it can't be lost.
## The Route decides when a region is captured or lost; the Region just measures.

enum State { ENEMY, CONTESTED, CAPTURED }
enum ControlMode { CELLS, COLONY, TRANSIT }

@export var region_id: StringName = &"region"
@export var display_name: String = "Region"
@export var size: Vector2 = Vector2(1000, 640)
## Body-shaped area (region-local polygon). Empty = the `size` rectangle.
@export var outline: PackedVector2Array = PackedVector2Array()
## Which act of the run this area belongs to (1-3).
@export var act: int = 1
## Info card shown when the front reaches this area (optional).
@export var entry_card: StringName = &""
@export var rules: RegionRules
## Airways: mucus and the cough event apply here.
@export var is_airway: bool = false
## Immune cells that live here from the start (tissue macrophages).
@export var resident_macrophages: int = 1
@export var floor_color: Color = Color(0.96, 0.78, 0.76)
@export var control_mode: ControlMode = ControlMode.CELLS
## COLONY: settled bacteria (control points) needed for 100%.
@export var required_colony: int = 20
## TRANSIT: pathogens inside the exit zone needed for 100%.
@export var required_transit: int = 10
## TRANSIT: the exit zone, in region coordinates.
@export var exit_rect: Rect2 = Rect2()
## Once captured, this region can't be lost (a stage the pathogen leaves behind, e.g. the liver).
@export var keep_when_captured: bool = false
## Infected cells here go unnoticed: the immune AI doesn't send waves for them (malaria liver stage).
@export var silent_infection: bool = false
## The nervous system: most immune cells can't get in (rabies). No waves, no residents.
@export var immune_privileged: bool = false
## Outside the body (the hand's skin surface): no immune cells come here.
@export var outside_body: bool = false
## Good gut bacteria living here from the start (design doc 9.1).
@export var good_bacteria: int = 0

var index: int = 0
## TRANSIT: units at the exit only count while this is true (e.g. the hand: only while Ali
## touches his face). Route events switch it.
var exit_open: bool = true
var state: State = State.ENEMY
var control: float = 0.0
## True once control reached the foothold level while this was the front region.
var had_foothold: bool = false
var cells: Array[HostCell] = []


func _ready() -> void:
	var cells_node := get_node_or_null("Cells")
	if cells_node:
		for child in cells_node.get_children():
			if child is HostCell:
				cells.append(child)
				child.region = self
	var floor := Node2D.new()
	floor.name = "Floor"
	floor.z_index = -10
	floor.z_as_relative = false
	floor.draw.connect(_draw_floor.bind(floor))
	add_child(floor)
	move_child(floor, 0)


func get_rect() -> Rect2:
	if outline.is_empty():
		return Rect2(global_position, size)
	var box := Rect2(outline[0], Vector2.ZERO)
	for p in outline:
		box = box.expand(p)
	return Rect2(global_position + box.position, box.size)


func contains(point: Vector2) -> bool:
	if outline.is_empty():
		return get_rect().has_point(point)
	return Geometry2D.is_point_in_polygon(point - global_position, outline)


## A random point inside the area (global), `margin` away from its edges where possible.
func random_point(margin: float = 30.0) -> Vector2:
	var box := get_rect()
	for i in 40:
		var p := Vector2(randf_range(box.position.x, box.end.x), randf_range(box.position.y, box.end.y))
		if contains(p) and _edge_distance(p) >= margin:
			return p
	for i in 40:
		var p := Vector2(randf_range(box.position.x, box.end.x), randf_range(box.position.y, box.end.y))
		if contains(p):
			return p
	return box.get_center()


## Distance from a global point to the area's nearest edge.
func _edge_distance(point: Vector2) -> float:
	if outline.is_empty():
		var r := get_rect()
		return minf(minf(point.x - r.position.x, r.end.x - point.x), minf(point.y - r.position.y, r.end.y - point.y))
	var local := point - global_position
	var best := INF
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		best = minf(best, local.distance_to(Geometry2D.get_closest_point_to_segment(local, a, b)))
	return best


func rally_point() -> Vector2:
	var rally := get_node_or_null("Rally") as Node2D
	if rally:
		return rally.global_position
	return get_rect().get_center() if outline.is_empty() else random_point(60.0)


func spawn_points() -> Array[Vector2]:
	var result: Array[Vector2] = []
	var spawns := get_node_or_null("Spawns")
	if spawns:
		for marker in spawns.get_children():
			result.append((marker as Node2D).global_position)
	if result.is_empty():
		result.append(get_rect().get_center() if outline.is_empty() else random_point(40.0))
	return result


func required_cells() -> int:
	return maxi(1, ceili(cells.size() * rules.capture_ratio))


func infected_count() -> int:
	var n := 0
	for cell in cells:
		if cell.is_infected():
			n += 1
	return n


## Infected cells plus cells the pathogen has burst open (malaria).
func taken_count() -> int:
	var n := 0
	for cell in cells:
		if cell.is_taken():
			n += 1
	return n


func _swarm() -> SwarmManager:
	return get_tree().get_first_node_in_group(SwarmManager.GROUP) as SwarmManager


## Control points of settled bacteria in this region.
func colony_points() -> int:
	var swarm := _swarm()
	var points := 0
	if swarm:
		for unit in swarm.units:
			if unit.state == Unit.State.SETTLED and contains(unit.global_position):
				points += unit.stats.control_points
	return points


## Pathogens standing in the exit zone (not flying).
func units_at_exit() -> int:
	var swarm := _swarm()
	var n := 0
	if not exit_open:
		return 0
	var zone := Rect2(global_position + exit_rect.position, exit_rect.size)
	if swarm:
		for unit in swarm.units:
			if unit.state != Unit.State.THROWN and zone.has_point(unit.global_position):
				n += 1
	return n


## Recomputes control. Returns the new value.
func update_control() -> float:
	var value := 0.0
	match control_mode:
		ControlMode.CELLS:
			value = 100.0 * taken_count() / required_cells()
		ControlMode.COLONY:
			value = 100.0 * colony_points() / maxi(required_colony, 1)
		ControlMode.TRANSIT:
			value = 100.0 if state == State.CAPTURED else 100.0 * units_at_exit() / maxi(required_transit, 1)
	value = clampf(value, 0.0, 100.0)
	if not is_equal_approx(value, control):
		control = value
		EventBus.region_control_changed.emit(region_id, control)
	return control


func redraw_floor() -> void:
	var floor := get_node_or_null("Floor") as Node2D
	if floor:
		floor.queue_redraw()


func set_state(new_state: State) -> void:
	if new_state == state:
		return
	state = new_state
	EventBus.region_state_changed.emit(region_id, state)
	var floor := get_node_or_null("Floor") as Node2D
	if floor:
		floor.queue_redraw()


## The body clears settled bacteria here (a cut-off region after a loss).
func clear_colonies() -> void:
	var swarm := _swarm()
	if swarm == null:
		return
	for unit in swarm.units.duplicate():
		if unit.state == Unit.State.SETTLED and contains(unit.global_position):
			swarm.consume_unit(unit)


func heal_all_cells() -> void:
	for cell in cells:
		if cell.state != HostCell.CellState.HEALTHY:
			cell.heal()
	update_control()


func _draw_floor(floor: Node2D) -> void:
	if not outline.is_empty():
		_draw_shaped_floor(floor)
		return
	var rect := Rect2(Vector2.ZERO, size)
	floor.draw_rect(rect, floor_color)
	# Organic tissue texture, the same every time for a region (seeded by its id).
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(region_id)
	var area := size.x * size.y
	for i in int(area / 14000.0):
		var tone := floor_color.lightened(0.05) if rng.randf() < 0.5 else floor_color.darkened(0.05)
		floor.draw_circle(Vector2(rng.randf() * size.x, rng.randf() * size.y), rng.randf_range(30.0, 90.0), Color(tone, 0.3))
	# Faint outlines of the tissue's own cells.
	var outline := Color(floor_color.darkened(0.08), 0.35)
	for i in int(area / 4200.0):
		var p := Vector2(rng.randf() * size.x, rng.randf() * size.y)
		var r := rng.randf_range(10.0, 18.0)
		floor.draw_arc(p, r, 0.0, TAU, 10, outline, 1.0)
		if rng.randf() < 0.3:
			floor.draw_circle(p + Vector2(rng.randf_range(-3, 3), rng.randf_range(-3, 3)), r * 0.22, Color(floor_color.darkened(0.12), 0.5))
	# A few fibers.
	for i in int(area / 90000.0) + 1:
		var p := Vector2(rng.randf() * size.x, rng.randf() * size.y)
		var dir := Vector2.from_angle(rng.randf() * TAU)
		var points := PackedVector2Array()
		for k in 12:
			points.append(p)
			dir = dir.rotated(rng.randf_range(-0.3, 0.3))
			p += dir * 22.0
		floor.draw_polyline(points, Color(floor_color.lightened(0.12), 0.5), 2.0)
	# Darker toward the walls, so the middle reads as open ground.
	for k in 6:
		var shade := Color(0, 0, 0, 0.035)
		var band := 10.0 + k * 8.0
		floor.draw_rect(Rect2(0, 0, size.x, band), shade)
		floor.draw_rect(Rect2(0, size.y - band, size.x, band), shade)
	if state == State.CAPTURED:
		floor.draw_rect(rect, Color(0.55, 0.2, 0.7, 0.10))
	if control_mode == ControlMode.TRANSIT and exit_rect.size.x > 0.0 and exit_rect.size.y > 0.0:
		var alpha := 1.0 if exit_open else 0.35
		floor.draw_rect(exit_rect, Color(1, 1, 1, 0.12 * alpha))
		floor.draw_rect(exit_rect, Color(1, 1, 1, 0.5 * alpha), false, 2.0)
		var c := exit_rect.get_center()
		floor.draw_line(c + Vector2(-12, -10), c + Vector2(4, 0), Color(1, 1, 1, 0.6), 3.0)
		floor.draw_line(c + Vector2(-12, 10), c + Vector2(4, 0), Color(1, 1, 1, 0.6), 3.0)


## Floor of a body-shaped area: the polygon, tissue texture inside it, and the overlays.
func _draw_shaped_floor(floor: Node2D) -> void:
	floor.draw_colored_polygon(outline, floor_color)
	var box := get_rect()
	var origin := box.position - global_position
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(region_id)
	var area := box.size.x * box.size.y
	var ring := Color(floor_color.darkened(0.08), 0.35)
	for i in int(area / 4200.0):
		var p := origin + Vector2(rng.randf() * box.size.x, rng.randf() * box.size.y)
		if not Geometry2D.is_point_in_polygon(p, outline):
			continue
		var r := rng.randf_range(10.0, 18.0)
		floor.draw_arc(p, r, 0.0, TAU, 10, ring, 1.0)
		if rng.randf() < 0.3:
			floor.draw_circle(p, r * 0.22, Color(floor_color.darkened(0.12), 0.5))
	if state == State.CAPTURED:
		floor.draw_colored_polygon(outline, Color(0.55, 0.2, 0.7, 0.10))
	if control_mode == ControlMode.TRANSIT and exit_rect.size.x > 0.0 and exit_rect.size.y > 0.0:
		var alpha := 1.0 if exit_open else 0.35
		floor.draw_rect(exit_rect, Color(1, 1, 1, 0.12 * alpha))
		floor.draw_rect(exit_rect, Color(1, 1, 1, 0.5 * alpha), false, 2.0)
