class_name Commander
extends CharacterBody2D
## The player on the field: WASD movement, aim with the mouse, throw (LMB), form select (1-4),
## spear attack (Q). The whistle (RMB) is the Whistle child node.

@export var swarm: SwarmManager

## Where a throw would land right now (read by ThrowCursor).
var aim_landing: Vector2 = Vector2.ZERO
var aim_blocked: bool = false
var aim_direction: Vector2 = Vector2.RIGHT

var stats: CommanderStats:
	get:
		return combatant.stats as CommanderStats
var team: UnitTags.Team:
	get:
		return combatant.team

var is_dead: bool = false
## Seconds until E can be used again.
var special_cooldown: float = 0.0

var _melee_cooldown := 0.0
var _swing_time := 0.0
var _zone_drift := Vector2.ZERO
var _zone_slow := 1.0

@onready var combatant: Combatant = $Combatant

const SWING_DURATION := 0.12


## Hazard zones (mucus) call this every physics frame while the commander is inside.
func apply_zone(drift: Vector2, slow: float) -> void:
	_zone_drift += drift
	_zone_slow = minf(_zone_slow, slow)


func teleport(point: Vector2) -> void:
	global_position = point
	velocity = Vector2.ZERO
	var camera := get_node_or_null("Camera") as Camera2D
	if camera:
		camera.reset_smoothing()


func set_dead(value: bool) -> void:
	is_dead = value
	visible = not value
	set_physics_process(not value)
	$Whistle.set_physics_process(not value)
	if value:
		EventBus.commander_died.emit(self)
	else:
		combatant.revive()


func _physics_process(delta: float) -> void:
	var move := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var fever := GameState.red_speed_multiplier if team == UnitTags.Team.RED else 1.0
	velocity = move * stats.move_speed * fever * _zone_slow + _zone_drift
	move_and_slide()
	_zone_drift = Vector2.ZERO
	_zone_slow = 1.0

	var mouse := get_global_mouse_position()
	if mouse.distance_squared_to(global_position) > 1.0:
		aim_direction = global_position.direction_to(mouse)
	var selected := swarm.selected_stats()
	var range_multiplier := selected.throw_range_multiplier if selected else 1.0
	var landing := swarm.compute_landing(global_position, mouse, range_multiplier)
	aim_landing = landing.point
	aim_blocked = landing.blocked

	for i in 4:
		if Input.is_action_just_pressed("select_form_%d" % (i + 1)):
			swarm.select_slot(i)
	if Input.is_action_just_pressed("throw") and get_viewport().gui_get_hovered_control() == null:
		swarm.throw_selected(mouse)

	special_cooldown = maxf(special_cooldown - delta, 0.0)
	if Input.is_action_just_pressed("special"):
		use_special()

	_melee_cooldown = maxf(_melee_cooldown - delta, 0.0)
	if Input.is_action_just_pressed("attack") and _melee_cooldown <= 0.0:
		melee()

	_swing_time = maxf(_swing_time - delta, 0.0)
	queue_redraw()


## E: the microbe's special ability (design doc 8.5). Returns true if it happened.
func use_special() -> bool:
	if special_cooldown > 0.0 or stats.special == CommanderStats.Special.NONE:
		return false
	match stats.special:
		CommanderStats.Special.GIVE_ANTIBIOTIC:
			var defense := get_tree().get_first_node_in_group(DefenseController.GROUP) as DefenseController
			if defense == null or not defense.give_antibiotic():
				return false
		CommanderStats.Special.BUILD_BIOFILM:
			var helpers := swarm.take_followers(stats.special_unit_cost)
			if helpers.size() < stats.special_unit_cost:
				EventBus.radio.emit("Not enough bacteria for a biofilm!")
				return false
			var region := swarm.route.region_at(global_position) if swarm.route else null
			if swarm.route and (region == null or region.control_mode != Region.ControlMode.COLONY):
				EventBus.radio.emit("Can't build a biofilm here!")
				return false
			for unit in helpers:
				swarm.consume_unit(unit)
			var biofilm := swarm.spawn_unit(stats.special_form, global_position + aim_direction * 12.0, false)
			if biofilm:
				biofilm.settle_now()
				EventBus.card_requested.emit(&"biofilm")
	special_cooldown = stats.special_cooldown
	return true


## Spear swing toward the aim direction. Returns how many targets were hit.
func melee() -> int:
	_melee_cooldown = stats.melee_cooldown
	_swing_time = SWING_DURATION
	var half_arc := deg_to_rad(stats.melee_arc_degrees) * 0.5
	var hits := 0
	for enemy in Combatant.find_hostiles(get_tree(), team):
		var to_enemy := enemy.body.global_position - global_position
		var distance := to_enemy.length()
		if distance > stats.melee_range + enemy.stats.radius:
			continue
		if distance > enemy.stats.radius and absf(aim_direction.angle_to(to_enemy)) > half_arc:
			continue
		Damage.apply(enemy, DamageInfo.create(stats.melee_damage, DamageType.PHYSICAL, self))
		hits += 1
	return hits


func _draw() -> void:
	var r := stats.radius
	draw_set_transform(Vector2(0, 1), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, r, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO)
	var center := Vector2(0, -r)
	# Spear: thrusts forward during a swing.
	var reach := 14.0 + (8.0 if _swing_time > 0.0 else 0.0)
	var tip := center + aim_direction * (r + reach)
	draw_line(center, tip, Color(0.85, 0.8, 0.65), 2.0)
	draw_circle(tip, 2.0, Color(0.95, 0.95, 0.9))
	draw_circle(center, r, stats.color)
	draw_arc(center, r, 0.0, TAU, 20, stats.color.darkened(0.55), 1.5)
	draw_circle(center + Vector2(-r * 0.3, -r * 0.35), r * 0.3, stats.color.lightened(0.45))
	if _swing_time > 0.0:
		var half := deg_to_rad(stats.melee_arc_degrees) * 0.5
		var a := aim_direction.angle()
		draw_arc(center, stats.melee_range, a - half, a + half, 12, Color(1, 1, 1, 0.6), 2.0)
