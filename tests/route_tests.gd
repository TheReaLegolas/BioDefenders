class_name RouteTests
## Integration checks for steps 2-5 on the real droplet route.

const ROUTE := preload("res://maps/droplet/droplet_route.tscn")
const VIRUS := preload("res://config/red/forms/virus_normal.tres")


static func frames(runner: Node, n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


static func run(t: Node) -> void:
	print("Droplet route")
	var scene: Node2D = ROUTE.instantiate()
	t.add_child(scene)
	await frames(t, 3)
	var route: Route = scene.get_node("Route")
	var swarm: SwarmManager = scene.get_node("Swarm")
	var director: BodyDirector = scene.get_node("Body")
	var match_controller: MatchController = scene.get_node("Match")
	var nose := route.regions[0]
	var throat := route.regions[1]

	t.check(GameState.in_match, "match started")
	t.check(swarm.units.size() == 12, "the match starts with an army of 12 viruses")
	for u in swarm.units.duplicate():
		swarm.consume_unit(u) # the checks below count units themselves
	var acts: Array[int] = []
	for region in route.regions:
		acts.append(region.act)
	t.check(route.regions.size() == 9 and route.front_index == 0 and nose.region_id == &"nostril", "9 areas, front is the nostril")
	t.check(acts == [1, 1, 1, 2, 2, 2, 3, 3, 3], "three acts of three areas")
	var cells_inside := true
	for region in route.regions:
		for c in region.cells:
			if not region.contains(c.global_position):
				cells_inside = false
	t.check(cells_inside, "every cell sits inside its own body area")
	var on_obstacle := 0
	for o in (load("res://maps/droplet/flu_layout.gd").build().obstacles as Array):
		var rect: Rect2 = (o.rect as Rect2).grow(18.0)
		for region in route.regions:
			for c in region.cells:
				if rect.has_point(c.global_position):
					on_obstacle += 1
	t.check(on_obstacle == 0, "no cell sits on a nose hair, ridge or vocal fold (%d do)" % on_obstacle)
	t.check(not route.gates[0].is_open, "the way into the nasal cavity starts closed")
	var in_nose := 0
	for u in director.units:
		if nose.contains(u.global_position):
			in_nose += 1
	t.check(in_nose == 1 and director.units.size() == 18, "resident macrophages: 1 in the nostril (first enemy alone), 18 in all (%d)" % director.units.size())
	t.check(swarm.is_unlocked(VIRUS) and not swarm.is_unlocked(swarm.config.form_slots[1]), "normal virus unlocked, mutant locked")

	# The structural checks below infect many cells at once; interferon warnings (FluTests)
	# would refuse neighbors, so switch them off here as the NS1 mutation does.
	swarm.blocks_alerts = true

	# A virus unit next to a healthy cell enters it.
	var cell: HostCell = nose.cells[0]
	var unit := swarm.spawn_unit(VIRUS, cell.global_position + Vector2(30, 0), false)
	var before := swarm.units.size()
	await frames(t, 40)
	t.check(cell.is_infected(), "idle virus walked into a healthy cell and infected it")
	t.check(swarm.units.size() == before - 1 and not is_instance_valid(unit), "the virus was used up entering the cell")
	t.check(cell.combatant.team == UnitTags.Team.RED, "infected cell is on the red team")
	t.check(not cell.combatant.can_be_hurt_by(DamageType.PHAGOCYTOSIS), "macrophages can't hurt an infected cell")
	t.check(cell.combatant.can_be_hurt_by(DamageType.KILLER_T), "killer T cells can")

	# Factory production.
	cell.state = HostCell.CellState.FACTORY
	cell._timer = 0.0
	before = swarm.units.size()
	await frames(t, 2)
	t.check(swarm.units.size() == before + 1, "a factory cell releases a new virus")

	# Capture the nose.
	for i in nose.required_cells():
		nose.cells[i].infect(VIRUS)
	route.evaluate()
	t.check(nose.state == Region.State.CAPTURED and route.front_index == 1, "nose captured at 100% control")
	t.check(route.gates[0].is_open, "gate to the throat opened")
	t.check(GameState.mutation_points == match_controller.points_per_capture, "capture gives mutation points")

	# Mutation shop.
	var shop: MutationShop = scene.get_node("Shop")
	t.check(shop.buy(shop.upgrades[0]) and swarm.is_unlocked(swarm.config.form_slots[1]), "mutation points unlock the mutant")

	# Killer T destroys a factory.
	var victim: HostCell = nose.cells[1]
	var killer := director._spawn(director.config.killer_t, nose)
	killer.global_position = victim.global_position + Vector2(10, 0)
	var destroyed := [false]
	var on_destroyed := func(c: Node, _type: StringName) -> void:
		if c == victim:
			destroyed[0] = true
	EventBus.factory_destroyed.connect(on_destroyed)
	await frames(t, 150)
	EventBus.factory_destroyed.disconnect(on_destroyed)
	t.check(destroyed[0] and victim.state == HostCell.CellState.DEAD, "killer T cell destroyed an infected cell")
	killer.queue_free()

	# Foothold in the throat, then lose it: retreat to the nose.
	for i in 3:
		throat.cells[i].infect(VIRUS)
	route.evaluate()
	t.check(throat.state == Region.State.CONTESTED, "foothold makes the throat contested")
	var far_unit := swarm.spawn_unit(VIRUS, throat.rally_point() + Vector2(100, 0), false)
	for c in throat.cells: # all of them: viruses marching up may have infected others too
		if c.is_infected():
			c.heal()
	for i in nose.cells.size():
		if not nose.cells[i].is_infected() and nose.cells[i].state != HostCell.CellState.DEAD:
			nose.cells[i].infect(VIRUS) # keep the nose safely held
	route.evaluate()
	t.check(match_controller.retreats == 1, "losing the throat foothold triggers a retreat")
	t.check(nose.contains(far_unit.global_position), "units in the throat retreated into the nose")

	# Cough throws pathogens out.
	for i in 10:
		swarm.spawn_unit(VIRUS, nose.rally_point(), false)
	in_nose = 0
	for u in swarm.units:
		if nose.contains(u.global_position):
			in_nose += 1
	var ejected := director.cough(nose)
	t.check(ejected > 0 and ejected < in_nose, "cough ejects part of the units (%d of %d)" % [ejected, in_nose])

	# Antibodies target the most common antigen.
	t.check(director.most_common_antigen() == &"flu_a", "antibodies are made against the antigen met most")

	# Lose the nose: pushed out of the body = game over.
	var ended := [&""]
	EventBus.match_ended.connect(func(result: StringName, _r: StringName) -> void: ended[0] = result, CONNECT_ONE_SHOT)
	for c in nose.cells:
		c.heal()
	route.evaluate()
	t.check(ended[0] == &"loss" and not GameState.in_match, "losing the entry region ends the match")
	t.get_tree().paused = false

	# Data logging.
	var last: Dictionary = DataLogger.data.matches.back()
	t.check(last.participant_code == "T-1" and last.result == "loss", "match was logged with code and result")
	t.check(last.retreats == 1 and (last.regions_captured as Array).has("nostril"), "log has retreats and captured regions")
	var csv := DataLogger.export_csv()
	t.check(csv.begins_with("participant_code,") and csv.contains("T-1"), "CSV export has a header and the match")
	t.check(DataLogger.export_json().contains("\"matches\""), "JSON export works")

	scene.queue_free()
	await frames(t, 2)
	t.finished()

