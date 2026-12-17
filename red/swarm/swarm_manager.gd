class_name SwarmManager
extends Node
## Owns the commander's army: spawning (with the unit cap), formation, throwing, whistle recall
## and the swarm / field / total counts shown on the HUD.
## Team comes from the commander, so the same code can drive the immune army in defense mode.

signal counts_changed
signal selected_slot_changed(slot: int)

const GOLDEN_ANGLE := 2.39996323
## The pathogen's swarm (player or AI). Cells and regions look it up through this group.
const GROUP := &"red_swarm"
## The player's immune swarm in defense mode.
const IMMUNE_GROUP := &"immune_swarm"
## Commander trail used to path followers around walls.
const TRAIL_SPACING := 14.0
const TRAIL_LENGTH := 80

@export var config: SwarmConfig
## False for the player's immune swarm in defense mode.
@export var is_pathogen: bool = true
@export var unit_scene: PackedScene
@export var commander: Commander
## Units are added here (the Y-sorted entities layer).
@export var unit_parent: Node2D

var units: Array[Unit] = []
var selected_slot: int = 0
## Forms that can be thrown / produced right now (some unlock during a match).
var unlocked_forms: Array[StringName] = []
## Lower = faster virus production (mutation upgrade).
var production_interval_multiplier: float = 1.0
## Mutation tree effects read by the map (flu): no interferon warnings; how much mucus holds you.
var blocks_alerts: bool = false
var mucus_multiplier: float = 1.0
## Bought mutations: part of new offspring come out as these (see add_mutation).
var _mutations: Array[UnitStats] = []
## Share of new offspring that carry a bought mutation.
const MUTATION_SHARE := 0.25
## Followers that change at once when a mutation is bought.
const FIRST_MUTANTS := 5
## Every form thrown, counted (for logging and the immune system's antibody choice).
var throws_by_form: Dictionary[StringName, int] = {}

var _followers: Array[Unit] = []
var _followers_dirty := true
var _facing := Vector2.DOWN
var _throw_cooldown := 0.0
var _trail: PackedVector2Array = []


## Immune swarm (defense mode): the antigen its B cells' antibodies are made against.
var antibody_antigen: StringName = &""
## The route this swarm plays on (null on test maps).
var route: Route = null


func _ready() -> void:
	add_to_group(GROUP if is_pathogen else IMMUNE_GROUP)
	route = get_tree().get_first_node_in_group(Route.GROUP) as Route
	# Per-match copies: upgrades change these, never the .tres files.
	config = config.duplicate()
	var slots: Array[UnitStats] = []
	for stats in config.form_slots:
		slots.append(stats.duplicate(true))
	config.form_slots = slots
	if unlocked_forms.is_empty():
		for stats in config.form_slots:
			if stats.unlocked_at_start or config.unlock_all_forms:
				unlocked_forms.append(stats.form)


func _physics_process(delta: float) -> void:
	_throw_cooldown = maxf(_throw_cooldown - delta, 0.0)
	if commander.velocity.length_squared() > 1.0:
		_facing = commander.velocity.normalized()
	_update_trail()
	_update_formation()


# --- Spawning -----------------------------------------------------------------

## The match's starting army, following the commander. Returns how many were made.
func spawn_starting_army() -> int:
	var made := 0
	for slot in mini(config.starting_units.size(), config.form_slots.size()):
		for i in config.starting_units[slot]:
			var offset := Vector2.from_angle(randf() * TAU) * randf_range(8.0, 30.0)
			if spawn_unit(config.form_slots[slot], commander.global_position + offset) != null:
				made += 1
	return made

## Returns null if the unit cap is reached. follow = false: the unit starts idle in the field.
func spawn_unit(stats: UnitStats, at: Vector2, follow: bool = true) -> Unit:
	if units.size() >= config.max_units:
		return null
	var unit: Unit = unit_scene.instantiate()
	unit.setup(stats, commander.team, self)
	unit.position = at
	unit_parent.add_child(unit)
	if not follow:
		unit.state = Unit.State.IDLE
	units.append(unit)
	unit.state_changed.connect(_on_unit_state_changed)
	unit.died.connect(_on_unit_died)
	_followers_dirty = true
	EventBus.unit_spawned.emit(unit)
	counts_changed.emit()
	return unit


