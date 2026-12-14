class_name MatchController
extends Node
## Runs one match: starts it, carries out retreats, respawns the commander,
## awards mutation points and decides win / loss (design doc 6 and 7).

const GROUP := &"match_controller"
## Entry particle colors: droplets, food crumbs, skin flakes, blood...
const ENTRY_TINT := {
	&"droplet": Color(0.7, 0.85, 1.0, 0.85), &"tuberculosis": Color(0.7, 0.85, 1.0, 0.85),
	&"food": Color(0.95, 0.8, 0.5, 0.9), &"hands": Color(0.95, 0.85, 0.7, 0.9),
	&"wound": Color(0.85, 0.2, 0.25, 0.85), &"superbug": Color(0.85, 0.2, 0.25, 0.85),
	&"mosquito": Color(0.75, 0.15, 0.2, 0.9), &"rabies": Color(0.85, 0.3, 0.3, 0.85),
}

@export var route: Route
@export var swarm: SwarmManager
@export var director: BodyDirector
@export var commander: Commander
## Seconds before a dead commander comes back.
@export var commander_respawn_time: float = 6.0
@export var points_per_capture: int = 3
## While a captured region is under attack, +1 mutation point every this many seconds.
@export var defense_point_interval: float = 15.0
## Don't check "army wiped out" during the first seconds.
@export var grace_time: float = 5.0

var retreats: int = 0
## Damage types that killed red units recently (for the defeat line).
var _recent_deaths: Array[StringName] = []
var _factories_destroyed_by: Dictionary[StringName, int] = {}
var _defense_timer := 0.0
var _check_timer := 1.0
var _ended := false


var acts: ActDirector


func _ready() -> void:
	add_to_group(GROUP)
	route.front_lost.connect(_on_front_lost)
	route.pushed_out.connect(_on_pushed_out)
	route.all_captured.connect(_on_all_captured)
	EventBus.region_captured.connect(_on_region_captured)
	EventBus.unit_died.connect(_on_unit_died)
	EventBus.factory_destroyed.connect(_on_factory_destroyed)
	commander.combatant.died.connect(_on_commander_died)
	_limit_camera()
	acts = ActDirector.new()
	acts.route = route
	add_child(acts)
	# Deferred: every other node (HUD, teaching) is ready and listening by then.
	_start.call_deferred()


func _start() -> void:
	GameState.mode = &"attack"
	GameState.start_match(route.route_id, GameState.vaccinated)
	swarm.spawn_starting_army()
	EntryIntro.play(route, commander.global_position, route.route_id, ENTRY_TINT.get(route.route_id, Color(0.8, 0.9, 1.0, 0.85)))
	EventBus.front_changed.emit(route.front_region().region_id)
	acts.announce_first()


func _limit_camera() -> void:
	var camera := commander.get_node_or_null("Camera") as Camera2D
	if camera == null or route.regions.is_empty():
		return
	var bounds := route.regions[0].get_rect()
	for region in route.regions:
		bounds = bounds.merge(region.get_rect())
	# Exactly the map: never show past its edge.
	camera.limit_left = int(bounds.position.x)
	camera.limit_top = int(bounds.position.y)
	camera.limit_right = int(bounds.end.x)
	camera.limit_bottom = int(bounds.end.y)


func _physics_process(delta: float) -> void:
	if _ended or not GameState.in_match:
		return
	_defense_timer += delta
	if _defense_timer >= defense_point_interval:
		_defense_timer = 0.0
		if _captured_region_under_attack():
			GameState.add_mutation_points(1)
	_check_timer -= delta
	if _check_timer <= 0.0:
		_check_timer = 1.0
		if GameState.match_time > grace_time and swarm.units.is_empty() and _infected_cells() == 0:
			_finish(&"loss", _defeat_reason())


# --- Retreat --------------------------------------------------------------------

func _on_front_lost(lost_index: int, retreat_index: int) -> void:
	retreats += 1
	var lost := route.regions[lost_index]
	var to := route.regions[retreat_index]
	var rally := to.rally_point()
	# Everyone in the lost region or beyond falls back.
	var beyond := func(point: Vector2) -> bool:
		var r := route.region_at(point)
		return r == null or r.index >= lost_index
	swarm.teleport_army(rally, beyond)
	if beyond.call(commander.global_position):
		commander.teleport(rally)
	EventBus.retreat_started.emit(lost.region_id, to.region_id)
	EventBus.radio.emit("Retreat!")
	EventBus.screen_shake.emit(8.0)


func _on_pushed_out(_lost_index: int) -> void:
	_finish(&"loss", _defeat_reason())


func _on_all_captured() -> void:
	_finish(&"win", &"win")


func _on_region_captured(_region_id: StringName) -> void:
	GameState.add_mutation_points(points_per_capture)
	_move_up_idle.call_deferred() # after the route has moved its front on


## Long organ maps: viruses idle in areas already taken march up to the new front, so the
## army isn't left behind several doors back. (Settled colonies stay; only on maps with acts.)
func _move_up_idle() -> void:
	var front := route.front_region()
	if acts == null or not acts.has_acts() or front == null:
		return
	var rally := front.rally_point()
	for unit in swarm.units:
		if unit.state != Unit.State.IDLE:
			continue
		var here := route.region_at(unit.global_position)
		if here and here.state == Region.State.CAPTURED:
			unit.march_to(rally)


# --- Commander ------------------------------------------------------------------

func _on_commander_died(_info: DamageInfo) -> void:
	commander.set_dead(true)
	EventBus.radio.emit("Commander down!")
	await get_tree().create_timer(commander_respawn_time).timeout
	if _ended:
		return
	commander.teleport(_respawn_point())
	commander.set_dead(false)
	EventBus.commander_respawned.emit(commander)


## The nearest captured region's rally point, or the front region if none is captured.
func _respawn_point() -> Vector2:
	var index := route.front_index - 1
	if index < 0:
		return route.regions[0].rally_point()
	return route.regions[index].rally_point()


# --- Win / loss -----------------------------------------------------------------

func _on_unit_died(combatant: Combatant, info: DamageInfo) -> void:
	if combatant.team != UnitTags.Team.RED:
		return
	_recent_deaths.append(info.type)
	if _recent_deaths.size() > 30:
		_recent_deaths.remove_at(0)


func _on_factory_destroyed(_cell: Node, damage_type: StringName) -> void:
	_factories_destroyed_by[damage_type] = _factories_destroyed_by.get(damage_type, 0) + 1
	_recent_deaths.append(damage_type)


## Which defeat line fits best: what did most of the recent damage.
func _defeat_reason() -> StringName:
	var counts: Dictionary[StringName, int] = {}
	for type in _recent_deaths:
		counts[type] = counts.get(type, 0) + 1
	var best: StringName = &"cleared"
	var best_count := 0
	for type in counts:
		if counts[type] > best_count:
			best = type
			best_count = counts[type]
	return best


## For route events: end the match now (e.g. the cut clotted shut, or sepsis).
func end_with(result: StringName, reason: StringName) -> void:
	_finish(result, reason)


func _finish(result: StringName, reason: StringName) -> void:
	if _ended:
		return
	_ended = true
	route.active = false
	GameState.end_match(result, reason)


func _captured_region_under_attack() -> bool:
	for region in route.regions:
		if region.state != Region.State.CAPTURED:
			continue
		for unit in director.units:
			if region.contains(unit.global_position):
				return true
	return false


func _infected_cells() -> int:
	var n := 0
	for region in route.regions:
		n += region.infected_count()
	return n
