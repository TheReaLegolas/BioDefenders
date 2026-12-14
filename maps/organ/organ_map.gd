class_name OrganMap
extends Node2D
## Builds a body-shaped map from one layout script, so a route's map is data instead of a
## hand-placed scene. Put it as the FIRST child of the Route: it runs before Route._ready and
## fills the Route's empty Regions, Gates and Hazards nodes and adds its own Walls.
##
## The layout script has `static func build() -> Dictionary` with, in map coordinates:
##   boundary  PackedVector2Array  outer edge (optional: defaults to the union of the areas)
##   start     Vector2             where the commander starts
##   areas     Array of {id, name, act, outline, cells, control_mode, required?, exit_rect?,
##             is_airway?, residents, floor_color?, spawns: Array[Vector2], rally: Vector2,
##             good_bacteria?, keep_when_captured?, immune_privileged?, outside_body?,
##             rules?: path to RegionRules, card?: card shown when the front reaches it}
##   gates     Array of {from, position, size, rotation}
##   hazards   Array of {type: "mucus" | "conveyor" | "damage", rect: Rect2, ...zone properties}
##   obstacles Array of {rect: Rect2, blocks_throws: bool}

const HOST_CELL := preload("res://regions/host_cell.tscn")
const RULES := preload("res://config/global/region_rules.tres")
const VESSEL := preload("res://maps/droplet/blood_vessel.gd")
## Closest two host cells may be, and how far from an area's edge.
const CELL_SPACING := 34.0
const CELL_MARGIN := 36.0

@export var layout: Script

var data: Dictionary = {}


func _ready() -> void:
	if layout == null:
		return
	data = layout.build()
	var route := get_parent()
	var regions := _child_of(route, "Regions")
	var gates := _child_of(route, "Gates")
	var hazards := _child_of(route, "Hazards")
	hazards.z_index = -5
	var walls := Node2D.new()
	walls.name = "Walls"
	add_child(walls)

	var wall := OrganWall.new()
	walls.add_child(wall)
	wall.boundary = data.boundary if data.has("boundary") else outer_boundary(data.get("areas", []))
	_blocked.clear()
	for o in data.get("obstacles", []):
		_blocked.append(o.rect)
		var block := Wall.new()
		block.position = (o.rect as Rect2).get_center()
		block.size = (o.rect as Rect2).size
		block.blocks_throws = o.get("blocks_throws", false)
		walls.add_child(block)
	_build_navigation(wall.boundary)

	for area in data.get("areas", []):
		regions.add_child(_build_area(area))

	var i := 0
	for g in data.get("gates", []):
		var gate := Gate.new()
		gate.name = "Gate%d" % i
		gate.position = g.position
		gate.rotation = g.get("rotation", 0.0)
		gate.size = g.size
		gate.from_index = g.from
		gates.add_child(gate)
		i += 1

	for h in data.get("hazards", []):
		var zone := _make_hazard(h)
		if zone:
			hazards.add_child(zone)

	var commander := route.get_node_or_null("Commander") as Node2D
	if commander and data.has("start"):
		commander.position = data.start


func _child_of(parent: Node, child_name: String) -> Node2D:
	# The Route is still setting up its children, so it can't take new ones: the scene must
	# already hold empty Regions, Gates and Hazards nodes for the map to fill.
	var node := parent.get_node_or_null(child_name) as Node2D
	assert(node != null, "OrganMap: the Route needs an empty %s node" % child_name)
	return node


var _blocked: Array[Rect2] = []

## How far paths keep from walls (about a unit's radius).
const NAV_AGENT_RADIUS := 8.0


## A navigation mesh over the whole organ (walls and ridges cut out), so units can find their
## way through winding passages. Doors are left out: units only march where doors are open.
func _build_navigation(boundary: PackedVector2Array) -> void:
	var nav := NavigationPolygon.new()
	nav.agent_radius = NAV_AGENT_RADIUS
	var source := NavigationMeshSourceGeometryData2D.new()
	source.add_traversable_outline(boundary)
	for r in _blocked:
		source.add_obstruction_outline(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]))
	NavigationServer2D.bake_from_source_geometry_data(nav, source)
	var region := NavigationRegion2D.new()
	region.name = "Navigation"
	region.navigation_polygon = nav
	add_child(region)


