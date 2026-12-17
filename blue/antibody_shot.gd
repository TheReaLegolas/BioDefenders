extends Node2D
## An antibody flying from a B cell to a target. Antibodies are specific:
## full damage only to pathogens with the antigen they were made against.

var _source: Node = null
var _target: Combatant = null
var _damage := 1.0
var _antigen: StringName = &""
var _speed := 160.0
var _last_target_pos := Vector2.ZERO
var _life := 2.0


func setup(source: Node, target: Combatant, damage: float, antigen: StringName, speed: float) -> void:
	_source = source
	_target = target
	_damage = damage
	_antigen = antigen
	_speed = speed
	_last_target_pos = target.body.global_position


func _physics_process(delta: float) -> void:
	_life -= delta
	if _target != null and is_instance_valid(_target) and _target.is_alive:
		_last_target_pos = _target.body.global_position + Vector2(0, -3)
	else:
		_target = null
	var to := _last_target_pos - global_position
	var step := _speed * delta
	if to.length() <= step + 2.0:
		if _target:
			var source := _source if is_instance_valid(_source) else null
			var info := DamageInfo.antibody(_damage, _antigen, source)
			var dealt := Damage.apply(_target, info)
			if dealt < _damage * 0.5 and _target.antigen != _antigen:
				EventBus.radio.emit("Antibodies can't see our mutants!")
		queue_free()
		return
	if _life <= 0.0:
		queue_free()
		return
	global_position += to.normalized() * step
	rotation = to.angle()


func _draw() -> void:
	# A tiny "Y": the shape of an antibody.
	var c := Color(1.0, 0.95, 0.55)
	draw_line(Vector2(-3, 0), Vector2(1, 0), c, 1.0)
	draw_line(Vector2(1, 0), Vector2(4, -2), c, 1.0)
	draw_line(Vector2(1, 0), Vector2(4, 2), c, 1.0)
