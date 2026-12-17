extends Control
## Main menu: routes, secret diseases, defense mode, the vaccinated option, achievements,
## records and the results download. Two columns so it fits 960x540.

var _vaccinated: CheckBox
var _status: Label
var _popup: Control


func _ready() -> void:
	get_tree().paused = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.12, 0.05, 0.1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var outer := UiKit.centered_dialog(self, 880)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	header.add_child(UiKit.label("Pathogen Commander", 24, UiKit.ACCENT))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	header.add_child(UiKit.label("Participant: %s" % GameState.participant_code, UiKit.FONT_SMALL, Color(1, 1, 1, 0.7)))
	header.add_child(UiKit.button("Change", func() -> void: get_tree().change_scene_to_file("res://ui/menus/participant_screen.tscn")))
	outer.add_child(header)
	outer.add_child(HSeparator.new())
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 24)
	outer.add_child(columns)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(470, 0)
	left.add_theme_constant_override("separation", 6)
	columns.add_child(left)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	columns.add_child(right)
	_build_routes(left)
	_build_secrets(left)
	_build_defense(right)
	_build_options(right)


func _row(button_text: String, on_pressed: Callable, enabled: bool, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var b := UiKit.button(button_text, on_pressed)
	b.disabled = not enabled
	b.custom_minimum_size = Vector2(64, 0)
	row.add_child(b)
	row.add_child(UiKit.label(text, UiKit.FONT_SMALL, Color.WHITE if enabled else Color(1, 1, 1, 0.45)))
	return row


static func _time(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]


func _build_routes(box: VBoxContainer) -> void:
	box.add_child(UiKit.label("Choose a transmission route", UiKit.FONT_NORMAL, Color(1.0, 0.8, 0.5)))
	for route: Dictionary in Routes.ALL:
		var text := "%s  -  %s" % [route.name, route.microbe]
		var best := DataLogger.best_time(route.id)
		if best > 0.0:
			text += "   best " + _time(best)
		# Secret-route category: only shown once someone has found it.
		var secret := DataLogger.best_time(route.id, "secret")
		if secret > 0.0:
			text += "   secret " + _time(secret)
		box.add_child(_row("Play", _start.bind(route), route.scene != "", text))


func _build_secrets(box: VBoxContainer) -> void:
	box.add_child(HSeparator.new())
	box.add_child(UiKit.label("Secret diseases", UiKit.FONT_NORMAL, Color(0.85, 0.6, 1.0)))
	var profile := DataLogger.profile()
	for disease: Dictionary in Progression.SECRET_DISEASES:
		var route := Routes.get_route(disease.id)
		var unlocked := Progression.is_unlocked(disease.id, profile)
		var text: String = disease.name if unlocked else "???   (%s)" % disease.how
		if unlocked:
			text += "  -  " + String(route.get("name", ""))
		box.add_child(_row("Play", _start.bind(route), unlocked and route.get("scene", "") != "", text))


func _build_defense(box: VBoxContainer) -> void:
	# Defense mode (design doc 14): unlocked after the first win.
	var unlocked := not DataLogger.wins().is_empty()
	box.add_child(UiKit.label("Defense mode: you are the immune system" if unlocked else "Defense mode: win a match to unlock",
		UiKit.FONT_NORMAL, Color(0.6, 0.8, 1.0) if unlocked else Color(1, 1, 1, 0.45)))
	for entry: Dictionary in Routes.DEFENSE:
		box.add_child(_row("Defend", _start_defense.bind(entry), unlocked, entry.name))


func _build_options(box: VBoxContainer) -> void:
	box.add_child(HSeparator.new())
	_vaccinated = CheckBox.new()
	_vaccinated.text = "Ali got his flu shot this year\n(flu only: harder to attack, easier to defend)"
	_vaccinated.button_pressed = GameState.vaccinated
	_vaccinated.add_theme_font_size_override("font_size", UiKit.FONT_SMALL)
	_vaccinated.focus_mode = Control.FOCUS_NONE
	box.add_child(_vaccinated)
	box.add_child(HSeparator.new())
	var earned := (DataLogger.profile().achievements as Array).size()
	var tools := GridContainer.new()
	tools.columns = 2
	tools.add_theme_constant_override("h_separation", 8)
	tools.add_theme_constant_override("v_separation", 6)
	tools.add_child(UiKit.button("Achievements %d/%d" % [earned, Progression.ACHIEVEMENTS.size()], _show_achievements))
	tools.add_child(UiKit.button("Records", _show_records))
	var cards := Encyclopedia.count_seen()
	tools.add_child(UiKit.button("Encyclopedia %d/%d" % [cards.x, cards.y], _show_encyclopedia))
	tools.add_child(UiKit.button("Download results", func() -> void:
		_status.text = "Saved to " + DataLogger.download_results()))
	var sound := UiKit.button("Sound: on" if Sfx.enabled else "Sound: off", func() -> void: pass)
	sound.pressed.connect(func() -> void:
		Sfx.enabled = not Sfx.enabled
		sound.text = "Sound: on" if Sfx.enabled else "Sound: off")
	tools.add_child(sound)
	var music := UiKit.button("Music: on" if Sfx.music_enabled else "Music: off", func() -> void: pass)
	music.pressed.connect(func() -> void:
		Sfx.music_enabled = not Sfx.music_enabled
		music.text = "Music: on" if Sfx.music_enabled else "Music: off")
	tools.add_child(music)
	if not OS.has_feature("web"):
		tools.add_child(UiKit.button("Quit", func() -> void: get_tree().quit()))
	box.add_child(tools)
	_status = UiKit.label("", 10, Color(1, 1, 1, 0.6))
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(300, 0)
	box.add_child(_status)


# --- Popups ---------------------------------------------------------------------

func _open_popup(title: String, width: float = 520.0) -> VBoxContainer:
	_close_popup()
	_popup = Control.new()
	_popup.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_popup)
	var box := UiKit.centered_dialog(_popup, width)
	box.add_child(UiKit.label(title, 18, Color(1.0, 0.8, 0.5)))
	return box


