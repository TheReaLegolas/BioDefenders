class_name DefenseTests
## Integration checks for defense mode (step 9).

const FLU := preload("res://maps/defense/droplet_defense.tscn")
const FOOD := preload("res://maps/defense/food_defense.tscn")


static func run(t: Node) -> void:
	await _flu(t)
	await _food(t)
	t.finished()


static func _flu(t: Node) -> void:
	print("Defense mode: flu")
	var scene: Node2D = FLU.instantiate()
	t.add_child(scene)
	await RouteTests.frames(t, 3)
	var route: Route = scene.get_node("Route")
	var immune: SwarmManager = scene.get_node("Swarm")
	var pathogen: PathogenAI = scene.get_node("Pathogen")
	var defense: DefenseController = scene.get_node("Defense")
	var general: Commander = scene.get_node("Route/Commander")
	var nose := route.regions[0]

	t.check(GameState.mode == &"defense" and GameState.in_match, "defense match started")
	t.check(general.team == UnitTags.Team.BLUE and immune.units.size() == 13, "you lead the immune system: 13 cells to start")
	t.check(nose.infected_count() == pathogen.seed_count, "the infection starts in the nose (%d infected cells)" % nose.infected_count())
	t.check(not immune.is_unlocked(immune.slot_for_form(&"killer_t")) and not immune.is_unlocked(immune.slot_for_form(&"b_cell")),
		"killer T and B cells aren't ready on day 1")
	t.check(get_tree_swarm(t) == pathogen.swarm, "cells release viruses into the pathogen's swarm, not yours")

	# A neutrophil can't harm an infected cell, a killer T cell can.
	var cell: HostCell = null
	for c in nose.cells:
		if c.is_infected():
			cell = c
			break
	var neutrophil := immune.spawn_unit(immune.slot_for_form(&"neutrophil"), cell.global_position + Vector2(20, 0), false)
	var found := neutrophil._find_target()
	t.check(found != cell.combatant, "a neutrophil doesn't go after an infected cell")
	immune.unlock_form(&"killer_t")
	for u in pathogen.swarm.units.duplicate():
		pathogen.swarm.consume_unit(u) # keep the killer T's attention on the cell
	var killer := immune.spawn_unit(immune.slot_for_form(&"killer_t"), cell.global_position + Vector2(20, 0), false)
	await RouteTests.frames(t, 200)
	t.check(cell.state == HostCell.CellState.DEAD, "your killer T cell destroyed the virus factory")

	# Fever: slows the pathogen, costs body energy.
	defense.toggle_fever()
	await RouteTests.frames(t, 60)
	t.check(defense.fever_on and GameState.red_speed_multiplier < 1.0 and defense.body_energy < 100.0, "fever slows the pathogen and uses body energy")
	defense.toggle_fever()
	t.check(GameState.red_speed_multiplier == 1.0, "fever off")

	# Antibiotics against a virus: nothing happens, and it's logged as misuse.
	var virus := pathogen.swarm.spawn_unit(pathogen.swarm.config.form_slots[0], cell.global_position + Vector2(0, 200), false)
	var hp := virus.combatant.hp
	t.check(defense.give_antibiotic() and defense.antibiotic_misuse == 1, "antibiotics for a virus are logged as misuse")
	await RouteTests.frames(t, 3)
	t.check(virus.combatant.hp == hp, "antibiotics don't hurt the flu virus")

	# The pathogen AI pushes free units toward the front.
	var front := route.front_region()
	t.check(front == nose, "the front is still the nose")

	# Clearing every microbe wins.
	var result := [&""]
	var on_end := func(r: StringName, _reason: StringName) -> void: result[0] = r
	EventBus.match_ended.connect(on_end)
	for u in pathogen.swarm.units.duplicate():
		pathogen.swarm.consume_unit(u)
	for region in route.regions:
		region.heal_all_cells()
	defense._elapsed = 20.0
	await RouteTests.frames(t, 70)
	EventBus.match_ended.disconnect(on_end)
	t.check(result[0] == &"win", "no microbes left anywhere: Ali is healthy (defense win)")
	var report := DoctorsReport.build(&"win", route, null)
	t.check(report.has(Texts.get_text("report.defense_antibiotic_misuse")), "the doctor's report mentions antibiotics given for a virus")
	var last: Dictionary = DataLogger.data.matches.back()
	t.check(last.mode == "defense" and int(last.defense.antibiotics_vs_virus) == 1, "defense match logged with mode and antibiotic misuse")

	t.get_tree().paused = false
	scene.queue_free()
	await RouteTests.frames(t, 2)


static func _food(t: Node) -> void:
	print("Defense mode: salmonella")
	var scene: Node2D = FOOD.instantiate()
	t.add_child(scene)
	await RouteTests.frames(t, 3)
	var route: Route = scene.get_node("Route")
	var pathogen: PathogenAI = scene.get_node("Pathogen")
	var defense: DefenseController = scene.get_node("Defense")
	var small := route.regions[2]

	t.check(route.front_index == 2 and route.regions[1].state == Region.State.CAPTURED, "salmonella already got past the stomach")
	t.check(small.colony_points() >= pathogen.seed_count, "a colony is settled in the small intestine")
	var good: ImmuneUnit = null
	for node in t.get_tree().get_nodes_in_group(ImmuneUnit.GROUP):
		if (node as ImmuneUnit).stats.form == &"good_bacteria":
			good = node
			break
	t.check(good != null, "good gut bacteria live here")

	var bacterium := pathogen.swarm.units[0]
	var good_hp := good.combatant.hp
	defense.give_antibiotic()
	await RouteTests.frames(t, 3)
	t.check(good.combatant.hp < good_hp, "antibiotics hit the good gut bacteria too")
	t.check(not is_instance_valid(bacterium) or bacterium.combatant.hp < bacterium.stats.max_hp, "antibiotics hit salmonella")
	var before := float(pathogen.swarm.config.form_slots[0].resistances.get(DamageType.ANTIBIOTIC, 1.0))
	defense._antibiotic_left = 0.0
	defense.give_antibiotic()
	var after := float(pathogen.swarm.config.form_slots[0].resistances.get(DamageType.ANTIBIOTIC, 1.0))
	t.check(after < before, "a second dose leaves more resistant bacteria (%.2f -> %.2f)" % [before, after])

	# The pathogen taking the last region loses the match.
	var result := [&""]
	var on_end := func(_r: StringName, reason: StringName) -> void: result[0] = reason
	EventBus.match_ended.connect(on_end)
	route.all_captured.emit()
	EventBus.match_ended.disconnect(on_end)
	t.check(result[0] == &"defense_overrun", "the infection taking the whole route is a loss")

	t.get_tree().paused = false
	scene.queue_free()
	await RouteTests.frames(t, 2)


static func get_tree_swarm(t: Node) -> SwarmManager:
	return t.get_tree().get_first_node_in_group(SwarmManager.GROUP) as SwarmManager
