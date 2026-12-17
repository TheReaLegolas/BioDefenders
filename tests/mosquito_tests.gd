class_name MosquitoTests
## Integration checks for the mosquito (malaria) route: the parasite's life cycle.

const ROUTE := preload("res://maps/mosquito/mosquito_route.tscn")


static func run(t: Node) -> void:
	print("Mosquito route")
	var scene: Node2D = ROUTE.instantiate()
	t.add_child(scene)
	await RouteTests.frames(t, 3)
	var route: Route = scene.get_node("Route")
	var swarm: SwarmManager = scene.get_node("Swarm")
	var director: BodyDirector = scene.get_node("Body")
	var killer_t: ImmuneStats = director.config.killer_t
	var liver := route.regions[1]
	var rbc_region := route.regions[2]
	var sporozoite := swarm.config.form_slots[0]
	var merozoite := swarm.config.form_slots[1]

	t.check(route.regions.size() == 3 and swarm.units.size() == 16, "Blood -> Liver -> Red blood cells, 16 sporozoites to start")
	t.check(not swarm.is_unlocked(merozoite), "merozoites aren't available until the liver stage is done")
	for u in swarm.units.duplicate():
		swarm.consume_unit(u)

	var liver_cell: HostCell = liver.cells[0]
	var red_cell: HostCell = rbc_region.cells[0]
	t.check(liver_cell.accepts(sporozoite) and not red_cell.accepts(sporozoite), "sporozoites infect liver cells, not red blood cells")
	t.check(red_cell.accepts(merozoite) and not liver_cell.accepts(merozoite), "merozoites infect red blood cells, not liver cells")
	var virus := preload("res://config/red/forms/virus_normal.tres")
	t.check(not liver_cell.accepts(virus), "a flu virus can't use these cells")

	# Liver stage: silent, then the cell bursts and releases merozoites.
	liver_cell.infect(sporozoite)
	t.check(director.red_presence(liver).cells == 0, "the immune system doesn't notice the liver stage")
	liver_cell.state = HostCell.CellState.FACTORY
	liver_cell._timer = 0.0
	await RouteTests.frames(t, 2)
	var merozoites := 0
	for u in swarm.units:
		if u.stats.form == &"merozoite":
			merozoites += 1
	t.check(merozoites == sporozoite.burst_count and liver_cell.state == HostCell.CellState.DEAD,
		"the liver cell burst, releasing %d merozoites" % merozoites)
	t.check(swarm.is_unlocked(merozoite), "merozoites unlock when they first appear")

	# Infected red blood cells: no killer T (no MHC I), but phagocytes (the spleen) remove them.
	red_cell.infect(merozoite)
	t.check(red_cell.combatant.can_be_hurt_by(DamageType.PHAGOCYTOSIS) and not red_cell.combatant.can_be_hurt_by(killer_t.damage_type),
		"infected red blood cells: killer T can't touch them, phagocytes can")
	var before := swarm.units.size()
	red_cell.state = HostCell.CellState.FACTORY
	red_cell._timer = 0.0
	await RouteTests.frames(t, 2)
	t.check(swarm.units.size() == before + merozoite.burst_count, "an infected red blood cell bursts into %d merozoites" % merozoite.burst_count)

	# The liver can't be lost once the parasite has moved on.
	t.check(liver.keep_when_captured, "the liver stage isn't lost once captured")
	t.check(director.config.antibiotic_day == 0, "no antibiotic event on the malaria route")

	GameState.end_match(&"loss", &"gave_up")
	scene.queue_free()
	await RouteTests.frames(t, 2)
	t.finished()
