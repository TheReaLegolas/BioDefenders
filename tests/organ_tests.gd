class_name OrganTests
## Checks for the long-run base: body-shaped areas, organ walls, the map builder, acts and
## mutation trees (plan 2026-12-14-long-runs-foundation-flu).

const RULES := preload("res://config/global/region_rules.tres")
const L_SHAPE := [Vector2(0, 0), Vector2(400, 0), Vector2(400, 100), Vector2(100, 100), Vector2(100, 400), Vector2(0, 400)]


static func run(t: Node) -> void:
	print("Organ maps")
	await _polygon_regions(t)
	await _organ_walls(t)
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
