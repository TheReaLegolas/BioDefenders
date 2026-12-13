extends Node
## Autoloaded as "DataLogger". Records every match for the experiment (design doc 16),
## keeps per-participant progress (cards seen) and best times, and exports JSON / CSV.
## Saved in user:// (in the web build that is the browser's storage for this site).
## No names are ever stored: only the participant code.

const SAVE_PATH := "user://pathogen_commander_data.json"
const FORMAT_VERSION := 1

var data: Dictionary = {"version": FORMAT_VERSION, "matches": [], "profiles": {}, "records": {}}
var current: Dictionary = {}
## Tests turn this off so they never touch the real save file.
var save_enabled: bool = true
## Set when the last finished match beat a record.
var last_match_record: bool = false


func _ready() -> void:
	_load()
	EventBus.match_started.connect(_on_match_started)
	EventBus.match_ended.connect(_on_match_ended)
	EventBus.region_captured.connect(func(id: StringName) -> void: _append(&"regions_captured", String(id)))
	EventBus.region_lost.connect(func(id: StringName) -> void: _append(&"regions_lost", String(id)))
	EventBus.retreat_started.connect(func(_a: StringName, _b: StringName) -> void: _add(&"retreats", 1))
	EventBus.unit_thrown.connect(_on_unit_thrown)
	EventBus.cell_infected.connect(func(_c: Node, _f: StringName) -> void: _add(&"cells_infected", 1))
	EventBus.factory_destroyed.connect(func(_c: Node, _t: StringName) -> void: _add(&"factories_destroyed", 1))
	EventBus.unit_died.connect(_on_unit_died)
	EventBus.upgrade_bought.connect(func(id: StringName) -> void: _append(&"upgrades", String(id)))
	EventBus.card_shown.connect(_on_card_shown)
	EventBus.cough.connect(func(_r: StringName) -> void: _add(&"coughs", 1))
	EventBus.antibiotic_given.connect(func() -> void:
		if not current.is_empty():
			current.antibiotic_event = true)


# --- Profiles -----------------------------------------------------------------------

## Routes this participant has won (attack wins, defense wins and sepsis all count).
func wins() -> Array:
	return (_profile().wins as Array).duplicate()


func _profile() -> Dictionary:
	var code := GameState.participant_code if GameState.participant_code != "" else "unknown"
	var profiles: Dictionary = data.profiles
	if not profiles.has(code):
		profiles[code] = {"seen_cards": [], "matches_played": 0, "wins": []}
	var profile: Dictionary = profiles[code]
	if not profile.has("achievements"):
		profile["achievements"] = []
	return profile


## The current participant's profile (read-only use: menus, progression).
func profile() -> Dictionary:
	return _profile()


func has_achievement(id: StringName) -> bool:
	return (_profile().achievements as Array).has(String(id))


## Top times for a route and category ("normal" / "secret"): [{code, time}], fastest first.
func leaderboard(route_id: StringName, category: String = "normal") -> Array:
	var boards: Dictionary = data.get("leaderboards", {})
	return (boards.get(String(route_id), {}) as Dictionary).get(category, [])


func has_seen_card(card_id: StringName) -> bool:
	return (_profile().seen_cards as Array).has(String(card_id))


## Number of matches this participant has started on this device (sets GameState.match_number).
func matches_played() -> int:
	return int(_profile().matches_played)


func best_time(route_id: StringName, category: String = "normal") -> float:
	var route_records: Dictionary = data.records.get(String(route_id), {})
	return float(route_records.get(category, -1.0))


# --- Recording -----------------------------------------------------------------------

func _on_match_started(route_id: StringName, vaccinated: bool) -> void:
	var profile := _profile()
	profile.matches_played = int(profile.matches_played) + 1
	GameState.match_number = int(profile.matches_played)
	current = {
		"participant_code": GameState.participant_code,
		"match_number": GameState.match_number,
		"started_at": Time.get_datetime_string_from_system(false, true),
		"mode": String(GameState.mode),
		"route": String(route_id),
		"difficulty": "vaccinated" if vaccinated else "normal",
		"result": "unfinished",
		"end_reason": "",
		"duration_seconds": 0.0,
		"last_day": 1,
		"regions_captured": [],
		"regions_lost": [],
		"retreats": 0,
		"throws_by_form": {},
		"mutant_used_vs_vaccinated": false,
		"cells_infected": 0,
		"factories_destroyed": 0,
		"units_lost": 0,
		"coughs": 0,
		"upgrades": [],
		"cards_seen": [],
		"sepsis_found": false,
		"antibiotic_event": false,
		"defense": {"antibiotics_used": 0, "antibiotics_vs_virus": 0, "resistant_bacteria_appeared": false},
	}
	_save()


