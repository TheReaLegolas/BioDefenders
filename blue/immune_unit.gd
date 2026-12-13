class_name ImmuneUnit
extends CharacterBody2D
## One immune cell, driven by its ImmuneStats.behavior. Spawned by the BodyDirector.
## Targets are filtered by what this unit can actually hurt (Combatant.can_be_hurt_by),
## so a macrophage never wastes time on an infected cell and a killer T cell ignores free viruses.

const GROUP := &"immune_units"
const RETARGET_INTERVAL := 0.3
const BUFF_DURATION := 1.0

signal removed(unit: ImmuneUnit)

var combatant: Combatant
var home: Vector2 = Vector2.ZERO
var region: Region = null
var target: Combatant = null
## B cells: the antigen their antibodies are made against.
var antibody_antigen: StringName = &""
var buffed_until: float = 0.0
var buff_damage: float = 1.0
var buff_speed: float = 1.0

var stats: ImmuneStats:
	get:
		return combatant.stats as ImmuneStats

var _retarget := 0.0
var _attack_cooldown := 0.0
var _life := 0.0
var _wander := Vector2.ZERO
var _wander_timer := 0.0
var _buff_tick := 0.0
var _flash := 0.0
var _anim := 0.0

const ANTIBODY_SHOT := preload("res://blue/antibody_shot.gd")


func setup(p_stats: ImmuneStats, p_home: Vector2, p_region: Region) -> void:
	combatant = $Combatant
	combatant.stats = p_stats
	combatant.team = UnitTags.Team.BLUE
	home = p_home
	region = p_region


func _ready() -> void:
	if combatant == null:
		combatant = $Combatant
	add_to_group(GROUP)
	combatant.died.connect(_on_died)
	combatant.damaged.connect(func(_i: DamageInfo, _a: float) -> void: _flash = 0.08)
	_retarget = randf() * RETARGET_INTERVAL
	_wander = home
	_anim = randf() * TAU


func is_buffed() -> bool:
	return Time.get_ticks_msec() / 1000.0 < buffed_until


func _physics_process(delta: float) -> void:
	_anim += delta * 4.0
	_update_hidden(delta)
	if _flash > 0.0:
		_flash -= delta
	if stats.lifetime > 0.0:
		_life += delta
		if _life >= stats.lifetime:
			_remove()
			return

	if stats.behavior == ImmuneStats.Behavior.HELPER_T:
		_update_helper(delta)
		queue_redraw()
		return

	_retarget -= delta
	if _retarget <= 0.0:
		_retarget = RETARGET_INTERVAL
		if not _target_valid():
			target = _find_target()

	if stats.behavior == ImmuneStats.Behavior.RESIDENT:
		if target and target.body.global_position.distance_to(global_position) <= stats.attack_range + stats.radius + target.stats.radius:
			_update_melee(delta)
		queue_redraw()
		return

	if target == null:
		_patrol(delta)
	elif stats.behavior == ImmuneStats.Behavior.B_CELL:
		_update_b_cell(delta)
	else:
		_update_melee(delta)
	queue_redraw()


# --- Behaviors ----------------------------------------------------------------

func _update_melee(delta: float) -> void:
	var to_target := target.body.global_position - global_position
	var reach := stats.attack_range + stats.radius + target.stats.radius
	if to_target.length() > reach:
		_move(to_target.normalized(), stats.move_speed)
		return
	_attack_cooldown -= delta * _buff_damage()
	if _attack_cooldown <= 0.0:
		_attack_cooldown = stats.attack_interval
		Damage.apply(target, DamageInfo.create(stats.attack_damage, stats.damage_type, self))


func _update_b_cell(delta: float) -> void:
	var to_target := target.body.global_position - global_position
	var distance := to_target.length()
	if distance > stats.shot_range:
		_move(to_target.normalized(), stats.move_speed)
		return
	if distance < stats.shot_range * 0.5:
		_move(-to_target.normalized(), stats.move_speed * 0.6) # keep some distance
	_attack_cooldown -= delta
	if _attack_cooldown <= 0.0:
		_attack_cooldown = stats.attack_interval
		var shot := Node2D.new()
		shot.set_script(ANTIBODY_SHOT)
		shot.setup(self, target, stats.attack_damage * _buff_damage(), antibody_antigen, stats.shot_speed)
		get_parent().add_child(shot)
		shot.global_position = global_position + Vector2(0, -stats.radius)


func _update_helper(delta: float) -> void:
	# Follow the nearest busy immune cell and boost everyone around.
	_buff_tick -= delta
	if _buff_tick <= 0.0:
		_buff_tick = 0.4
		var until := Time.get_ticks_msec() / 1000.0 + BUFF_DURATION
		var nearest: Node2D = null
		var nearest_d := INF
		for node in get_tree().get_nodes_in_group(GROUP):
			var other := node as ImmuneUnit
			if other == self:
				continue
			var d := other.global_position.distance_to(global_position)
			if d <= stats.buff_radius:
				other.buffed_until = until
				other.buff_damage = stats.buff_damage_multiplier
				other.buff_speed = stats.buff_speed_multiplier
			if other.target != null and d < nearest_d:
				nearest = other
				nearest_d = d
		_wander = nearest.global_position if nearest else home
	if global_position.distance_to(_wander) > 30.0:
		_move(global_position.direction_to(_wander), stats.move_speed)


func _patrol(delta: float) -> void:
	_wander_timer -= delta
	if _wander_timer <= 0.0 or global_position.distance_to(_wander) < 6.0:
		_wander_timer = randf_range(1.5, 3.5)
		_wander = home + Vector2.from_angle(randf() * TAU) * randf() * stats.patrol_radius
		if region:
			var r := region.get_rect().grow(-20.0)
			_wander = _wander.clamp(r.position, r.end)
	if global_position.distance_to(_wander) > 4.0:
		_move(global_position.direction_to(_wander), stats.move_speed * 0.5)


