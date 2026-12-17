extends Node
## Headless checks for the shared contracts and the step-1 Pikmin system.
## Run:  Godot --headless --path . res://tests/test_runner.tscn
## Exit code 0 = all passed.

const TEST_MAP := preload("res://maps/test/test_map.tscn")
const VIRUS_NORMAL := preload("res://config/red/forms/virus_normal.tres")
const VIRUS_MUTANT := preload("res://config/red/forms/virus_mutant.tres")

var _failures: PackedStringArray = []
var _checks := 0
## Each suite calls finished() at its end. A script error inside a suite stops it silently,
## so a missing finish is reported as a failure.
var _suites_finished := 0
const SUITES := 8


func _ready() -> void:
	DataLogger.save_enabled = false
	Sfx.enabled = false # no sound in tests (and no playback left alive at exit)
	GameState.participant_code = "T-1"
	_test_damage_contract()
	_test_tags()
	await _test_swarm()
	await RouteTests.run(self)
	await FoodTests.run(self)
	await Step8Tests.run(self)
	await MosquitoTests.run(self)
	await DefenseTests.run(self)
	await Step10Tests.run(self)
	await OrganTests.run(self)
	await FluTests.run(self)
	if _suites_finished != SUITES:
		_failures.append("only %d of %d test suites ran to the end (script error?)" % [_suites_finished, SUITES])
	print("\n%d checks, %d failed" % [_checks, _failures.size()])
	for f in _failures:
		print("  FAIL: ", f)
	get_tree().quit(1 if _failures.size() > 0 else 0)


func finished() -> void:
	_suites_finished += 1


func check(condition: bool, label: String) -> void:
	_checks += 1
	if condition:
		print("  ok   ", label)
	else:
		_failures.append(label)
		print("  FAIL ", label)


func _make_combatant(stats: UnitStats, team: UnitTags.Team) -> Combatant:
	var body := Node2D.new()
	var c := Combatant.new()
	c.name = "Combatant"
	c.stats = stats
	c.team = team
	body.add_child(c)
	add_child(body)
	return c


func _test_damage_contract() -> void:
	print("Damage contract")
	var virus := _make_combatant(VIRUS_NORMAL, UnitTags.Team.RED)
	var hp := virus.hp
	check(Damage.apply(virus.body, DamageInfo.create(3.0, DamageType.ANTIBIOTIC)) == 0.0,
		"antibiotic does nothing to a virus")
	check(virus.hp == hp, "virus hp unchanged after antibiotic")
	check(Damage.apply(virus.body, DamageInfo.create(2.0, DamageType.PHYSICAL)) == 2.0,
		"physical damage applies")

	var mutant := _make_combatant(VIRUS_MUTANT, UnitTags.Team.RED)
	var matched := Damage.apply(virus, DamageInfo.antibody(1.0, &"flu_a"))
	var mismatched := Damage.apply(mutant, DamageInfo.antibody(1.0, &"flu_a"))
	check(matched == 1.0, "antibody against flu_a hits the normal virus fully")
	check(mismatched < matched, "antibody against flu_a barely hits the mutant (%.2f)" % mismatched)

	var resist := VIRUS_NORMAL.duplicate() as UnitStats
	resist.resistances = {DamageType.PHAGOCYTOSIS: 0.5}
	var tank := _make_combatant(resist, UnitTags.Team.RED)
	check(Damage.apply(tank, DamageInfo.create(2.0, DamageType.PHAGOCYTOSIS)) == 1.0, "resistance multiplier")

	var deaths := [0]
	var on_died := func(_c: Combatant, _i: DamageInfo) -> void: deaths[0] += 1
	EventBus.unit_died.connect(on_died)
	Damage.apply(virus, DamageInfo.create(100.0, DamageType.PHYSICAL))
	Damage.apply(virus, DamageInfo.create(100.0, DamageType.PHYSICAL))
	EventBus.unit_died.disconnect(on_died)
	check(not virus.is_alive and deaths[0] == 1, "death fires EventBus.unit_died exactly once")
	for c in [virus, mutant, tank]:
		c.body.queue_free()


