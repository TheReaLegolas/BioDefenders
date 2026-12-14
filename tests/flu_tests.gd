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
	await _paths(t, scene, swarm, route)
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


## Organ maps wind: units find their way around ridges and through doors, and when an area
## falls, the viruses idle behind march up to the new front.
static func _paths(t: Node, scene: Node, swarm: SwarmManager, route: Route) -> void:
	await RouteTests.frames(t, 2)
	var from := Vector2(1300, 360) # nasal cavity, between the top and middle ridges
	var goal := Vector2(1300, 540) # same cavity, below the middle ridge
	t.check(not swarm.can_reach(from, goal), "a ridge blocks the straight line")
	var wp := swarm.find_waypoint(from, goal)
	t.check(wp != Vector2.INF and swarm.can_reach(from, wp), "a unit gets a reachable waypoint around the ridge")
	var nose := route.regions[0]
	var unit := swarm.spawn_unit(VIRUS, Vector2(600, 300), false) # in the nostril, away from the commander
	unit.recall() # placed units start following: make it an idle one left behind
	unit._set_state(Unit.State.IDLE)
	swarm.blocks_alerts = true # interferon would refuse the neighbors (checked above)
	for c in nose.cells:
		c.infect(VIRUS)
	route.evaluate()
	swarm.blocks_alerts = false
	await RouteTests.frames(t, 1)
	t.check(unit.state == Unit.State.MARCHING and unit._march_target.distance_to(route.front_region().rally_point()) < 1.0,
		"taking an area sends the viruses idle behind marching to the new front")
	unit.queue_free()
