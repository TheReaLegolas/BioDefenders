class_name Unit
extends CharacterBody2D
## One swarm unit (a virus, bacterium...). Pikmin-style states:
##   FOLLOW    - in the swarm, walking to its formation slot behind the commander
##   THROWN    - flying in an arc to the landing point (no collisions while airborne)
##   IDLE      - landed / free in the field, looking for a target
##   ATTACKING - walking to and hitting a target
##   RETURNING - whistled back, running to the commander
## Units collide with walls only, never with each other (keeps hundreds of units cheap).

signal state_changed(unit: Unit, old_state: State, new_state: State)
signal died(unit: Unit)

enum State { FOLLOW, THROWN, IDLE, ATTACKING, RETURNING }

var state: State = State.FOLLOW
var swarm: SwarmManager
var combatant: Combatant
## Set every frame by the SwarmManager while following.
var slot_target: Vector2 = Vector2.ZERO
## Fake height above the ground (3/4 view), used while flying.
var height: float = 0.0
var target: Combatant = null

var stats: UnitStats:
	get:
		return combatant.stats
var team: UnitTags.Team:
	get:
		return combatant.team

var _flight_from := Vector2.ZERO
var _flight_to := Vector2.ZERO
var _flight_t := 0.0
var _flight_duration := 0.4
var _flight_arc := 30.0
var _search_cooldown := 0.0
var _attack_cooldown := 0.0


## Call after instantiate(), before add_child().
func setup(p_stats: UnitStats, p_team: UnitTags.Team, p_swarm: SwarmManager) -> void:
	combatant = $Combatant
	combatant.stats = p_stats
	combatant.team = p_team
	swarm = p_swarm


func _ready() -> void:
	if combatant == null:
		combatant = $Combatant
	combatant.died.connect(_on_died)
	_search_cooldown = randf() * swarm.config.target_search_interval
	slot_target = global_position


func _physics_process(delta: float) -> void:
	match state:
		State.FOLLOW:
			_update_follow()
		State.THROWN:
			_update_flight(delta)
		State.IDLE:
			_update_idle(delta)
		State.ATTACKING:
			_update_attack(delta)
		State.RETURNING:
			_update_returning()


# --- Commands from the SwarmManager -------------------------------------------

func throw_to(from: Vector2, to: Vector2, duration: float, arc_height: float) -> void:
	global_position = from
	_flight_from = from
	_flight_to = to
	_flight_t = 0.0
	_flight_duration = maxf(duration, 0.05)
	_flight_arc = arc_height
	collision_mask = 0 # airborne: fly over low obstacles
	velocity = Vector2.ZERO
	_set_state(State.THROWN)


func recall() -> void:
	if state == State.IDLE or state == State.ATTACKING:
		_set_state(State.RETURNING)


func rejoin() -> void:
	_set_state(State.FOLLOW)


# --- States -------------------------------------------------------------------

func _update_follow() -> void:
	var config := swarm.config
	var speed := stats.move_speed
	if global_position.distance_to(slot_target) > config.catch_up_distance:
		speed *= config.catch_up_multiplier
	_steer_to(slot_target, speed, true)


func _update_flight(delta: float) -> void:
	_flight_t = minf(_flight_t + delta / _flight_duration, 1.0)
	global_position = _flight_from.lerp(_flight_to, _flight_t)
	height = 4.0 * _flight_arc * _flight_t * (1.0 - _flight_t)
	queue_redraw()
	if _flight_t >= 1.0:
		_land()


func _land() -> void:
	height = 0.0
	collision_mask = PhysicsLayers.WORLD
	_push_out_of_walls()
	_search_cooldown = 0.0 # look for a target right away
	_set_state(State.IDLE)


func _update_idle(delta: float) -> void:
	_search_cooldown -= delta
	if _search_cooldown <= 0.0:
		_search_cooldown = swarm.config.target_search_interval
		var found := _find_target()
		if found:
			target = found
			_set_state(State.ATTACKING)
			return
	# Pikmin rule: walking into an idle unit picks it back up.
	if global_position.distance_to(swarm.commander.global_position) <= swarm.config.rejoin_radius:
		_set_state(State.FOLLOW)


func _update_attack(delta: float) -> void:
	if target == null or not is_instance_valid(target) or not target.is_alive:
		_set_state(State.IDLE)
		return
	var target_pos := target.body.global_position
	var distance := global_position.distance_to(target_pos)
	if distance > swarm.config.target_search_radius * 1.5:
		_set_state(State.IDLE) # target ran away
		return
	if distance > stats.attack_range + target.stats.radius:
		_steer_to(target_pos, stats.move_speed, false)
		return
	_attack_cooldown -= delta
	if _attack_cooldown <= 0.0:
		_attack_cooldown = stats.attack_interval
		Damage.apply(target, DamageInfo.create(stats.attack_damage, DamageType.PHYSICAL, self))


func _update_returning() -> void:
	var commander_pos := swarm.commander.global_position
	_steer_to(commander_pos, stats.move_speed * swarm.config.catch_up_multiplier, false)
	if global_position.distance_to(commander_pos) <= swarm.config.rejoin_radius:
		_set_state(State.FOLLOW)


# --- Helpers ------------------------------------------------------------------

func _steer_to(point: Vector2, speed: float, arrive: bool) -> void:
	var offset := point - global_position
	var distance := offset.length()
	if distance < 1.5:
		velocity = Vector2.ZERO
		return
	if arrive:
		speed *= clampf(distance / 20.0, 0.15, 1.0) # slow down near the slot
	velocity = offset / distance * speed
	move_and_slide()


func _find_target() -> Combatant:
	var best: Combatant = null
	var best_distance := swarm.config.target_search_radius
	for candidate in Combatant.find_hostiles(get_tree(), team):
		var d := global_position.distance_to(candidate.body.global_position)
		if d < best_distance:
			best = candidate
			best_distance = d
	return best


## If we landed inside an obstacle, step back along the throw line until free.
func _push_out_of_walls() -> void:
	var back := _flight_from - _flight_to
	var length := back.length()
	if length < 0.01:
		return
	var direction := back / length
	var query := PhysicsPointQueryParameters2D.new()
	query.collision_mask = PhysicsLayers.WORLD
	var space := get_world_2d().direct_space_state
	var moved := 0.0
	while moved <= length:
		query.position = global_position
		if space.intersect_point(query, 1).is_empty():
			return
		global_position += direction * 4.0
		moved += 4.0


func _set_state(new_state: State) -> void:
	if new_state == state:
		return
	var old := state
	state = new_state
	if new_state != State.ATTACKING:
		target = null
	queue_redraw()
	state_changed.emit(self, old, new_state)


func _on_died(_info: DamageInfo) -> void:
	died.emit(self)
	queue_free()


# --- Placeholder drawing (origin = feet, so Y-sort works) ---------------------

func _draw() -> void:
	var r := stats.radius
	draw_set_transform(Vector2(0, 1), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, r * 0.9, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	var center := Vector2(0, -r - height)
	draw_circle(center, r, stats.color)
	draw_arc(center, r, 0.0, TAU, 12, stats.color.darkened(0.5), 1.0)
	draw_circle(center + Vector2(-r * 0.3, -r * 0.3), r * 0.3, stats.color.lightened(0.4))