## The unit was used up (e.g. a virus entered a cell). Not a death.
func consume_unit(unit: Unit) -> void:
	units.erase(unit)
	_followers_dirty = true
	unit.queue_free()
	counts_changed.emit()


func is_unlocked(stats: UnitStats) -> bool:
	return unlocked_forms.has(stats.form)


## A bought mutation (design doc 8.4): a few followers change at once, and from now on a share
## of new offspring come out as the new form. Offspring of a mutant stay mutants.
## Returns how many followers changed. Structures (biofilm) aren't born: they unlock E instead.
func add_mutation(form: StringName) -> int:
	unlock_form(form)
	var stats := slot_for_form(form)
	if stats == null or stats.is_structure:
		return 0
	if not _mutations.has(stats):
		_mutations.append(stats)
	var changed := 0
	for unit in _get_followers().duplicate():
		if changed >= FIRST_MUTANTS:
			break
		if unit.stats == config.form_slots[0]:
			unit.combatant.set_stats(stats)
			unit.queue_redraw()
			changed += 1
	_followers_dirty = true
	counts_changed.emit()
	return changed


## The form a newborn unit gets: usually its parent's, sometimes a bought mutation.
func offspring_form(parent: UnitStats) -> UnitStats:
	if _mutations.is_empty() or _mutations.has(parent) or parent != config.form_slots[0]:
		return parent
	return _mutations.pick_random() if randf() < MUTATION_SHARE else parent


func unlock_form(form: StringName) -> void:
	if not unlocked_forms.has(form):
		unlocked_forms.append(form)
		EventBus.form_unlocked.emit(form)
		counts_changed.emit()


## Moves every unit (and the commander) inside `from_rect`s to around `point`.
func teleport_army(point: Vector2, only_if: Callable = Callable()) -> void:
	var i := 0
	for unit in units:
		if only_if.is_valid() and not only_if.call(unit.global_position):
			continue
		var r := slot_spacing_radius(i)
		unit.teleport(point + Vector2.from_angle(i * GOLDEN_ANGLE) * r)
		i += 1
	_trail.clear()
	_followers_dirty = true
	counts_changed.emit()


func slot_spacing_radius(i: int) -> float:
	return config.slot_spacing * sqrt(i + 0.5) + 8.0


# --- Pathing helpers ---------------------------------------------------------

func _space() -> PhysicsDirectSpaceState2D:
	return commander.get_world_2d().direct_space_state


