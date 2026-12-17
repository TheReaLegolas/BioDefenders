class_name FoodTests
## Integration checks for step 7 on the food (salmonella) route.

const ROUTE := preload("res://maps/food/food_route.tscn")


static func run(t: Node) -> void:
	print("Food route")
	var scene: Node2D = ROUTE.instantiate()
	t.add_child(scene)
	await RouteTests.frames(t, 3)
	var route: Route = scene.get_node("Route")
	var swarm: SwarmManager = scene.get_node("Swarm")
	var director: BodyDirector = scene.get_node("Body")
	var commander: Commander = scene.get_node("Route/Commander")
	var mouth := route.regions[0]
	var stomach := route.regions[1]
	var small := route.regions[2]
	var flagellated := swarm.config.form_slots[0]
	var encapsulated := swarm.config.form_slots[1]

	t.check(route.regions.size() == 4, "4 regions: mouth, stomach, small and large intestine")
	t.check(swarm.units.size() == 20, "the match starts with 20 bacteria")
	for u in swarm.units.duplicate():
		swarm.consume_unit(u)
	t.check(flagellated.throw_range_multiplier > 1.0, "flagellated bacteria are thrown farther")
	var good := 0
	for u in director.units:
		if u.stats.form == &"good_bacteria" and small.contains(u.global_position):
			good += 1
	t.check(good == small.good_bacteria, "good gut bacteria live in the small intestine (%d)" % good)

	# Transit: the mouth is captured by getting enough bacteria to the exit.
	var exit_center := mouth.global_position + mouth.exit_rect.get_center()
	for i in mouth.required_transit:
		swarm.spawn_unit(flagellated, exit_center + Vector2(randf_range(-20, 20), randf_range(-20, 20)), false)
	route.evaluate()
	t.check(mouth.state == Region.State.CAPTURED and route.gates[0].is_open, "reaching the exit crosses the mouth")
	for u in swarm.units.duplicate():
		swarm.consume_unit(u)
	route.evaluate()
	t.check(mouth.state == Region.State.CAPTURED, "a crossed region can't be lost")
	t.check(route.front_index == 1, "the stomach is the new front")

	# Bacteria don't settle in the stomach (not a colony region).
	var in_stomach := swarm.spawn_unit(flagellated, stomach.get_rect().get_center() + Vector2(0, -330), false)
	await RouteTests.frames(t, 150)
	t.check(is_instance_valid(in_stomach) == false or in_stomach.state != Unit.State.SETTLED, "bacteria don't settle in the stomach")

	# Acid hurts pathogens in the stomach.
	var acid_zone: DamageZone = scene.get_node("Route/Hazards/StomachAcid2")
	var victim := swarm.spawn_unit(encapsulated, acid_zone.global_position, false)
	var hp_before := victim.combatant.hp
	await RouteTests.frames(t, 70)
	t.check(not is_instance_valid(victim) or victim.combatant.hp < hp_before, "stomach acid damages bacteria")

	# Settling and dividing in the small intestine, away from good bacteria.
	# Patrolling macrophages would draw the bacterium into a fight; keep only the good bacteria.
	for u in director.units.duplicate():
		if u.stats.form != &"good_bacteria":
			u.queue_free()
	await RouteTests.frames(t, 2)
	var spot := _free_spot(small, director)
	var settler := swarm.spawn_unit(flagellated, spot, false)
	await RouteTests.frames(t, 160)
	t.check(is_instance_valid(settler) and settler.state == Unit.State.SETTLED, "a bacterium left alone settles in the intestine")
	if is_instance_valid(settler):
		settler._division_timer = 0.0
		var before := swarm.units.size()
		await RouteTests.frames(t, 2)
		t.check(swarm.units.size() == before + 1, "a settled bacterium divides in two")
		t.check(swarm.units[-1].state != Unit.State.FOLLOW, "while the region isn't taken, new bacteria stay in the colony")
		# A taken region with a big colony sends new bacteria on to the army instead
		# (otherwise the colony fills the whole army and nothing is left to move on with).
		small.state = Region.State.CAPTURED
		var extra: Array[Unit] = []
		for i in int(ceil(small.required_colony * Unit.COLONY_SPARE)):
			var u := swarm.spawn_unit(flagellated, settler.global_position + Vector2(randf_range(-30, 30), randf_range(-30, 30)), false)
			u.settle_now()
			extra.append(u)
		settler._division_timer = 0.0
		await RouteTests.frames(t, 2)
		t.check(swarm.units[-1].state == Unit.State.FOLLOW, "a full colony in a taken region sends new bacteria to the army")
		for u in extra:
			swarm.consume_unit(u)
		swarm.consume_unit(swarm.units[-1])
		small.state = Region.State.ENEMY
	t.check(small.colony_points() >= 1, "settled bacteria count toward control")

	# Good bacteria take up space: no settling right next to them.
	var good_one: ImmuneUnit = null
	for u in director.units:
		if u.stats.form == &"good_bacteria":
			good_one = u
			break
	var crowded := swarm.spawn_unit(flagellated, good_one.global_position + Vector2(10, 0), false)
	t.check(not crowded._can_settle_here(), "bacteria can't settle on top of good gut bacteria")

	# Antibiotic: hits bacteria (good ones too), never viruses.
	var good_hp := good_one.combatant.hp
	var red_hp := crowded.combatant.hp
	director.give_antibiotic()
	director._antibiotic_tick = 0.0
	await RouteTests.frames(t, 2)
	t.check(good_one.combatant.hp < good_hp, "antibiotics also kill good gut bacteria")
	t.check(not is_instance_valid(crowded) or crowded.combatant.hp < red_hp, "antibiotics damage salmonella")
	var virus := preload("res://config/red/forms/virus_normal.tres")
	var virus_unit := swarm.spawn_unit(virus, spot + Vector2(0, 60), false)
	t.check(Damage.apply(virus_unit, DamageInfo.create(5.0, DamageType.ANTIBIOTIC)) == 0.0, "antibiotics do nothing to a virus")

	# Biofilm built with E: three followers merge into a settled biofilm.
	commander.teleport(_free_spot(small, director) + Vector2(0, 40))
	for i in 4:
		swarm.spawn_unit(flagellated, commander.global_position)
	await RouteTests.frames(t, 2)
	t.check(not commander.use_special(), "E does nothing until Biofilm is bought")
	swarm.add_mutation(&"biofilm")
	var count_before := swarm.units.size()
	t.check(commander.use_special(), "E builds a biofilm in the intestine")
	var biofilm: Unit = null
	for u in swarm.units:
		if u.stats.is_structure:
			biofilm = u
	t.check(biofilm != null and biofilm.state == Unit.State.SETTLED and swarm.units.size() == count_before - 2,
		"the biofilm is settled and used up three followers")
	t.check(biofilm != null and float(biofilm.stats.resistances.get(DamageType.ANTIBIOTIC, 1.0)) < 1.0, "biofilm resists antibiotics")
	if biofilm:
		# Bacteria inside the slime are sheltered from phagocytes and antibiotics, not from spears.
		var inside := swarm.spawn_unit(flagellated, biofilm.global_position + Vector2(20, 0), false)
		var outside := swarm.spawn_unit(flagellated, biofilm.global_position + Vector2(biofilm.stats.shelter_radius + 40.0, 0), false)
		var hit_in := Damage.apply(inside, DamageInfo.create(1.0, DamageType.PHAGOCYTOSIS))
		var hit_out := Damage.apply(outside, DamageInfo.create(1.0, DamageType.PHAGOCYTOSIS))
		t.check(hit_in < hit_out * 0.5, "a biofilm shelters bacteria inside it from phagocytes (%.2f vs %.2f)" % [hit_in, hit_out])
		t.check(Damage.apply(inside, DamageInfo.create(1.0, DamageType.ANTIBIOTIC)) < 0.5, "a biofilm shelters bacteria from antibiotics")
		t.check(is_equal_approx(Damage.apply(inside, DamageInfo.create(1.0, DamageType.PHYSICAL)), 1.0), "a biofilm doesn't block plain hits")
		swarm.consume_unit(inside)
		swarm.consume_unit(outside)
	var radio: Array[String] = []
	var on_radio := func(text: String) -> void: radio.append(text)
	EventBus.radio.connect(on_radio)
	t.check(not commander.use_special(), "E has a cooldown")
	t.check(not radio.is_empty() and radio[-1].begins_with("Biofilm ready in"), "E on cooldown says when it's ready")
	commander.special_cooldown = 0.0
	commander.teleport(small.global_position + Vector2(-400, 360)) # back in the stomach
	await RouteTests.frames(t, 2)
	t.check(not commander.use_special() and radio[-1].begins_with("Biofilms only grow"), "E where bacteria can't settle says why")
	EventBus.radio.disconnect(on_radio)

	# Mutation: thicker capsule changes this match's copy, not the saved file.
	var shop: MutationShop = scene.get_node("Shop")
	GameState.add_mutation_points(10)
	var file_hp: float = (load("res://config/red/forms/salmonella_encapsulated.tres") as UnitStats).max_hp
	var old_capsule := swarm.spawn_unit(encapsulated, commander.global_position + Vector2(0, 200), false)
	var old_hp := old_capsule.combatant.hp
	for upgrade in shop.upgrades:
		if upgrade.id == &"thicker_capsule":
			shop.buy(upgrade)
	t.check(old_capsule.combatant.hp > old_hp, "thicker capsule also toughens bacteria already alive")

	# Buying a new form changes 5 followers at once; after that some offspring are born as it.
	for u in swarm.units.duplicate():
		swarm.consume_unit(u)
	for i in 8:
		swarm.spawn_unit(flagellated, commander.global_position)
	await RouteTests.frames(t, 2)
	var toxin := swarm.slot_for_form(&"toxin")
	for upgrade in shop.upgrades:
		if upgrade.id == &"unlock_toxin":
			shop.buy(upgrade)
	var toxins := swarm.units.filter(func(u: Unit) -> bool: return u.stats == toxin).size()
	t.check(toxins == SwarmManager.FIRST_MUTANTS, "buying toxin makers changes %d followers into them (%d)" % [SwarmManager.FIRST_MUTANTS, toxins])
	var born := 0
	for i in 400:
		if swarm.offspring_form(flagellated) == toxin:
			born += 1
	t.check(born > 60 and born < 140, "about a quarter of new offspring are toxin makers (%d of 400)" % born)
	t.check(swarm.offspring_form(toxin) == toxin, "toxin makers' offspring stay toxin makers")
	t.check(encapsulated.max_hp > file_hp and is_equal_approx((load("res://config/red/forms/salmonella_encapsulated.tres") as UnitStats).max_hp, file_hp),
		"thicker capsule upgrades this match only")

	GameState.end_match(&"loss", &"gave_up")
	t.get_tree().paused = false
	scene.queue_free()
	await RouteTests.frames(t, 2)


## A spot in the region out of the swarm's target search range of every immune unit.
	t.finished()

static func _free_spot(region: Region, director: BodyDirector) -> Vector2:
	var r := region.get_rect().grow(-80.0)
	for attempt in 200:
		var p := Vector2(randf_range(r.position.x, r.end.x), randf_range(r.position.y, r.end.y))
		var ok := true
		for u in director.units:
			if is_instance_valid(u) and u.global_position.distance_to(p) < 190.0:
				ok = false
				break
		if ok:
			return p
	return r.get_center()
