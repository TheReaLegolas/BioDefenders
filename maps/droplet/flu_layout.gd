extends RefCounted
## The flu (droplet) route as a real airway, in three acts (plan 2026-12-14-long-runs-foundation-flu).
##   Act 1, the nose:   nostril (nose hairs) > nasal cavity (three turbinate ridges) > back of the nose
##   Act 2, the throat: pharynx > larynx (narrow, cross it) > trachea (the mucus escalator)
##   Act 3, the lungs:  bronchi (left and right; the right one wider and steeper) > bronchioles > alveoli
## The air goes front to back through the nose, then down the throat into the lungs.
## Biology used here is listed in docs/biology_to_check.md.

const FLU_RULES := "res://config/global/region_rules_flu.tres"
const PINK := Color(0.97, 0.8, 0.78)
const THROAT_PINK := Color(0.95, 0.74, 0.74)
const LUNG_PINK := Color(0.98, 0.84, 0.84)
const CELLS := Region.ControlMode.CELLS
const TRANSIT := Region.ControlMode.TRANSIT


static func build() -> Dictionary:
	var areas := [
		# --- Act 1: the nose ------------------------------------------------------------------
		{"id": &"nostril", "name": "Nostril", "act": 1, "cells": 12, "residents": 1, "is_airway": true,
			"floor_color": PINK, "card": &"nose_hairs",
			"outline": _poly([60, 300, 300, 200, 620, 230, 700, 380, 700, 560, 600, 680, 250, 700, 60, 620, 0, 460]),
			"spawns": [Vector2(330, 230), Vector2(400, 670)], "rally": Vector2(140, 450)},
		{"id": &"nasal_cavity", "name": "Nasal cavity", "act": 1, "cells": 24, "residents": 3, "is_airway": true,
			"floor_color": PINK, "card": &"turbinates",
			"outline": _poly([700, 380, 900, 150, 1500, 100, 1950, 200, 2000, 300, 2000, 600, 1950, 750, 1400, 800, 900, 760, 700, 560]),
			"spawns": [Vector2(1200, 140), Vector2(1300, 770), Vector2(1900, 700)], "rally": Vector2(800, 470)},
		{"id": &"nasopharynx", "name": "Back of the nose", "act": 1, "cells": 16, "residents": 2, "is_airway": true,
			"floor_color": PINK,
			"outline": _poly([2000, 300, 2400, 250, 2600, 450, 2600, 1000, 2250, 1000, 2150, 700, 2000, 600]),
			"spawns": [Vector2(2560, 520), Vector2(2200, 680)], "rally": Vector2(2080, 450)},
		# --- Act 2: the throat ----------------------------------------------------------------
		{"id": &"pharynx", "name": "Throat", "act": 2, "cells": 20, "residents": 2, "is_airway": true,
			"floor_color": THROAT_PINK,
			"outline": _poly([2250, 1000, 2600, 1000, 2700, 1300, 2650, 1700, 2250, 1700, 2150, 1350]),
			"spawns": [Vector2(2190, 1350), Vector2(2660, 1300)], "rally": Vector2(2425, 1080)},
		{"id": &"larynx", "name": "Voice box", "act": 2, "control_mode": TRANSIT, "required": 14, "residents": 0,
			"is_airway": true, "floor_color": THROAT_PINK, "card": &"larynx",
			"exit_rect": Rect2(2370, 1980, 160, 110),
			"outline": _poly([2250, 1700, 2650, 1700, 2560, 2100, 2340, 2100]),
			"spawns": [], "rally": Vector2(2450, 1760)},
		{"id": &"trachea", "name": "Windpipe", "act": 2, "cells": 22, "residents": 2, "is_airway": true,
			"floor_color": THROAT_PINK,
			"outline": _poly([2340, 2100, 2560, 2100, 2580, 3300, 2320, 3300]),
			"spawns": [Vector2(2360, 2500), Vector2(2540, 2950)], "rally": Vector2(2450, 2170)},
		# --- Act 3: the lungs -----------------------------------------------------------------
		{"id": &"bronchi", "name": "Bronchi", "act": 3, "cells": 22, "residents": 2, "is_airway": true,
			"floor_color": LUNG_PINK, "card": &"right_bronchus",
			"outline": _poly([2320, 3300, 2580, 3300, 2950, 3900, 2650, 3900, 2450, 3560, 1950, 3900, 1700, 3900]),
			"spawns": [Vector2(2100, 3700), Vector2(2780, 3720)], "rally": Vector2(2450, 3380)},
		{"id": &"bronchioles", "name": "Bronchioles", "act": 3, "cells": 26, "residents": 2, "is_airway": true,
			"floor_color": LUNG_PINK,
			"outline": _poly([1500, 3900, 3100, 3900, 3200, 4300, 2900, 4600, 2000, 4600, 1400, 4300]),
			"spawns": [Vector2(1500, 4250), Vector2(3100, 4250), Vector2(2450, 4000)], "rally": Vector2(2800, 3980)},
		{"id": &"alveoli", "name": "Air sacs", "act": 3, "cells": 34, "residents": 4, "is_airway": true,
			"floor_color": Color(1.0, 0.88, 0.88), "card": &"alveoli",
			"outline": _poly([1300, 4600, 3300, 4600, 3400, 5000, 3000, 5400, 1700, 5400, 1200, 5000]),
			"spawns": [Vector2(1300, 5000), Vector2(3300, 5000), Vector2(2300, 5360)], "rally": Vector2(2450, 4680)},
	]
	for area in areas:
		area["rules"] = FLU_RULES
	return {
		"start": Vector2(140, 450),
		"areas": areas,
		"gates": [
			{"from": 0, "position": Vector2(700, 470), "size": Vector2(40, 180)},
			{"from": 1, "position": Vector2(2000, 450), "size": Vector2(40, 300)},
			{"from": 2, "position": Vector2(2425, 1000), "size": Vector2(350, 40)},
			{"from": 3, "position": Vector2(2450, 1700), "size": Vector2(400, 40)},
			{"from": 4, "position": Vector2(2450, 2100), "size": Vector2(220, 40)},
			{"from": 5, "position": Vector2(2450, 3300), "size": Vector2(260, 40)},
			{"from": 6, "position": Vector2(1825, 3900), "size": Vector2(250, 40)},
			{"from": 6, "position": Vector2(2800, 3900), "size": Vector2(300, 40)},
			{"from": 7, "position": Vector2(2450, 4600), "size": Vector2(900, 40)},
		],
		"hazards": [
			# Mucus at the front of the nose sweeps outward, toward the nostril.
			{"type": "mucus", "rect": Rect2(150, 560, 300, 110), "flow": Vector2(-28, 0)},
			{"type": "mucus", "rect": Rect2(1000, 650, 400, 110), "flow": Vector2(-30, 0)},
			{"type": "mucus", "rect": Rect2(1500, 160, 380, 100), "flow": Vector2(-30, 0)},
			# The mucus escalator carries mucus up the windpipe toward the throat.
			{"type": "conveyor", "rect": Rect2(2360, 2200, 180, 450), "flow": Vector2(0, -42)},
			{"type": "conveyor", "rect": Rect2(2360, 2780, 190, 450), "flow": Vector2(0, -42)},
			{"type": "mucus", "rect": Rect2(1600, 4100, 300, 120), "flow": Vector2(0, -24)},
			{"type": "mucus", "rect": Rect2(2800, 4150, 300, 120), "flow": Vector2(0, -24)},
		],
		"obstacles": _nose_hairs() + [
			# The three turbinates: curled bony ridges that split the nasal cavity into channels.
			{"rect": Rect2(950, 270, 520, 36), "blocks_throws": false},
			{"rect": Rect2(1000, 430, 600, 40), "blocks_throws": false},
			{"rect": Rect2(1050, 590, 560, 36), "blocks_throws": false},
			# Vocal folds: two ledges narrowing the voice box.
			{"rect": Rect2(2290, 1880, 110, 30), "blocks_throws": false},
			{"rect": Rect2(2500, 1880, 110, 30), "blocks_throws": false},
		],
	}


## Short stiff hairs just inside the nostril that catch particles.
static func _nose_hairs() -> Array:
	var hairs := []
	for p in [Vector2(260, 330), Vector2(300, 420), Vector2(340, 510), Vector2(420, 360), Vector2(460, 470), Vector2(500, 580), Vector2(560, 400)]:
		hairs.append({"rect": Rect2(p, Vector2(10, 46)), "blocks_throws": false})
	return hairs


static func _poly(xy: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(0, xy.size(), 2):
		points.append(Vector2(xy[i], xy[i + 1]))
	return points
