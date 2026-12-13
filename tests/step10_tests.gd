class_name Step10Tests
## Checks for step 10: unlocks, achievements, records, and the three secret diseases.

const TB := preload("res://maps/tuberculosis/tuberculosis_route.tscn")
const RABIES := preload("res://maps/rabies/rabies_route.tscn")


static func run(t: Node) -> void:
	_progression(t)
	await _tuberculosis(t)
	await _rabies(t)
	_superbug(t)
	t.check(Sfx._streams.size() == 15, "all 15 sound effects load")
	t.check(Sfx._music_tracks.size() == 3 and Sfx._music_tracks[&"attack"].loop_mode == AudioStreamWAV.LOOP_FORWARD,
		"the 3 music tracks load and loop")
	t.check(not Sfx._music.playing, "no music during tests")
	t.finished()


static func _progression(t: Node) -> void:
	print("Progression")
	var profile := {"wins": ["droplet", "droplet", "food"], "achievements": []}
	t.check(not Progression.is_unlocked(&"tuberculosis", profile), "TB stays locked with 2 different routes won")
	profile.wins.append("defense_droplet")
	t.check(not Progression.is_unlocked(&"tuberculosis", profile), "defense wins don't count toward secret diseases")
	profile.wins.append("hands")
	t.check(Progression.is_unlocked(&"tuberculosis", profile) and not Progression.is_unlocked(&"rabies", profile), "3 routes unlock TB, not rabies")
	profile.wins.append_array(["wound", "mosquito"])
	t.check(Progression.is_unlocked(&"rabies", profile), "all 5 routes unlock rabies")

	var record := {"route": "food", "mode": "attack", "result": "win", "retreats": 0, "throws_by_form": {"flagellated": 12},
		"difficulty": "normal", "duration_seconds": 250.0, "antibiotic_event": true}
	var earned := Progression.check_match(record, profile)
	t.check(Progression.is_unlocked(&"superbug", profile), "winning a bacterial match through antibiotics unlocks the superbug")
	t.check(earned.has(&"no_retreat") and earned.has(&"one_form") and earned.has(&"speedy") and earned.has(&"all_routes"),
		"achievements: no retreat, one form, under 5 minutes, all routes")
	t.check(Progression.check_match(record, profile).is_empty(), "an achievement is only earned once")
	var defense_record := {"route": "defense_droplet", "mode": "defense", "result": "win", "defense": {"antibiotics_used": 0}}
	earned = Progression.check_match(defense_record, profile)
	t.check(earned.has(&"defender") and earned.has(&"doctors_orders"), "defense win without antibiotics: two achievements")

	# Records board keeps the 5 fastest, fastest first.
	var saved_code := GameState.participant_code
	for i in 7:
		GameState.participant_code = "R-%d" % i
		DataLogger._add_to_leaderboard("test_route", "normal", 300.0 - i * 10.0)
	GameState.participant_code = saved_code
	var board := DataLogger.leaderboard(&"test_route")
	t.check(board.size() == 5 and board[0].code == "R-6" and float(board[0].time) < float(board[4].time), "records board keeps the 5 fastest")
	DataLogger.data.leaderboards.erase("test_route")


static func _tuberculosis(t: Node) -> void:
	print("Tuberculosis")
	var scene: Node2D = TB.instantiate()
	t.add_child(scene)
	await RouteTests.frames(t, 3)
	var swarm: SwarmManager = scene.get_node("Swarm")
	var director: BodyDirector = scene.get_node("Body")
	var route: Route = scene.get_node("Route")
	t.check(route.regions[2].control_mode == Region.ControlMode.COLONY and route.regions[0].control_mode == Region.ControlMode.TRANSIT,
		"TB crosses the airways and settles in the lungs")
	var tb := swarm.config.form_slots[0]
	var macrophage: ImmuneUnit = null
	for u in director.units:
		if u.stats.form == &"macrophage":
			macrophage = u
			break
	var unit := swarm.spawn_unit(tb, macrophage.global_position + Vector2(200, 0), false)
	var before := swarm.units.size()
	var lost := [0]
	var on_died := func(c: Combatant, _i: DamageInfo) -> void:
		if c == unit.combatant:
			lost[0] += 1
	EventBus.unit_died.connect(on_died)
	Damage.apply(unit, DamageInfo.create(999.0, DamageType.PHAGOCYTOSIS, macrophage))
	EventBus.unit_died.disconnect(on_died)
	await RouteTests.frames(t, 2)
	t.check(lost[0] == 0 and swarm.units.size() == before - 1 and macrophage.hidden_count == 1,
		"a swallowed TB bacterium isn't killed: it hides inside the macrophage")
	t.check(Damage.apply(swarm.spawn_unit(tb, Vector2(100, 100), false), DamageInfo.create(10.0, DamageType.ANTIBIOTIC)) < 10.0,
		"TB's waxy coat resists antibiotics")
	macrophage._hidden_timer = 0.0
	var count := swarm.units.size()
	await RouteTests.frames(t, 2)
	t.check(swarm.units.size() == count + 2 and not is_instance_valid(macrophage), "it multiplies inside and bursts the macrophage (2 come out)")
	GameState.end_match(&"loss", &"gave_up")
	scene.queue_free()
	await RouteTests.frames(t, 2)


static func _rabies(t: Node) -> void:
	print("Rabies")
	var scene: Node2D = RABIES.instantiate()
	t.add_child(scene)
	await RouteTests.frames(t, 3)
	var route: Route = scene.get_node("Route")
	var swarm: SwarmManager = scene.get_node("Swarm")
	var director: BodyDirector = scene.get_node("Body")
	var nerve := route.regions[1]
	t.check(route.regions.size() == 4 and nerve.immune_privileged and not route.regions[0].immune_privileged,
		"bite -> nerve -> spinal cord -> brain; the nervous system is immune-privileged")
	for i in 6:
		swarm.spawn_unit(swarm.config.form_slots[0], nerve.get_rect().get_center() + Vector2(i * 8, 0), false)
	var count := director.units.size()
	director._send_waves()
	var in_nerve := 0
	for u in director.units:
		if nerve.contains(u.global_position):
			in_nerve += 1
	t.check(in_nerve == 0, "no immune waves follow the virus into the nerve")
	var news: Array[String] = []
	var on_news := func(text: String) -> void: news.append(text)
	EventBus.news.connect(on_news)
	EventBus.day_changed.emit(2)
	EventBus.news.disconnect(on_news)
	t.check(news.has(Texts.get_text("news.rabies_vaccine")), "day 2: the doctor gives rabies shots")
	GameState.end_match(&"loss", &"gave_up")
	scene.queue_free()
	await RouteTests.frames(t, 2)


static func _superbug(t: Node) -> void:
	print("Superbug")
	var mrsa := load("res://config/red/forms/mrsa_normal.tres") as UnitStats
	var staph := load("res://config/red/forms/staph_normal.tres") as UnitStats
	t.check(mrsa.immunities.has(DamageType.ANTIBIOTIC) and not staph.immunities.has(DamageType.ANTIBIOTIC), "MRSA ignores antibiotics, normal staph doesn't")
	t.check(Routes.get_route(&"superbug").scene != "" and ResourceLoader.exists(Routes.get_route(&"superbug").scene), "the superbug route exists")