func _test_tags() -> void:
	print("Unit tags")
	var cell := _make_combatant(VIRUS_NORMAL, UnitTags.Team.NEUTRAL)
	check(cell.is_in_group(&"team_neutral"), "combatant joins its team group")
	cell.team = UnitTags.Team.RED
	check(cell.is_in_group(&"team_red") and not cell.is_in_group(&"team_neutral"), "set_team moves groups")
	check(UnitTags.are_hostile(UnitTags.Team.RED, UnitTags.Team.BLUE), "red vs blue hostile")
	check(not UnitTags.are_hostile(UnitTags.Team.RED, UnitTags.Team.NEUTRAL), "neutral cells are not enemies")
	cell.body.queue_free()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _test_swarm() -> void:
	print("Swarm (test map)")
	var map: Node2D = TEST_MAP.instantiate()
	add_child(map)
	var swarm: SwarmManager = map.get_node("Swarm")
	var commander: Commander = map.get_node("Entities/Commander")
	await _frames(2)
	check(swarm.units.size() == 34, "start army spawned (%d)" % swarm.units.size())
	var counts := swarm.get_counts()
	check(counts[0].swarm == 20 and counts[1].swarm == 8 and counts[2].swarm == 6, "counts per form")

	# Followers gather behind the commander.
	await _frames(90)
	var far := 0
	for u in swarm.units:
		if u.global_position.distance_to(commander.global_position) > 90.0:
			far += 1
	check(far == 0, "swarm gathers around the commander (%d far away)" % far)

	# Movement.
	var start_x := commander.global_position.x
	Input.action_press("move_right")
	await _frames(20)
	Input.action_release("move_right")
	check(commander.global_position.x > start_x + 20.0, "WASD moves the commander")

	# Throw at an empty spot: unit flies, lands, goes idle.
	swarm.select_slot(1)
	var aim := commander.global_position + Vector2(0, 100)
	var thrown := swarm.throw_selected(aim)
	check(thrown != null and thrown.stats.form == &"mutant", "throw uses the selected form")
	check(thrown != null and thrown.state == Unit.State.THROWN, "thrown unit is airborne")
	check(swarm.throw_selected(aim) == null, "throw cooldown prevents a double throw")
	await _frames(40)
	check(thrown.state == Unit.State.IDLE, "thrown unit landed and is idle (state %d)" % thrown.state)
	check(thrown.global_position.distance_to(aim) < 8.0, "landed at the aim point")
	check(swarm.get_counts()[1].field == 1, "HUD count: 1 mutant in the field")

	# Whistle brings it back.
	swarm.recall_in_radius(commander.global_position, 140.0)
	check(thrown.state == Unit.State.RETURNING, "whistle recalls idle unit")
	await _frames(90)
	check(thrown.state == Unit.State.FOLLOW, "recalled unit rejoined the swarm")

	# Throwing at a training target: unit attacks it.
	var target: Combatant = Combatant.of(map.get_node("Entities/Target1"))
	commander.global_position = target.body.global_position + Vector2(-80, 0)
	await _frames(60)
	swarm.select_slot(0)
	var attacker := swarm.throw_selected(target.body.global_position)
	await _frames(40)
	check(attacker.state == Unit.State.ATTACKING, "unit thrown at a target attacks it")
	var hp_before := target.hp
	await _frames(40)
	check(target.hp < hp_before, "target takes damage (%.0f -> %.0f)" % [hp_before, target.hp])

	# Q spear attack.
	commander.global_position = target.body.global_position + Vector2(-15, 0)
	commander.aim_direction = Vector2.RIGHT
	hp_before = target.hp
	check(commander.melee() == 1 and target.hp < hp_before, "Q spear hits the target in front")

	# Region edge blocks throws; low obstacle does not.
	var blocked := swarm.compute_landing(Vector2(960, 300), Vector2(1100, 300))
	check(blocked.blocked and (blocked.point as Vector2).x < 1000.0, "can't throw across a region edge")
	var over := swarm.compute_landing(Vector2(300, 300), Vector2(470, 300))
	check(not over.blocked, "can throw over a low obstacle")

	# Unit cap.
	while swarm.spawn_unit(VIRUS_NORMAL, commander.global_position) != null:
		pass
	check(swarm.units.size() == swarm.config.max_units, "unit cap holds at %d" % swarm.config.max_units)

	map.queue_free()