func _on_match_ended(result: StringName, reason_id: StringName) -> void:
	if current.is_empty():
		return
	current.result = String(result)
	current.end_reason = String(reason_id)
	current.duration_seconds = snappedf(GameState.match_time, 0.1)
	current.last_day = GameState.day
	current.sepsis_found = result == &"sepsis"
	if result == &"sepsis":
		# Unlocks the "???" heart card in the encyclopedia.
		var seen: Array = _profile().seen_cards
		if not seen.has("sepsis"):
			seen.append("sepsis")
	(data.matches as Array).append(current)
	last_match_record = false
	if result == &"win" or result == &"sepsis":
		var category := "secret" if result == &"sepsis" else "normal"
		var route := String(current.route)
		var records: Dictionary = data.records
		if not records.has(route):
			records[route] = {}
		var best := float(records[route].get(category, -1.0))
		if best < 0.0 or current.duration_seconds < best:
			records[route][category] = current.duration_seconds
			last_match_record = true
		_add_to_leaderboard(route, category, current.duration_seconds)
		(_profile().wins as Array).append(route)
	for id in Progression.check_match(current, _profile()):
		EventBus.achievement_unlocked.emit(id)
	_save()


const LEADERBOARD_SIZE := 5


func _add_to_leaderboard(route: String, category: String, time: float) -> void:
	if not data.has("leaderboards"):
		data["leaderboards"] = {}
	var boards: Dictionary = data.leaderboards
	if not boards.has(route):
		boards[route] = {}
	var list: Array = (boards[route] as Dictionary).get(category, [])
	list.append({"code": GameState.participant_code, "time": time})
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.time) < float(b.time))
	boards[route][category] = list.slice(0, LEADERBOARD_SIZE)


func _on_unit_thrown(_unit: Node, form: StringName) -> void:
	if current.is_empty():
		return
	var throws: Dictionary = current.throws_by_form
	throws[String(form)] = int(throws.get(String(form), 0)) + 1
	if form == &"mutant" and GameState.vaccinated:
		current.mutant_used_vs_vaccinated = true


func _on_unit_died(combatant: Combatant, _info: DamageInfo) -> void:
	if combatant.team == UnitTags.Team.RED and combatant.microbe_type != UnitTags.MicrobeType.HOST_CELL:
		_add(&"units_lost", 1)


func _on_card_shown(card_id: StringName) -> void:
	var seen: Array = _profile().seen_cards
	if not seen.has(String(card_id)):
		seen.append(String(card_id))
	_append(&"cards_seen", String(card_id))


func _add(key: StringName, amount: int) -> void:
	if not current.is_empty() and GameState.in_match:
		current[key] = int(current.get(key, 0)) + amount


func _append(key: StringName, value: String) -> void:
	if not current.is_empty() and GameState.in_match:
		(current[key] as Array).append(value)


# --- Save / load --------------------------------------------------------------------

func _save() -> void:
	if not save_enabled:
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "\t"))


func _load() -> void:
	if OS.get_cmdline_user_args().has("--test") or not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(file.get_as_text()) if file else null
	if parsed is Dictionary and int(parsed.get("version", 0)) == FORMAT_VERSION:
		data = parsed


# --- Export (design doc 16: "Download results") ---------------------------------------

const CSV_COLUMNS := [
	"participant_code", "match_number", "started_at", "mode", "route", "difficulty", "result",
	"end_reason", "duration_seconds", "last_day", "regions_captured", "regions_lost", "retreats",
	"throws_by_form", "mutant_used_vs_vaccinated", "cells_infected", "factories_destroyed",
	"units_lost", "coughs", "upgrades", "cards_seen", "sepsis_found",
	"defense_antibiotics_used", "defense_antibiotics_vs_virus", "defense_resistant_bacteria_appeared",
]


func export_json() -> String:
	return JSON.stringify({"version": FORMAT_VERSION, "exported_at": Time.get_datetime_string_from_system(false, true), "matches": data.matches}, "\t")


func export_csv() -> String:
	var lines: PackedStringArray = [",".join(CSV_COLUMNS)]
	for m: Dictionary in data.matches:
		var row: PackedStringArray = []
		for column: String in CSV_COLUMNS:
			var value: Variant
			if column.begins_with("defense_"):
				value = (m.get("defense", {}) as Dictionary).get(column.trim_prefix("defense_"), "")
			else:
				value = m.get(column, "")
			row.append(_csv_cell(value))
		lines.append(",".join(row))
	return "\n".join(lines) + "\n"


func _csv_cell(value: Variant) -> String:
	var text: String
	if value is Array:
		text = ";".join(PackedStringArray(value))
	elif value is Dictionary:
		var parts: PackedStringArray = []
		for key in value:
			parts.append("%s=%s" % [key, value[key]])
		text = ";".join(parts)
	else:
		text = str(value)
	if text.contains(",") or text.contains("\"") or text.contains("\n"):
		text = "\"" + text.replace("\"", "\"\"") + "\""
	return text


## Web: the browser downloads both files. Desktop: saves them and opens the folder.
## Returns where the files went (for the UI).
func download_results() -> String:
	var stamp := Time.get_datetime_string_from_system(false, false).replace(":", "-").replace("T", "_")
	var base := "pathogen_commander_%s" % stamp
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(export_json().to_utf8_buffer(), base + ".json", "application/json")
		JavaScriptBridge.download_buffer(export_csv().to_utf8_buffer(), base + ".csv", "text/csv")
		return "your Downloads folder"
	DirAccess.make_dir_recursive_absolute("user://exports")
	for ext in ["json", "csv"]:
		var file := FileAccess.open("user://exports/%s.%s" % [base, ext], FileAccess.WRITE)
		if file:
			file.store_string(export_json() if ext == "json" else export_csv())
	var folder := ProjectSettings.globalize_path("user://exports")
	OS.shell_open(folder)
	return folder
