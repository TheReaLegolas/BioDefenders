class_name OrganTests
## Checks for the long-run base: body-shaped areas, organ walls, the map builder, acts and
## mutation trees (plan 2026-12-14-long-runs-foundation-flu).

const RULES := preload("res://config/global/region_rules.tres")
const L_SHAPE := [Vector2(0, 0), Vector2(400, 0), Vector2(400, 100), Vector2(100, 100), Vector2(100, 400), Vector2(0, 400)]


static func run(t: Node) -> void:
	print("Organ maps")
	await _polygon_regions(t)
	await _organ_walls(t)
	await _map_builder(t)
	await _acts(t)
	t.finished()


static func _make_region(t: Node, outline: Array, at: Vector2) -> Region:
	var region := Region.new()
	region.rules = RULES
	region.position = at
	region.outline = PackedVector2Array(outline)
	t.add_child(region)
	return region


static func _polygon_regions(t: Node) -> void:
	var region := _make_region(t, L_SHAPE, Vector2(1000, 0))
	t.check(region.contains(Vector2(1050, 300)), "a point in the L's leg is inside")
	t.check(not region.contains(Vector2(1300, 300)), "a point in the L's missing corner is outside")
	t.check(region.get_rect() == Rect2(1000, 0, 400, 400), "the bounding box covers the outline")
	var all_inside := true
	for i in 200:
		if not region.contains(region.random_point()):
			all_inside = false
	t.check(all_inside, "random points always fall inside the polygon")
	region.queue_free()
	var box := Region.new()
	box.rules = RULES
	box.size = Vector2(960, 720)
	t.add_child(box)
	t.check(box.contains(Vector2(900, 700)) and not box.contains(Vector2(970, 10)) and box.get_rect() == Rect2(0, 0, 960, 720),
		"a region with no outline is still its size rectangle")
	box.queue_free()
	await RouteTests.frames(t, 1)


static func _organ_walls(t: Node) -> void:
	var o := Vector2(5000, 5000)
	var wall := OrganWall.new()
	wall.boundary = PackedVector2Array([o, o + Vector2(600, 0), o + Vector2(0, 600)])
	t.add_child(wall)
	var walker := CharacterBody2D.new()
	walker.collision_mask = PhysicsLayers.WORLD
	var shape := CollisionShape2D.new()
	shape.shape = CircleShape2D.new()
	(shape.shape as CircleShape2D).radius = 6.0
	walker.add_child(shape)
	walker.position = o + Vector2(100, 100)
	t.add_child(walker)
	await RouteTests.frames(t, 2)
	for i in 180:
		walker.move_and_collide(Vector2(200, 200) / 60.0)
	var inside := Geometry2D.is_point_in_polygon(walker.global_position, wall.boundary)
	t.check(inside, "a walker can't leave through a slanted organ wall")
	var query := PhysicsRayQueryParameters2D.create(o + Vector2(100, 100), o + Vector2(900, 900), PhysicsLayers.THROW_BLOCK)
	var hit := wall.get_world_2d().direct_space_state.intersect_ray(query)
	t.check(not hit.is_empty() and Geometry2D.is_point_in_polygon(hit.position - (hit.position - (o + Vector2(100, 100))).normalized() * 6.0, wall.boundary),
		"a throw past the organ wall is stopped inside the map")
	walker.queue_free()
	wall.queue_free()
	await RouteTests.frames(t, 1)


static func _map_builder(t: Node) -> void:
	var route := Route.new()
	route.name = "Route"
	var map := OrganMap.new()
	map.layout = load("res://tests/fixtures/two_area_layout.gd")
	route.add_child(map)
	for part in ["Regions", "Gates", "Hazards"]:
		var node := Node2D.new()
		node.name = part
		route.add_child(node)
	var commander := Node2D.new()
	commander.name = "Commander"
	route.add_child(commander)
	var holder := Node2D.new()
	holder.position = Vector2(20000, 0) # well away from anything else in the test tree
	t.add_child(holder)
	holder.add_child(route)
	await RouteTests.frames(t, 2)
	t.check(route.regions.size() == 2 and route.regions[0].region_id == &"first" and route.regions[1].index == 1,
		"the builder makes both areas in order")
	t.check(route.regions[0].cells.size() == 8 and route.regions[1].cells.size() == 6, "each area gets its number of cells")
	var all_inside := true
	for region in route.regions:
		for cell in region.cells:
			if not region.contains(cell.global_position):
				all_inside = false
	t.check(all_inside, "every cell sits inside its own area")
	t.check(route.regions[1].act == 2, "areas keep their act")
	t.check(route.gates.size() == 1 and not route.gates[0].is_open, "the door between the areas starts closed")
	t.check(commander.global_position.is_equal_approx(holder.global_position + Vector2(120, 300)), "the commander starts at the layout's start")
	t.check(route.get_node("Hazards").get_child_count() == 1 and map.get_node("Walls").get_child_count() == 2,
		"hazards, the organ wall and obstacles are built")
	holder.queue_free()
	await RouteTests.frames(t, 1)


static func _acts(t: Node) -> void:
	var holder := Node2D.new()
	holder.position = Vector2(30000, 0)
	var route := Route.new()
	route.name = "Route"
	var regions := Node2D.new()
	regions.name = "Regions"
	route.add_child(regions)
	var acts := [1, 1, 2, 3]
	for i in acts.size():
		var region := Region.new()
		region.rules = RULES
		region.region_id = StringName("area%d" % i)
		region.position = Vector2(i * 1000, 0)
		region.size = Vector2(900, 600)
		region.act = acts[i]
		regions.add_child(region)
	holder.add_child(route)
	var director := ActDirector.new()
	director.route = route
	holder.add_child(director)
	t.add_child(holder)
	await RouteTests.frames(t, 1)
	var started: Array[int] = []
	var on_act := func(act: int) -> void: started.append(act)
	EventBus.act_started.connect(on_act)
	route.front_index = 1
	EventBus.front_changed.emit(&"area1")
	t.check(started.is_empty() and director.current_act == 1, "moving on inside act 1 starts no act")
	route.front_index = 2
	EventBus.front_changed.emit(&"area2")
	EventBus.front_changed.emit(&"area2")
	t.check(started == [2] and director.current_act == 2, "reaching an act-2 area starts act 2 once")
	var bar = load("res://ui/hud/region_bar.gd").new()
	bar.route = route
	t.check(bar.visible_regions().size() == 1 and bar.visible_regions()[0].region_id == &"area2", "the region bar shows only the current act's areas")
	bar.free()
	EventBus.act_started.disconnect(on_act)
	holder.queue_free()
	await RouteTests.frames(t, 1)
