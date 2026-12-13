class_name Unit
extends CharacterBody2D
## One swarm unit (a virus, bacterium...). Pikmin-style states:
##   FOLLOW    - in the swarm, walking to its formation slot behind the commander
##   THROWN    - flying in an arc to the landing point (no collisions while airborne)
##   IDLE      - landed / free in the field, looking for something to do
##   ATTACKING - walking to a target: an enemy to hit, or (viruses) a healthy cell to enter
##   RETURNING - whistled back, running to the commander
##   SETTLED   - bacteria: settled in a region, dividing in two every few seconds (design doc 8.2)
##   MARCHING  - AI order (defense mode's pathogen): walking to a point, then IDLE
## Units collide with walls only, never with each other (keeps hundreds of units cheap).

signal state_changed(unit: Unit, old_state: State, new_state: State)
signal died(unit: Unit)

enum State { FOLLOW, THROWN, IDLE, ATTACKING, RETURNING, SETTLED, MARCHING }

const PATH_CHECK_INTERVAL := 0.25
## Bacteria can't settle closer than this to good gut bacteria.
const GOOD_BACTERIA_SPACE := 30.0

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
var _path_cooldown := 0.0
var _waypoint := Vector2.INF
## Set each physics frame by hazard zones (mucus): extra push and slow-down.
var _zone_drift := Vector2.ZERO
var _zone_slow := 1.0
var _idle_time := 0.0
var _march_target := Vector2.ZERO
var _division_timer := 0.0
var _toxin_timer := 0.0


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
	combatant.swallowed.connect(func(_info: DamageInfo) -> void: swarm.consume_unit(self))
	_search_cooldown = randf() * swarm.config.target_search_interval
	_path_cooldown = randf() * PATH_CHECK_INTERVAL
	slot_target = global_position


## Hazard zones call this every physics frame while the unit is inside.
func apply_zone(drift: Vector2, slow: float) -> void:
	_zone_drift += drift
	_zone_slow = minf(_zone_slow, slow)


func _physics_process(delta: float) -> void:
	match state:
		State.FOLLOW:
			_update_follow(delta)
		State.THROWN:
			_update_flight(delta)
		State.IDLE:
			_update_idle(delta)
		State.ATTACKING:
			_update_attack(delta)
		State.RETURNING:
			_update_returning(delta)
		State.SETTLED:
			_update_settled(delta)
		State.MARCHING:
			_update_marching(delta)
	if stats.toxin_damage > 0.0 and (state == State.SETTLED or state == State.ATTACKING):
		_update_toxin(delta)
	_zone_drift = Vector2.ZERO
	_zone_slow = 1.0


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
	if stats.is_structure and state == State.SETTLED:
		return # a biofilm is stuck where it is
	if state == State.IDLE or state == State.ATTACKING or state == State.SETTLED:
		_set_state(State.RETURNING)


## AI order: walk to `point`, then look for targets there.
## Settled bacteria can leave too (they detach and spread), but a biofilm stays.
func march_to(point: Vector2) -> void:
	if state == State.THROWN or (state == State.SETTLED and stats.is_structure):
		return
	_march_target = point
	_set_state(State.MARCHING)


func _update_marching(delta: float) -> void:
	if global_position.distance_to(_march_target) < 14.0:
		_search_cooldown = 0.0
		_idle_time = 0.0
		_set_state(State.IDLE)
		return
	_steer_to(_path_to(_march_target, delta), stats.move_speed, false)


## Settle here right away (used for biofilms built by the commander).
func settle_now() -> void:
	_division_timer = stats.division_interval
	_set_state(State.SETTLED)
	EventBus.unit_settled.emit(self)


func rejoin() -> void:
	_set_state(State.FOLLOW)


## Instantly move (retreat). Keeps the state unless it was airborne or busy.
func teleport(point: Vector2) -> void:
	if state == State.THROWN:
		height = 0.0
		collision_mask = PhysicsLayers.WORLD
	global_position = point
	_waypoint = Vector2.INF
	if state != State.FOLLOW:
		_set_state(State.IDLE)
	queue_redraw()


