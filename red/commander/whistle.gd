extends Node2D
## Hold RMB: a circle grows around the commander; units inside come back.

@onready var commander: Commander = get_parent()

var radius: float = 0.0
var active: bool = false


func _physics_process(delta: float) -> void:
	var config := commander.swarm.config
	if Input.is_action_pressed("whistle"):
		if not active:
			active = true
			radius = config.whistle_min_radius
		var grow_speed := (config.whistle_max_radius - config.whistle_min_radius) / config.whistle_grow_time
		radius = minf(radius + grow_speed * delta, config.whistle_max_radius)
		commander.swarm.recall_in_radius(global_position, radius)
		queue_redraw()
	elif active:
		active = false
		radius = 0.0
		queue_redraw()


func _draw() -> void:
	if not active:
		return
	draw_circle(Vector2.ZERO, radius, Color(1.0, 0.9, 0.35, 0.12))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(1.0, 0.9, 0.35, 0.85), 1.5)
