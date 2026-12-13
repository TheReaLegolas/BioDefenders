extends Node2D
## Art preview: every microbe, immune cell, commander and body cell at 4x size.
## Run: Godot --path . res://tests/art_gallery.tscn

const DIRS := ["res://config/red/forms/", "res://config/red/", "res://config/blue/"]
const SCALE := 4.0
const COLS := 9


class Item extends Node2D:
	var stats: Resource
	var kind := ""
	var anim := 0.0

	func _process(delta: float) -> void:
		anim += delta * 3.0
		queue_redraw()

	func _draw() -> void:
		match kind:
			"cell", "infected", "liver", "liver infected":
				var infected := kind.ends_with("infected")
				Art.body_cell(self, Vector2.ZERO, 8.0, Color(0.62, 0.32, 0.82) if infected else Color(0.98, 0.66, 0.64),
					Color(0.35, 0.12, 0.5) if infected else Color(0.72, 0.36, 0.48), kind.begins_with("liver"), anim, infected)
			"rbc", "rbc infected":
				Art.red_blood_cell(self, Vector2.ZERO, 7.0, Color(0.7, 0.3, 0.55) if kind == "rbc infected" else Color(0.86, 0.2, 0.22), kind == "rbc infected")
			_:
				var r: float = stats.radius
				Art.shadow(self, Vector2(0, r), r)
				Art.body(self, stats, Vector2.ZERO, r, stats.color, anim, Vector2.RIGHT)


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.93, 0.78, 0.76))
	var entries: Array = []
	for dir in DIRS:
		for file in DirAccess.get_files_at(dir):
			var path: String = dir + file.trim_suffix(".remap")
			if path.ends_with(".tres"):
				var res := load(path)
				if res is UnitStats or res is ImmuneStats or res is CommanderStats:
					entries.append([String(res.get("display_name")), res, ""])
	for kind in ["cell", "infected", "liver", "liver infected", "rbc", "rbc infected"]:
		entries.append([kind, null, kind])
	for i in entries.size():
		var spot := Vector2(i % COLS, i / COLS) * Vector2(106, 92) + Vector2(16, 6)
		var item := Item.new()
		item.stats = entries[i][1]
		item.kind = entries[i][2]
		item.position = spot + Vector2(45, 42)
		item.scale = Vector2.ONE * SCALE
		add_child(item)
		var label := Label.new()
		label.text = String(entries[i][0]).left(18)
		label.position = spot + Vector2(0, 70)
		label.add_theme_font_size_override("font_size", 10)
		label.add_theme_color_override("font_color", Color(0.2, 0.05, 0.1))
		add_child(label)
