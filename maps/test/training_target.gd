extends Node2D
## Test-map only: a blue-team target with health, to throw units at and hit with Q.
## Comes back after a few seconds when destroyed.

@export var respawn_time: float = 3.0

var _flash := 0.0

@onready var combatant: Combatant = $Combatant


func _ready() -> void:
	combatant.damaged.connect(_on_damaged)
	combatant.died.connect(_on_died)


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash -= delta
		queue_redraw()


func _on_damaged(_info: DamageInfo, _amount: float) -> void:
	_flash = 0.08
	queue_redraw()


func _on_died(_info: DamageInfo) -> void:
	modulate.a = 0.25
	queue_redraw()
	await get_tree().create_timer(respawn_time).timeout
	combatant.revive()
	modulate.a = 1.0
	queue_redraw()


func _draw() -> void:
	var stats := combatant.stats
	var r := stats.radius
	draw_set_transform(Vector2(0, 1), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, r, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	var center := Vector2(0, -r)
	var color := Color.WHITE if _flash > 0.0 else stats.color
	draw_circle(center, r, color)
	draw_arc(center, r, 0.0, TAU, 24, stats.color.darkened(0.5), 1.5)
	if combatant.is_alive:
		var bar := Rect2(Vector2(-r, -2 * r - 6), Vector2(2 * r, 3))
		draw_rect(bar, Color(0.15, 0.1, 0.1))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * combatant.hp / stats.max_hp, bar.size.y)), Color(0.4, 0.9, 0.45))