func _build_area(area: Dictionary) -> Region:
	var region := Region.new()
	region.name = String(area.id).to_pascal_case()
	region.y_sort_enabled = true
	region.region_id = area.id
	region.display_name = area.name
	region.act = area.get("act", 1)
	region.rules = load(area.rules) if area.has("rules") else RULES
	region.outline = area.outline
	region.entry_card = area.get("card", &"")
	var box := _bounds(area.outline)
	region.size = box.size
	region.control_mode = area.get("control_mode", Region.ControlMode.CELLS)
	region.resident_macrophages = area.get("residents", 1)
	region.is_airway = area.get("is_airway", false)
	region.good_bacteria = area.get("good_bacteria", 0)
	region.keep_when_captured = area.get("keep_when_captured", false)
	region.immune_privileged = area.get("immune_privileged", false)
	region.outside_body = area.get("outside_body", false)
	if area.has("floor_color"):
		region.floor_color = area.floor_color
	if area.has("required"):
		region.required_colony = area.required
		region.required_transit = area.required
	if area.has("exit_rect"):
		region.exit_rect = area.exit_rect

	var rally := Marker2D.new()
	rally.name = "Rally"
	rally.position = area.get("rally", box.get_center())
	region.add_child(rally)
	var spawns := Node2D.new()
	spawns.name = "Spawns"
	region.add_child(spawns)
	for at in area.get("spawns", []):
		var vessel := Marker2D.new()
		vessel.set_script(VESSEL)
		vessel.position = at
		spawns.add_child(vessel)
	var cells := Node2D.new()
	cells.name = "Cells"
	cells.y_sort_enabled = true
	region.add_child(cells)
	for p in _cell_spots(area.outline, area.get("cells", 0), hash(area.id), _blocked):
		var cell := HOST_CELL.instantiate()
		cell.rules = region.rules
		cell.position = p
		cells.add_child(cell)
	return region


## Spread-out spots inside an outline (same every time for an area: seeded by its id).
## Cells keep this far from walls inside an area (nose hairs, ridges), so units can reach them.
const OBSTACLE_MARGIN := 24.0


static func _cell_spots(outline: PackedVector2Array, count: int, seed_value: int, blocked: Array[Rect2] = []) -> Array[Vector2]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var box := _bounds(outline)
	var spots: Array[Vector2] = []
	var tries := 0
	while spots.size() < count and tries < count * 400:
		tries += 1
		var p := Vector2(rng.randf_range(box.position.x, box.end.x), rng.randf_range(box.position.y, box.end.y))
		if not Geometry2D.is_point_in_polygon(p, outline) or _edge_distance(p, outline) < CELL_MARGIN:
			continue
		if blocked.any(func(r: Rect2) -> bool: return r.grow(OBSTACLE_MARGIN).has_point(p)):
			continue
		var crowded := false
		for s in spots:
			if s.distance_to(p) < CELL_SPACING:
				crowded = true
				break
		if not crowded:
			spots.append(p)
	return spots


static func _edge_distance(p: Vector2, outline: PackedVector2Array) -> float:
	var best := INF
	for i in outline.size():
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, outline[i], outline[(i + 1) % outline.size()])))
	return best


## The outer edge around all areas: their union (each grown a pixel so touching edges merge).
## Passages between areas are left open here; the doors (gates) close them.
static func outer_boundary(areas: Array) -> PackedVector2Array:
	var merged := PackedVector2Array()
	for area in areas:
		var grown := Geometry2D.offset_polygon(area.outline, 1.0)
		if grown.is_empty():
			continue
		if merged.is_empty():
			merged = grown[0]
			continue
		var union := Geometry2D.merge_polygons(merged, grown[0])
		for poly in union:
			if not Geometry2D.is_polygon_clockwise(poly): # skip holes, keep the outer edge
				merged = poly
				break
	return merged


static func _bounds(outline: PackedVector2Array) -> Rect2:
	var box := Rect2(outline[0], Vector2.ZERO)
	for p in outline:
		box = box.expand(p)
	return box


func _make_hazard(h: Dictionary) -> Node2D:
	var zone: Node2D = null
	match h.type:
		"mucus":
			zone = MucusZone.new()
		"conveyor":
			zone = ConveyorZone.new()
		"damage":
			zone = DamageZone.new()
	if zone == null:
		push_warning("OrganMap: unknown hazard type %s" % h.type)
		return null
	var rect: Rect2 = h.rect
	zone.position = rect.get_center()
	zone.set("size", rect.size)
	for key in h:
		if key != "type" and key != "rect":
			zone.set(key, h[key])
	return zone
