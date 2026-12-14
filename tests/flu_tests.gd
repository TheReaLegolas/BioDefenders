class_name FluTests
## Checks for the flu route's own mechanics: interferon warnings, irritation coughing and the
## mucus escalator (plan 2026-12-14-long-runs-foundation-flu, task 6).

const VIRUS := preload("res://config/red/forms/virus_normal.tres")
const FLU_RULES := preload("res://config/global/region_rules_flu.tres")


static func run(t: Node) -> void:
	print("Flu mechanics")
	var scene: Node2D = load("res://maps/droplet/droplet_route.tscn").instantiate()
	t.add_child(scene)
	await RouteTests.frames(t, 3)
	var swarm: SwarmManager = scene.get_node("Swarm")
	var director: BodyDirector = scene.get_node("Body")
	var route: Route = scene.get_node("Route")
	await _interferon(t, scene, swarm)
	_irritation(t, director, route)
	await _escalator(t, scene, swarm)
	GameState.end_match(&"loss", &"gave_up")
	t.get_tree().paused = false
	scene.queue_free()
	await RouteTests.frames(t, 2)
	t.finished()


static func _cell(scene: Node, at: Vector2) -> HostCell:
	var cell: HostCell = load("res://regions/host_cell.tscn").instantiate()
	cell.rules = FLU_RULES
	cell.position = at
	scene.add_child(cell)
	return cell


static func _interferon(t: Node, scene: Node, swarm: SwarmManager) -> void:
	var o := Vector2(-6000, -6000)
	var first := _cell(scene, o)
	var near := _cell(scene, o + Vector2(80, 0))
	var far := _cell(scene, o + Vector2(200, 0))
	await RouteTests.frames(t, 1)
	first.infect(VIRUS)
	t.check(near.is_alerted() and not far.is_alerted(), "an infected cell warns its neighbor at 80 px, not one at 200 px")
	t.check(not near.can_be_infected(), "a warned cell can't be infected")
	swarm.blocks_alerts = true
	var other := _cell(scene, o + Vector2(0, 400))
	var other_near := _cell(scene, o + Vector2(80, 400))
	await RouteTests.frames(t, 1)
	other.infect(VIRUS)
	t.check(not other_near.is_alerted(), "with NS1 (blocks_alerts) no warning goes out")
	swarm.blocks_alerts = false
	for c in [first, near, far, other, other_near]:
		c.queue_free()


static func _irritation(t: Node, director: BodyDirector, route: Route) -> void:
	t.check(is_equal_approx(director.cough_interval(0), director.config.cough_max_interval), "a calm airway coughs rarely")
	t.check(is_equal_approx(director.cough_interval(20), director.config.cough_min_interval), "20 infected airway cells: coughing as often as it gets")
	t.check(director.cough_interval(10) < director.config.cough_max_interval, "more infection, more coughing")


static func _escalator(t: Node, scene: Node, swarm: SwarmManager) -> void:
	var o := Vector2(-6000, 2000)
	var belt := ConveyorZone.new()
	belt.position = o
	belt.size = Vector2(200, 400)
	belt.flow = Vector2(0, -40)
	scene.add_child(belt)
	var unit := swarm.spawn_unit(VIRUS, o + Vector2(0, 100), false)
	await RouteTests.frames(t, 60)
	t.check(is_instance_valid(unit) and unit.global_position.y < o.y + 90.0, "the mucus escalator carries a unit up with no input")
	var y_before := unit.global_position.y
	swarm.mucus_multiplier = 0.25
	unit.global_position = o + Vector2(0, 100)
	await RouteTests.frames(t, 60)
	t.check(unit.global_position.y > y_before, "with neuraminidase the escalator carries you less far")
	swarm.mucus_multiplier = 1.0
	belt.queue_free()