# --- States -------------------------------------------------------------------

func _update_follow(delta: float) -> void:
	var config := swarm.config
	var speed := stats.move_speed
	if global_position.distance_to(slot_target) > config.catch_up_distance:
		speed *= config.catch_up_multiplier
	_steer_to(_path_to(slot_target, delta), speed, true)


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
	_idle_time = 0.0
	if stats.is_structure and _can_settle_here():
		settle_now()
		return
	_set_state(State.IDLE)


func _update_idle(delta: float) -> void:
	_drift_only()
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
		return
	if stats.settles:
		_idle_time += delta
		if _idle_time >= stats.settle_delay and _can_settle_here():
			settle_now()


func _update_settled(delta: float) -> void:
	_drift_only()
	if stats.division_interval <= 0.0:
		return
	_division_timer -= delta * GameState.red_production_multiplier / swarm.production_interval_multiplier
	if _division_timer <= 0.0:
		_division_timer = stats.division_interval
		# Binary fission: one bacterium becomes two.
		var spot := global_position + Vector2.from_angle(randf() * TAU) * (stats.radius * 2.0 + 4.0)
		if swarm.can_reach(global_position, spot):
			swarm.spawn_unit(stats, spot, false)


func _update_toxin(delta: float) -> void:
	_toxin_timer -= delta
	if _toxin_timer > 0.0:
		return
	_toxin_timer = stats.toxin_interval
	var radius_sq := stats.toxin_radius * stats.toxin_radius
	for enemy in Combatant.find_hostiles(get_tree(), team):
		if enemy.body.global_position.distance_squared_to(global_position) <= radius_sq:
			Damage.apply(enemy, DamageInfo.create(stats.toxin_damage, DamageType.TOXIN, self))


## Bacteria only settle where they can really live (a colony region) and not on top of
## good gut bacteria, which already hold the space (design doc 9.1).
func _can_settle_here() -> bool:
	var route := swarm.route
	if route:
		var region := route.region_at(global_position)
		if region == null or region.control_mode != Region.ControlMode.COLONY:
			return false
	for node in get_tree().get_nodes_in_group(UnitTags.team_group(UnitTags.Team.BLUE)):
		var other := node as Combatant
		if other.is_alive and other.microbe_type == UnitTags.MicrobeType.BACTERIA \
				and other.body.global_position.distance_to(global_position) < GOOD_BACTERIA_SPACE:
			return false
	return true


func _update_attack(delta: float) -> void:
	if not _target_still_valid():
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
	_drift_only()
	var cell := target.body as HostCell
	if cell and stats.can_infect_cells():
		# A virus entering a host cell: the cell becomes a virus factory, the unit is used up.
		if cell.infect(stats):
			swarm.consume_unit(self)
		else:
			_set_state(State.IDLE)
		return
	_attack_cooldown -= delta
	if _attack_cooldown <= 0.0:
		_attack_cooldown = stats.attack_interval
		var info := DamageInfo.create(stats.attack_damage, stats.attack_damage_type, self)
		if stats.attack_damage_type == DamageType.ANTIBODY:
			info = DamageInfo.antibody(stats.attack_damage, swarm.antibody_antigen, self)
		Damage.apply(target, info)


func _update_returning(delta: float) -> void:
	var commander_pos := swarm.commander.global_position
	var speed := stats.move_speed * swarm.config.catch_up_multiplier
	_steer_to(_path_to(commander_pos, delta), speed, false)
	if global_position.distance_to(commander_pos) <= swarm.config.rejoin_radius:
		_set_state(State.FOLLOW)


# --- Helpers ------------------------------------------------------------------

## Direct to `goal` if nothing blocks the way, else to a visible point on the commander's trail.
func _path_to(goal: Vector2, delta: float) -> Vector2:
	_path_cooldown -= delta
	if _path_cooldown <= 0.0:
		_path_cooldown = PATH_CHECK_INTERVAL
		_waypoint = swarm.find_waypoint(global_position, goal)
	if _waypoint == Vector2.INF or global_position.distance_to(_waypoint) < 6.0:
		return goal
	return _waypoint


