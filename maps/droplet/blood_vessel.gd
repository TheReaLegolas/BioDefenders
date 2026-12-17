extends Marker2D
## Where immune cells enter a region from the blood. Drawn as a small vessel opening.


func _ready() -> void:
	z_index = -4
	z_as_relative = false


func _draw() -> void:
	draw_circle(Vector2.ZERO, 14.0, Color(0.7, 0.12, 0.2, 0.55))
	draw_circle(Vector2.ZERO, 9.0, Color(0.85, 0.2, 0.28, 0.8))
	draw_arc(Vector2.ZERO, 14.0, 0.0, TAU, 20, Color(0.5, 0.08, 0.15), 1.5)
