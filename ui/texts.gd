class_name Texts
## Reads in-game text from config/texts/en.json (one file, so the biology teacher can review it).
##     Texts.get_text("cards.macrophage.title")
##     Texts.format("news.day", {"day": 3})

const PATH := "res://config/texts/en.json"

static var _data: Dictionary = {}


static func get_text(key: String, fallback: String = "") -> String:
	if _data.is_empty():
		var file := FileAccess.open(PATH, FileAccess.READ)
		if file:
			var parsed: Variant = JSON.parse_string(file.get_as_text())
			if parsed is Dictionary:
				_data = parsed
	var node: Variant = _data
	for part in key.split("."):
		if node is Dictionary and (node as Dictionary).has(part):
			node = node[part]
		else:
			return fallback if fallback != "" else key
	return str(node)


static func has(key: String) -> bool:
	return get_text(key, "<missing>") != "<missing>"


static func format(key: String, values: Dictionary) -> String:
	return get_text(key).format(values)
