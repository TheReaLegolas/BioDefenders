extends RefCounted
## A tiny two-area organ map for the map builder tests.


static func build() -> Dictionary:
	return {
		"boundary": PackedVector2Array([Vector2(0, 0), Vector2(800, 0), Vector2(800, 100), Vector2(1600, 100),
			Vector2(1500, 500), Vector2(800, 500), Vector2(800, 600), Vector2(0, 600)]),
		"start": Vector2(120, 300),
		"areas": [
			{"id": &"first", "name": "First", "act": 1, "cells": 8, "control_mode": Region.ControlMode.CELLS,
				"outline": PackedVector2Array([Vector2(0, 0), Vector2(800, 0), Vector2(800, 600), Vector2(0, 600)]),
				"residents": 1, "spawns": [Vector2(400, 40)], "rally": Vector2(100, 300)},
			{"id": &"second", "name": "Second", "act": 2, "cells": 6, "control_mode": Region.ControlMode.CELLS,
				"outline": PackedVector2Array([Vector2(800, 100), Vector2(1600, 100), Vector2(1500, 500), Vector2(800, 500)]),
				"residents": 0, "spawns": [Vector2(1200, 130)], "rally": Vector2(880, 300)},
		],
		"gates": [{"from": 0, "position": Vector2(800, 300), "size": Vector2(40, 140), "rotation": 0.0}],
		"hazards": [{"type": "mucus", "rect": Rect2(200, 400, 200, 100), "flow": Vector2(-20, 0)}],
		"obstacles": [{"rect": Rect2(500, 200, 60, 60), "blocks_throws": false}],
	}