# --- Helpers ------------------------------------------------------------------

func _buff_damage() -> float:
	return buff_damage if is_buffed() else 1.0


func _move(direction: Vector2, speed: float) -> void:
	if is_buffed():
		speed *= buff_speed
	velocity = direction * speed
	move_and_slide()


func _target_valid() -> bool:
	return target != null and is_instance_valid(target) and target.can_be_hurt_by(stats.damage_type) \
		and target.body.global_position.distance_to(global_position) <= stats.aggro_radius * 1.6


func _find_target() -> Combatant:
	var best: Combatant = null
	var best_distance := stats.aggro_radius
	for candidate in Combatant.find_hostiles(get_tree(), UnitTags.Team.BLUE):
		if not candidate.can_be_hurt_by(stats.damage_type):
			continue
		var d := global_position.distance_to(candidate.body.global_position)
		if d < best_distance:
			best = candidate
			best_distance = d
	return best


func _on_died(_info: DamageInfo) -> void:
	_release_hidden()
	_remove()


# --- Hidden pathogens (tuberculosis) -------------------------------------------

## Pathogens alive inside this phagocyte, and what they are.
var hidden_count: int = 0
var hidden_stats: UnitStats = null
var _hidden_timer := 0.0
## Seconds until the hidden bacteria have multiplied enough to burst the cell.
const HIDDEN_BURST_TIME := 20.0


func carry_hidden(stats: UnitStats) -> void:
	if hidden_count == 0:
		_hidden_timer = HIDDEN_BURST_TIME
	hidden_stats = stats
	hidden_count += 1
	EventBus.card_requested.emit(&"tb_hiding")
	EventBus.radio.emit(Texts.get_text("radio.tb_hiding"))


func _update_hidden(delta: float) -> void:
	if hidden_count == 0:
		return
	_hidden_timer -= delta
	if _hidden_timer <= 0.0:
		_release_hidden(true)
		_remove()


## The bacteria multiplied inside: twice as many come out (one more each time they were swallowed).
func _release_hidden(multiplied: bool = false) -> void:
	if hidden_count == 0 or hidden_stats == null:
		return
	var swarm := get_tree().get_first_node_in_group(SwarmManager.GROUP) as SwarmManager
	if swarm:
		var count := hidden_count * (2 if multiplied else 1)
		for i in count:
			swarm.spawn_unit(hidden_stats, global_position + Vector2.from_angle(TAU * i / count) * 10.0, false)
	hidden_count = 0


func _remove() -> void:
	_emit_removed()
	queue_free()


## Freed any other way (a region reset, a test): still tell the director.
func _exit_tree() -> void:
	_emit_removed()


var _removed_sent := false


func _emit_removed() -> void:
	if not _removed_sent:
		_removed_sent = true
		removed.emit(self)


# --- Placeholder drawing ------------------------------------------------------

func _draw() -> void:
	var r := stats.radius
	draw_set_transform(Vector2(0, 1), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, r, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	var center := Vector2(0, -r)
	var color := Color.WHITE if _flash > 0.0 else stats.color
	match stats.behavior:
		ImmuneStats.Behavior.HUNTER:
			# Blobby outline with pseudopods.
			var points := PackedVector2Array()
			for i in 14:
				var a := i * TAU / 14.0
				var wobble := 1.0 + 0.12 * sin(_anim + i * 1.7)
				points.append(center + Vector2.from_angle(a) * r * wobble)
			draw_colored_polygon(points, color)
			draw_circle(center + Vector2(r * 0.2, 0), r * 0.35, color.darkened(0.35))
			for i in mini(hidden_count, 6):
				draw_circle(center + Vector2.from_angle(_anim * 0.3 + i * 1.1) * r * 0.55, 1.3, hidden_stats.color)
		ImmuneStats.Behavior.KILLER_T:
			draw_circle(center, r, color)
			for i in 6:
				var a := i * TAU / 6.0 + _anim * 0.2
				draw_line(center + Vector2.from_angle(a) * r, center + Vector2.from_angle(a) * (r + 3.0), color.darkened(0.3), 1.5)
			draw_circle(center, r * 0.45, color.darkened(0.4))
		ImmuneStats.Behavior.B_CELL:
			draw_circle(center, r, color)
			draw_circle(center, r * 0.5, color.darkened(0.3))
			for i in 4:
				var a := i * TAU / 4.0 + PI / 4.0
				var p := center + Vector2.from_angle(a) * r
				draw_line(p, p + Vector2.from_angle(a) * 3.0, Color(1, 1, 0.8), 1.0)
		ImmuneStats.Behavior.RESIDENT:
			var half := Vector2(r * 0.7, 0).rotated(_anim * 0.05)
			draw_line(center - half, center + half, color, r * 1.1)
			draw_circle(center - half, r * 0.55, color)
			draw_circle(center + half, r * 0.55, color)
			return
		ImmuneStats.Behavior.HELPER_T:
			draw_circle(center, r, color)
			draw_circle(center, r * 0.45, color.lightened(0.3))
			draw_arc(center, stats.buff_radius, 0.0, TAU, 32, Color(color, 0.12), 1.0)
	draw_arc(center, r, 0.0, TAU, 16, stats.color.darkened(0.5), 1.0)
	if is_buffed():
		draw_arc(center, r + 2.0, 0.0, TAU, 16, Color(1, 0.95, 0.5, 0.8), 1.0)
