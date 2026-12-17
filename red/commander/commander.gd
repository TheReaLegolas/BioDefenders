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
## Every way E can fail says why on the radio, so the key never seems dead.
func use_special() -> bool:
	if stats.special == CommanderStats.Special.NONE:
		EventBus.radio.emit(NO_SPECIAL_TEXT)
		return false
	if special_cooldown > 0.0:
		EventBus.radio.emit("%s ready in %d s" % [special_name(), ceili(special_cooldown)])
		return false
	match stats.special:
		CommanderStats.Special.GIVE_ANTIBIOTIC:
			var defense := get_tree().get_first_node_in_group(DefenseController.GROUP) as DefenseController
			if defense == null:
				return false
			if defense.antibiotic_active():
				EventBus.radio.emit("Antibiotics are still working!")
				return false
			if not defense.give_antibiotic():
				return false
		CommanderStats.Special.BUILD_BIOFILM:
			if not special_unlocked():
				EventBus.radio.emit("Unlock Biofilm in the Tab menu first")
				return false
			var region := swarm.route.region_at(global_position) if swarm.route else null
			if swarm.route and (region == null or region.control_mode != Region.ControlMode.COLONY):
				EventBus.radio.emit("Biofilms only grow where bacteria can settle!")
				return false
			var helpers := swarm.take_followers(stats.special_unit_cost)
			if helpers.size() < stats.special_unit_cost:
				EventBus.radio.emit("A biofilm needs %d bacteria following you!" % stats.special_unit_cost)
				return false
			for unit in helpers:
				swarm.consume_unit(unit)
			var biofilm := swarm.spawn_unit(stats.special_form, global_position + aim_direction * 12.0, false)
			if biofilm:
				biofilm.settle_now()
				EventBus.card_requested.emit(&"biofilm")
	special_cooldown = stats.special_cooldown
	return true


const NO_SPECIAL_TEXT := "No E ability for this microbe"


## Biofilm must be bought as a mutation first; antibiotics are always there.
func special_unlocked() -> bool:
	if stats.special == CommanderStats.Special.BUILD_BIOFILM and stats.special_form:
		return swarm.unlocked_forms.has(stats.special_form.form)
	return stats.special != CommanderStats.Special.NONE


## Short name of the E ability for the HUD ("" when there is none).
func special_name() -> String:
	match stats.special:
		CommanderStats.Special.BUILD_BIOFILM:
			return "Biofilm"
		CommanderStats.Special.GIVE_ANTIBIOTIC:
			return "Antibiotics"
	return ""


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
	var anim := Time.get_ticks_msec() * 0.001 * 3.0
	Art.shadow(self, Vector2.ZERO, r, 0.35)
	var center := Vector2(0, -r - absf(sin(anim * 1.5)) * (0.8 if velocity.length_squared() > 1.0 else 0.0))
	# Spear: thrusts forward during a swing. Drawn behind the body when aiming up.
	var reach := 14.0 + (8.0 if _swing_time > 0.0 else 0.0)
	var tip := center + aim_direction * (r + reach)
	if aim_direction.y < 0.0:
		_draw_spear(center, tip)
	Art.body(self, stats, center, r, stats.color, anim, aim_direction)
	# A small golden crown marks the commander.
	var top := center + Vector2(0, -r - 1.5)
	var crown := PackedVector2Array([top + Vector2(-4, 2), top + Vector2(-4, -2), top + Vector2(-2, 0), top + Vector2(0, -3),
		top + Vector2(2, 0), top + Vector2(4, -2), top + Vector2(4, 2)])
	draw_colored_polygon(crown, Color(1.0, 0.82, 0.25))
	draw_polyline(crown + PackedVector2Array([crown[0]]), Art.OUTLINE, 1.0)
	if aim_direction.y >= 0.0:
		_draw_spear(center, tip)
	if _swing_time > 0.0:
		var half := deg_to_rad(stats.melee_arc_degrees) * 0.5
		var a := aim_direction.angle()
		draw_arc(center, stats.melee_range, a - half, a + half, 12, Color(1, 1, 1, 0.6), 2.0)


func _draw_spear(center: Vector2, tip: Vector2) -> void:
	draw_line(center, tip, Art.OUTLINE, 3.2)
	draw_line(center, tip, Color(0.85, 0.72, 0.5), 1.8)
	var dir := (tip - center).normalized()
	var head := PackedVector2Array([tip + dir * 4.0, tip + dir.orthogonal() * 2.2, tip - dir.orthogonal() * 2.2])
	draw_colored_polygon(head, Color(0.92, 0.92, 0.95))
	draw_polyline(head + PackedVector2Array([head[0]]), Art.OUTLINE, 0.8)
