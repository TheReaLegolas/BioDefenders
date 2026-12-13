class_name Region
extends Node2D
## One body region (e.g. Nose). Its rectangle starts at the node's position (top-left).
## Children it uses:
##   Cells  - HostCell instances (the cells you capture here)
##   Rally  - Marker2D where the army gathers after a retreat (optional)
##   Spawns - Marker2Ds where immune units enter (blood vessels) (optional)
## Control (0-100) = infected cells / cells needed (capture_ratio of all cells).
## The Route decides when a region is captured or lost; the Region just measures.

enum State { ENEMY, CONTESTED, CAPTURED }

@export var region_id: StringName = &"region"
@export var display_name: String = "Region"
@export var size: Vector2 = Vector2(1000, 640)
@export var rules: RegionRules
## Airways: mucus and the cough event apply here.
@export var is_airway: bool = false
## Immune cells that live here from the start (tissue macrophages).
@export var resident_macrophages: int = 1
@export var floor_color: Color = Color(0.96, 0.78, 0.76)

var index: int = 0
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
	return Rect2(global_position, size)


func contains(point: Vector2) -> bool:
	return get_rect().has_point(point)


func rally_point() -> Vector2:
	var rally := get_node_or_null("Rally") as Node2D
	return rally.global_position if rally else get_rect().get_center()


func spawn_points() -> Array[Vector2]:
	var result: Array[Vector2] = []
	var spawns := get_node_or_null("Spawns")
	if spawns:
		for marker in spawns.get_children():
			result.append((marker as Node2D).global_position)
	if result.is_empty():
		result.append(get_rect().get_center())
	return result


func required_cells() -> int:
	return maxi(1, ceili(cells.size() * rules.capture_ratio))


func infected_count() -> int:
	var n := 0
	for cell in cells:
		if cell.is_infected():
			n += 1
	return n


## Recomputes control. Returns the new value.
func update_control() -> float:
	var value := clampf(100.0 * infected_count() / required_cells(), 0.0, 100.0)
	if not is_equal_approx(value, control):
		control = value
		EventBus.region_control_changed.emit(region_id, control)
	return control


func set_state(new_state: State) -> void:
	if new_state == state:
		return
	state = new_state
	EventBus.region_state_changed.emit(region_id, state)
	var floor := get_node_or_null("Floor") as Node2D
	if floor:
		floor.queue_redraw()


func heal_all_cells() -> void:
	for cell in cells:
		if cell.state != HostCell.CellState.HEALTHY:
			cell.heal()
	update_control()


func _draw_floor(floor: Node2D) -> void:
	var rect := Rect2(Vector2.ZERO, size)
	floor.draw_rect(rect, floor_color)
	var line := floor_color.darkened(0.08)
	var x := 0.0
	while x <= size.x:
		floor.draw_line(Vector2(x, 0), Vector2(x, size.y), line, 1.0)
		x += 32.0
	var y := 0.0
	while y <= size.y:
		floor.draw_line(Vector2(0, y), Vector2(size.x, y), line, 1.0)
		y += 32.0
	if state == State.CAPTURED:
		floor.draw_rect(rect, Color(0.55, 0.2, 0.7, 0.10))