## True if nothing that blocks walking is between a and b.
func can_reach(a: Vector2, b: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(a, b, PhysicsLayers.WORLD)
	return _space().intersect_ray(query).is_empty()


## Where a unit at `from` should walk to reach `goal`: the goal itself if it is in sight,
## otherwise the next corner of the navigation mesh path (organ maps), otherwise the newest
## point of the commander's trail that is in sight.
func find_waypoint(from: Vector2, goal: Vector2) -> Vector2:
	if can_reach(from, goal):
		return Vector2.INF
	# Organ maps carry a navigation mesh: follow it around ridges and through open doors.
	var map := get_viewport().world_2d.navigation_map
	if NavigationServer2D.map_get_iteration_id(map) > 0:
		var path := NavigationServer2D.map_get_path(map, from, goal, true)
		for point in path:
			if point.distance_to(from) > 6.0:
				return point
	var i := _trail.size() - 1
	while i >= 0:
		if can_reach(from, _trail[i]):
			return _trail[i]
		i -= 3
	return Vector2.INF


func _update_trail() -> void:
	var p := commander.global_position
	if _trail.is_empty() or _trail[_trail.size() - 1].distance_to(p) >= TRAIL_SPACING:
		_trail.append(p)
		if _trail.size() > TRAIL_LENGTH:
			_trail.remove_at(0)


# --- Form selection -----------------------------------------------------------

func select_slot(slot: int) -> void:
	if slot < 0 or slot >= config.form_slots.size() or slot == selected_slot:
		return
	selected_slot = slot
	selected_slot_changed.emit(slot)


func slot_for_form(form: StringName) -> UnitStats:
	for stats in config.form_slots:
		if stats.form == form:
			return stats
	return null


func selected_stats() -> UnitStats:
	if selected_slot < config.form_slots.size():
		return config.form_slots[selected_slot]
	return null


# --- Throwing -----------------------------------------------------------------

## Where a throw from `origin` aimed at `wanted` would land.
## Range is clamped; region edges (THROW_BLOCK) stop the throw, low obstacles do not.
## range_multiplier: the thrown form's UnitStats.throw_range_multiplier.
func compute_landing(origin: Vector2, wanted: Vector2, range_multiplier: float = 1.0) -> Dictionary:
	var offset := (wanted - origin).limit_length(config.throw_range * range_multiplier)
	var to := origin + offset
	var query := PhysicsRayQueryParameters2D.create(origin, to, PhysicsLayers.THROW_BLOCK)
	var hit := commander.get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return {"point": to, "blocked": false}
	var back := offset.normalized() * 6.0
	return {"point": (hit.position as Vector2) - back, "blocked": true}


## Throws the selected form's follower closest to the commander. Returns the unit, or null.
func throw_selected(wanted: Vector2) -> Unit:
	if _throw_cooldown > 0.0:
		return null
	var stats := selected_stats()
	if stats == null or not is_unlocked(stats):
		return null
	var origin := commander.global_position
	var best: Unit = null
	var best_distance := INF
	for unit in _get_followers():
		if unit.stats.form != stats.form:
			continue
		var d := unit.global_position.distance_squared_to(origin)
		if d < best_distance:
			best = unit
			best_distance = d
	if best == null:
		return null

	var landing := compute_landing(origin, wanted, stats.throw_range_multiplier)
	var point: Vector2 = landing.point
	var fraction := clampf(origin.distance_to(point) / config.throw_range, 0.0, 1.5)
	var duration := lerpf(config.throw_min_flight_time, config.throw_flight_time, fraction)
	best.throw_to(origin, point, duration, config.throw_arc_height)
	_throw_cooldown = config.throw_cooldown
	throws_by_form[stats.form] = throws_by_form.get(stats.form, 0) + 1
	EventBus.unit_thrown.emit(best, stats.form)
	return best


# --- Whistle ------------------------------------------------------------------

## Followers that can be used up (e.g. to build a biofilm): the ones closest to the commander.
func take_followers(count: int) -> Array[Unit]:
	var followers := _get_followers().duplicate()
	followers.sort_custom(func(a: Unit, b: Unit) -> bool:
		return a.global_position.distance_squared_to(commander.global_position) < b.global_position.distance_squared_to(commander.global_position))
	return followers.slice(0, count)


func recall_in_radius(center: Vector2, radius: float) -> void:
	var radius_sq := radius * radius
	for unit in units:
		if unit.global_position.distance_squared_to(center) <= radius_sq:
			unit.recall()


# --- Counts -------------------------------------------------------------------

## One entry per form slot: {stats, swarm, field, total}.
func get_counts() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for stats in config.form_slots:
		result.append({"stats": stats, "swarm": 0, "field": 0, "total": 0})
	for unit in units:
		for entry in result:
			if (entry.stats as UnitStats).form == unit.stats.form:
				entry.total += 1
				if unit.state == Unit.State.FOLLOW:
					entry.swarm += 1
				else:
					entry.field += 1
				break
	return result


# --- Internals ----------------------------------------------------------------

func _get_followers() -> Array[Unit]:
	if _followers_dirty:
		_followers.clear()
		for unit in units:
			if unit.state == Unit.State.FOLLOW:
				_followers.append(unit)
		_followers_dirty = false
	return _followers


## Sunflower spiral behind the commander: evenly packed, no unit-vs-unit physics needed.
func _update_formation() -> void:
	var center := commander.global_position - _facing * config.follow_distance
	var i := 0
	for unit in _get_followers():
		var r := config.slot_spacing * sqrt(i + 0.5)
		var angle := i * GOLDEN_ANGLE
		unit.slot_target = center + Vector2(cos(angle), sin(angle) * 0.8) * r
		i += 1


func _on_unit_state_changed(_unit: Unit, old_state: Unit.State, new_state: Unit.State) -> void:
	if old_state == Unit.State.FOLLOW or new_state == Unit.State.FOLLOW:
		_followers_dirty = true
		counts_changed.emit()


func _on_unit_died(unit: Unit) -> void:
	units.erase(unit)
	_followers_dirty = true
	counts_changed.emit()
