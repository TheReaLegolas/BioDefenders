class_name DefenseController
extends Node
## Defense mode (design doc 14): you command the immune system against a pathogen that plays
## itself (PathogenAI). Same regions, same Pikmin controls, from the other side.
##   Win  - no pathogen left anywhere.
##   Lose - the pathogen captures the last region.
## Teaching tools (all real):
##   Antibiotic (E) - kills bacteria (good gut bacteria too), does nothing to viruses.
##                    Every extra dose breeds more resistant bacteria.
##   Fever (F)      - slows the pathogen and its reproduction, but tires the body.
##   Vaccine        - B cells and their antibodies are ready from day one.
##   Adaptive cells - killer T and B cells only join after a few days, like in a real infection.

const GROUP := &"defense_controller"

@export var route: Route
## The player's immune swarm.
@export var swarm: SwarmManager
@export var pathogen: PathogenAI
@export var general: Commander
## Day lengths and adaptive-immunity days come from the route's body config.
@export var body: BodyConfig
## For the good gut bacteria that live in some regions (they're on the body's side).
@export var resident_scene: PackedScene

@export_group("Reinforcements")
## New immune cells arrive from the blood this often.
@export var reinforce_interval: float = 6.0
@export var reinforce_count: int = 2

## The pathogen's reproduction speed in defense mode (1.0 = as fast as in attack mode).
@export var pathogen_pace: float = 0.55

@export_group("Fever (F)")
@export var fever_speed_multiplier: float = 0.75
@export var fever_production_multiplier: float = 0.6
## Body energy drained per second while the fever is on, and regained while it's off.
@export var fever_drain: float = 3.0
@export var energy_regen: float = 1.5

@export_group("Antibiotic (E)")
@export var antibiotic_duration: float = 30.0
@export var antibiotic_damage_per_second: float = 0.35
## Each dose after the first multiplies the bacteria's antibiotic damage by this (resistance).
@export_range(0.0, 1.0) var resistance_step: float = 0.55

## 0-100. Fever burns it; at 0 the fever breaks.
var body_energy: float = 100.0
var fever_on: bool = false
var antibiotic_doses: int = 0
var antibiotic_misuse: int = 0
var _antibiotic_left := 0.0
var _antibiotic_tick := 0.0
var _reinforce_timer := 0.0
var _elapsed := 0.0
var _check_timer := 1.0
var _ended := false
var _fever_lockout := 0.0
var _bacterial := false


func _ready() -> void:
	add_to_group(GROUP)
	route.all_captured.connect(func() -> void: _finish(&"loss", &"defense_overrun"))
	route.front_lost.connect(func(lost: int, _to: int) -> void:
		EventBus.news.emit(Texts.format("news.defense_pushed_back", {"region": route.regions[lost].display_name})))
	route.pushed_out.connect(func(_i: int) -> void: EventBus.news.emit(Texts.get_text("news.defense_entry_cleared")))
	EventBus.region_captured.connect(func(id: StringName) -> void:
		var region := route.region_by_id(id)
		if region and region.index > pathogen.start_region:
			EventBus.radio.emit(Texts.get_text("radio.defense_region_lost")))
	_bacterial = Routes.get_route(route.route_id).get("microbe_type", "") == "bacteria"
	_limit_camera()
	_start.call_deferred()


func _limit_camera() -> void:
	var camera := general.get_node_or_null("Camera") as Camera2D
	if camera == null:
		return
	var bounds := route.regions[0].get_rect()
	for region in route.regions:
		bounds = bounds.merge(region.get_rect())
	# Exactly the map: never show past its edge.
	camera.limit_left = int(bounds.position.x)
	camera.limit_top = int(bounds.position.y)
	camera.limit_right = int(bounds.end.x)
	camera.limit_bottom = int(bounds.end.y)


func _spawn_good_bacteria() -> void:
	if resident_scene == null or body.good_bacteria == null:
		return
	for region in route.regions:
		var r := region.get_rect().grow(-40.0)
		for i in region.good_bacteria:
			var at := Vector2(randf_range(r.position.x, r.end.x), randf_range(r.position.y, r.end.y))
			var unit: ImmuneUnit = resident_scene.instantiate()
			unit.setup(body.good_bacteria, at, region)
			unit.position = at
			route.add_child(unit)


func _start() -> void:
	GameState.mode = &"defense"
	GameState.start_match(StringName("defense_" + String(route.route_id)), GameState.vaccinated)
	GameState.red_production_multiplier = pathogen_pace
	swarm.spawn_starting_army()
	_spawn_good_bacteria()
	swarm.antibody_antigen = body.vaccine_antigen if GameState.vaccinated else &""
	if GameState.vaccinated:
		_unlock(&"b_cell")
		EventBus.news.emit(Texts.get_text("news.defense_vaccinated"))
	EventBus.news.emit(Texts.get_text("news.defense_start_" + String(route.route_id)))
	var key := "entry.defense_" + String(route.route_id)
	if Texts.has(key):
		EventBus.radio.emit(Texts.get_text(key))
	EventBus.card_requested.emit(&"defense")


func _physics_process(delta: float) -> void:
	if _ended or not GameState.in_match:
		return
	_elapsed += delta
	_update_day()
	_update_reinforcements(delta)
	_update_fever(delta)
	_update_antibiotic(delta)
	_check_timer -= delta
	if _check_timer <= 0.0:
		_check_timer = 1.0
		if _elapsed > 10.0 and pathogen.presence() == 0:
			_finish(&"win", &"defense_cleared")