func _speed_factor() -> float:
	# Fever slows pathogens, not immune cells.
	var fever := GameState.red_speed_multiplier if team == UnitTags.Team.RED else 1.0
	return fever * _zone_slow


func _steer_to(point: Vector2, speed: float, arrive: bool) -> void:
	var offset := point - global_position
	var distance := offset.length()
	var move := Vector2.ZERO
	if distance >= 1.5:
		if arrive:
			speed *= clampf(distance / 20.0, 0.15, 1.0) # slow down near the slot
		move = offset / distance * speed * _speed_factor()
	velocity = move + _zone_drift
	if velocity.length_squared() > 0.01:
		move_and_slide()


func _drift_only() -> void:
	if _zone_drift != Vector2.ZERO:
		velocity = _zone_drift
		move_and_slide()


func _target_still_valid() -> bool:
	if target == null or not is_instance_valid(target) or not target.is_alive:
		return false
	var cell := target.body as HostCell
	if cell and stats.can_infect_cells():
		return cell.accepts(stats)
	return UnitTags.are_hostile(team, target.team)


func _find_target() -> Combatant:
	var best: Combatant = null
	var best_distance := swarm.config.target_search_radius
	for candidate in Combatant.find_hostiles(get_tree(), team):
		if not candidate.can_be_hurt_by(stats.attack_damage_type):
			continue # e.g. a neutrophil can't harm an infected cell; only killer T can
		var d := global_position.distance_to(candidate.body.global_position)
		if d < best_distance:
			best = candidate
			best_distance = d
	if stats.can_infect_cells():
		# Viruses (and malaria parasites) can only multiply inside host cells (design doc 8.2).
		for node in get_tree().get_nodes_in_group(HostCell.GROUP):
			var cell := node as HostCell
			if not cell.accepts(stats):
				continue
			var d := global_position.distance_to(cell.global_position)
			if d < best_distance and swarm.can_reach(global_position, cell.global_position):
				best = cell.combatant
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
	_waypoint = Vector2.INF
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
	if stats.microbe_type == UnitTags.MicrobeType.BACTERIA:
		# Rod-shaped bacterium (capsule = thick outline, biofilm = slimy blob).
		if stats.is_structure:
			draw_circle(center, r * 1.3, Color(stats.color, 0.45))
		if stats.coccus:
			# Grape-like cluster (staphyle = bunch of grapes).
			for offset in [Vector2(-r * 0.5, 0), Vector2(r * 0.5, 0), Vector2(0, -r * 0.6)]:
				draw_circle(center + offset, r * 0.6, stats.color)
				draw_arc(center + offset, r * 0.6, 0.0, TAU, 8, stats.color.darkened(0.4), 1.0)
			if state == State.SETTLED:
				draw_arc(center, r * 1.6, 0.0, TAU, 14, Color(stats.color, 0.5), 1.0)
			return
		var half := Vector2(r * 0.8, 0)
		draw_line(center - half, center + half, stats.color, r * 1.2)
		draw_circle(center - half, r * 0.6, stats.color)
		draw_circle(center + half, r * 0.6, stats.color)
		if float(stats.resistances.get(DamageType.PHAGOCYTOSIS, 1.0)) < 1.0:
			draw_arc(center, r * 1.15, 0.0, TAU, 14, stats.color.lightened(0.5), 1.0)
		if stats.throw_range_multiplier > 1.0:
			draw_line(center - half * 1.6, center - half * 2.4 + Vector2(0, 2), stats.color.darkened(0.3), 1.0)
		if state == State.SETTLED:
			draw_arc(center, r * 1.6, 0.0, TAU, 14, Color(stats.color, 0.5), 1.0)
		return
	draw_circle(center, r, stats.color)
	draw_arc(center, r, 0.0, TAU, 12, stats.color.darkened(0.5), 1.0)
	draw_circle(center + Vector2(-r * 0.3, -r * 0.3), r * 0.3, stats.color.lightened(0.4))
