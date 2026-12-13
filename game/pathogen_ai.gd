class_name PathogenAI
extends Node
## Defense mode (design doc 14): the pathogen plays itself. Its units already do the biology on
## their own (viruses find and infect cells, factories release more, bacteria settle and divide).
## This node only seeds the infection and keeps pushing the front forward, region by region.

@export var route: Route
## The pathogen's swarm. Its commander is a hidden stand-in kept off the map.
@export var swarm: SwarmManager
## Index of the first region the pathogen holds at the start (earlier ones count as crossed).
@export var start_region: int = 0
## Seed: cells infected in the start region (cell regions) or units settled there (colonies).
@export var seed_count: int = 5
## Extra free units at the start.
@export var seed_units: int = 6
@export var push_interval: float = 12.0
## Share of the free pathogens in the regions behind the front sent forward each push.
@export_range(0.0, 1.0) var push_share: float = 0.5

var _push_timer := 0.0


func _ready() -> void:
	_seed.call_deferred()


func _seed() -> void:
	swarm.commander.process_mode = Node.PROCESS_MODE_DISABLED
	swarm.commander.visible = false
	swarm.commander.global_position = Vector2(-5000, -5000)
	# Regions before the start were crossed already (e.g. mouth and stomach for salmonella).
	for i in start_region:
		var crossed := route.regions[i]
		crossed.set_state(Region.State.CAPTURED)
		crossed.control = 100.0
		if i < route.gates.size():
			route.gates[i].set_open(true)
	route.front_index = start_region
	route._refresh_gates()
	var region := route.regions[start_region]
	var stats := swarm.config.form_slots[0]
	if region.control_mode == Region.ControlMode.CELLS:
		var cells := region.cells.duplicate()
		cells.shuffle()
		var infected := 0
		for cell: HostCell in cells:
			if infected < seed_count and cell.infect(stats):
				infected += 1
	else:
		var center := region.get_rect().get_center()
		for i in seed_count:
			var unit := swarm.spawn_unit(stats, center + Vector2(randf_range(-120, 120), randf_range(-120, 120)), false)
			if unit:
				unit.settle_now()
	var near := region.global_position + Vector2(region.size.x * 0.3, region.size.y * 0.5)
	for i in seed_units:
		swarm.spawn_unit(stats, near + Vector2(randf_range(-60, 60), randf_range(-60, 60)), false)


func _physics_process(delta: float) -> void:
	if not GameState.in_match:
		return
	_push_timer += delta
	if _push_timer < push_interval:
		return
	_push_timer = 0.0
	push()


## Sends free pathogens (from the front region and behind it) to where the front needs them:
## healthy cells for viruses, open ground for bacteria. Returns how many went.
func push() -> int:
	var front := route.front_region()
	if front == null:
		return 0
	var free: Array[Unit] = []
	for unit in swarm.units:
		var region := route.region_at(unit.global_position)
		if region == null or region.index > front.index:
			continue
		if unit.state == Unit.State.IDLE:
			free.append(unit)
		elif unit.state == Unit.State.SETTLED and not unit.stats.is_structure and region.index < front.index:
			free.append(unit) # bacteria detach from a held colony and spread forward
	free.shuffle()
	var goals := _goals(front)
	var sent := 0
	for i in int(ceil(free.size() * push_share)):
		free[i].march_to(goals[i % goals.size()] + Vector2(randf_range(-10, 10), randf_range(-10, 10)))
		sent += 1
	return sent


func _goals(front: Region) -> Array[Vector2]:
	var goals: Array[Vector2] = []
	for cell in front.cells:
		if cell.can_be_infected():
			goals.append(cell.global_position)
	if goals.is_empty():
		var r := front.get_rect().grow(-60.0)
		for i in 8:
			goals.append(Vector2(randf_range(r.position.x, r.end.x), randf_range(r.position.y, r.end.y)))
	goals.shuffle()
	return goals


## How much pathogen is left anywhere: free units plus infected cells.
func presence() -> int:
	var n := swarm.units.size()
	for region in route.regions:
		n += region.infected_count()
	return n