func _update_day() -> void:
	var day := 1 + int(_elapsed / body.day_length)
	if day == GameState.day:
		return
	GameState.day = day
	EventBus.day_changed.emit(day)
	if day >= body.killer_t_day and _unlock(&"killer_t"):
		EventBus.adaptive_immunity_started.emit()
		EventBus.card_requested.emit(&"killer_t")
	if day >= body.b_cell_day and _unlock(&"b_cell"):
		EventBus.card_requested.emit(&"b_cell")
	if swarm.is_unlocked(swarm.slot_for_form(&"b_cell")) and swarm.antibody_antigen == &"":
		# Antibodies are made against the antigen the body meets most.
		swarm.antibody_antigen = _most_common_antigen()


func _unlock(form: StringName) -> bool:
	var stats := swarm.slot_for_form(form)
	if stats == null or swarm.is_unlocked(stats):
		return false
	swarm.unlock_form(form)
	return true


func _most_common_antigen() -> StringName:
	var counts: Dictionary[StringName, int] = {}
	for unit in pathogen.swarm.units:
		var antigen := unit.combatant.antigen
		counts[antigen] = counts.get(antigen, 0) + 1
	var best: StringName = body.vaccine_antigen
	var best_count := 0
	for antigen in counts:
		if counts[antigen] > best_count:
			best = antigen
			best_count = counts[antigen]
	return best


# --- Reinforcements ------------------------------------------------------------

func _update_reinforcements(delta: float) -> void:
	_reinforce_timer += delta
	if _reinforce_timer < reinforce_interval:
		return
	_reinforce_timer = 0.0
	var options: Array[UnitStats] = []
	for stats in swarm.config.form_slots:
		if swarm.is_unlocked(stats):
			options.append(stats)
	for i in reinforce_count:
		var stats := options[randi() % options.size()]
		var offset := Vector2.from_angle(randf() * TAU) * 20.0
		swarm.spawn_unit(stats, general.global_position + offset)


# --- Fever ------------------------------------------------------------------------

func toggle_fever() -> void:
	if fever_on:
		_set_fever(false)
	elif _fever_lockout <= 0.0:
		_set_fever(true)


func _set_fever(on: bool) -> void:
	fever_on = on
	GameState.red_speed_multiplier = fever_speed_multiplier if on else 1.0
	GameState.red_production_multiplier = pathogen_pace * (fever_production_multiplier if on else 1.0)
	if on:
		EventBus.fever_started.emit()
		EventBus.card_requested.emit(&"defense_fever")
	else:
		EventBus.fever_ended.emit()


func _update_fever(delta: float) -> void:
	if Input.is_action_just_pressed("fever"):
		toggle_fever()
	_fever_lockout = maxf(_fever_lockout - delta, 0.0)
	if fever_on:
		body_energy = maxf(body_energy - fever_drain * delta, 0.0)
		if body_energy <= 0.0:
			_set_fever(false)
			_fever_lockout = 10.0
			EventBus.news.emit(Texts.get_text("news.defense_fever_broke"))
	else:
		body_energy = minf(body_energy + energy_regen * delta, 100.0)


# --- Antibiotic -------------------------------------------------------------------

## The doctor gives antibiotics. Returns false if they're still working from the last dose.
func give_antibiotic() -> bool:
	if _antibiotic_left > 0.0:
		return false
	antibiotic_doses += 1
	EventBus.card_requested.emit(&"antibiotic")
	if not _bacterial:
		antibiotic_misuse += 1
		EventBus.news.emit(Texts.get_text("news.defense_antibiotic_virus"))
		return true
	if antibiotic_doses > 1:
		# Survivors of the last dose were the toughest: their offspring resist better.
		for stats in pathogen.swarm.config.form_slots:
			var r := float(stats.resistances.get(DamageType.ANTIBIOTIC, 1.0))
			stats.resistances[DamageType.ANTIBIOTIC] = r * resistance_step
		EventBus.news.emit(Texts.get_text("news.defense_resistance"))
		EventBus.card_requested.emit(&"resistance")
	else:
		EventBus.news.emit(Texts.get_text("news.defense_antibiotic"))
	_antibiotic_left = antibiotic_duration
	_antibiotic_tick = 0.0
	EventBus.antibiotic_given.emit()
	return true


func _update_antibiotic(delta: float) -> void:
	if _antibiotic_left <= 0.0:
		return
	_antibiotic_left -= delta
	_antibiotic_tick -= delta
	if _antibiotic_tick > 0.0:
		return
	_antibiotic_tick = 1.0
	for node in get_tree().get_nodes_in_group(Combatant.GROUP):
		var c := node as Combatant
		if c.is_alive and c.microbe_type == UnitTags.MicrobeType.BACTERIA:
			Damage.apply(c, DamageInfo.create(antibiotic_damage_per_second, DamageType.ANTIBIOTIC))


func antibiotic_active() -> bool:
	return _antibiotic_left > 0.0


# --- End ------------------------------------------------------------------------

func _finish(result: StringName, reason: StringName) -> void:
	if _ended:
		return
	_ended = true
	route.active = false
	_set_fever(false)
	DataLogger.current["defense"] = {
		"antibiotics_used": antibiotic_doses,
		"antibiotics_vs_virus": antibiotic_misuse,
		"resistant_bacteria_appeared": _bacterial and antibiotic_doses > 1,
	}
	GameState.end_match(result, reason)