func _close_popup() -> void:
	if _popup:
		_popup.queue_free()
		_popup = null


func _show_achievements() -> void:
	var box := _open_popup("Achievements")
	for a: Dictionary in Progression.ACHIEVEMENTS:
		var have := DataLogger.has_achievement(a.id)
		var mark := "[x] " if have else "[  ] "
		box.add_child(UiKit.label(mark + a.title + "  -  " + a.text, UiKit.FONT_SMALL, Color.WHITE if have else Color(1, 1, 1, 0.5)))
	box.add_child(UiKit.button("Close", _close_popup))


func _show_encyclopedia() -> void:
	var box := _open_popup("Encyclopedia", 800)
	Encyclopedia.build(box)
	box.add_child(UiKit.button("Close", _close_popup))


## Fastest time to make Ali sick, per route, in two categories (design doc 13.2).
func _show_records() -> void:
	var box := _open_popup("Records: fastest time to make Ali sick", 600)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 4)
	for h in ["Route", "Normal", "Secret route"]:
		grid.add_child(UiKit.label(h, UiKit.FONT_SMALL, Color(1.0, 0.8, 0.5)))
	var routes: Array = Routes.ALL + Routes.SECRET
	for route: Dictionary in routes:
		grid.add_child(UiKit.label(route.name, UiKit.FONT_SMALL))
		for category in ["normal", "secret"]:
			var entries: PackedStringArray = []
			for e: Dictionary in DataLogger.leaderboard(route.id, category).slice(0, 3):
				entries.append("%s %s" % [_time(float(e.time)), e.code])
			grid.add_child(UiKit.label(", ".join(entries) if entries.size() > 0 else "-", UiKit.FONT_SMALL, Color(1, 1, 1, 0.8)))
	box.add_child(grid)
	box.add_child(UiKit.button("Close", _close_popup))


# --- Starting -------------------------------------------------------------------

func _start_defense(entry: Dictionary) -> void:
	GameState.vaccinated = _vaccinated.button_pressed and entry.get("vaccine", false)
	GameState.mode = &"defense"
	get_tree().change_scene_to_file(entry.scene)


func _start(route: Dictionary) -> void:
	# Only routes with a vaccine option use it (the flu shot).
	GameState.vaccinated = _vaccinated.button_pressed and route.get("vaccine", false)
	GameState.route_id = route.id
	GameState.mode = &"attack"
	get_tree().change_scene_to_file(route.scene)
