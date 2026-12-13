extends Control
## Route choice, vaccinated option, records and the results download.

var _vaccinated: CheckBox
var _status: Label


func _ready() -> void:
	get_tree().paused = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.12, 0.05, 0.1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var box := UiKit.centered_dialog(self, 460)
	box.add_child(UiKit.label("Pathogen Commander", 24, UiKit.ACCENT))
	var who := HBoxContainer.new()
	who.add_child(UiKit.label("Participant: %s   " % GameState.participant_code, UiKit.FONT_SMALL, Color(1, 1, 1, 0.7)))
	who.add_child(UiKit.button("Change", func() -> void: get_tree().change_scene_to_file("res://ui/menus/participant_screen.tscn")))
	box.add_child(who)
	box.add_child(HSeparator.new())
	box.add_child(UiKit.label("Choose a transmission route", UiKit.FONT_NORMAL, Color(1.0, 0.8, 0.5)))
	for route: Dictionary in Routes.ALL:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var available: bool = route.scene != ""
		var b := UiKit.button("Play" if available else "Soon", _start.bind(route))
		b.disabled = not available
		b.custom_minimum_size = Vector2(60, 0)
		row.add_child(b)
		var text := "%s  -  %s" % [route.name, route.microbe]
		var best := DataLogger.best_time(route.id)
		if best > 0.0:
			text += "   best %d:%02d" % [int(best) / 60, int(best) % 60]
		# Secret-route category: only shown once someone has found it.
		var secret := DataLogger.best_time(route.id, "secret")
		if secret > 0.0:
			text += "   secret %d:%02d" % [int(secret) / 60, int(secret) % 60]
		row.add_child(UiKit.label(text, UiKit.FONT_SMALL, Color.WHITE if available else Color(1, 1, 1, 0.45)))
		box.add_child(row)
	box.add_child(HSeparator.new())
	# Defense mode (design doc 14): unlocked after the first win.
	var unlocked := not DataLogger.wins().is_empty()
	box.add_child(UiKit.label("Defense mode: you are the immune system" if unlocked else "Defense mode: win a match to unlock",
		UiKit.FONT_NORMAL, Color(0.6, 0.8, 1.0) if unlocked else Color(1, 1, 1, 0.45)))
	for entry: Dictionary in Routes.DEFENSE:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var b := UiKit.button("Defend", _start_defense.bind(entry))
		b.disabled = not unlocked
		b.custom_minimum_size = Vector2(60, 0)
		row.add_child(b)
		row.add_child(UiKit.label(entry.name, UiKit.FONT_SMALL, Color.WHITE if unlocked else Color(1, 1, 1, 0.45)))
		box.add_child(row)
	box.add_child(HSeparator.new())
	_vaccinated = CheckBox.new()
	_vaccinated.text = "Ali got his flu shot this year (flu only: harder to attack, easier to defend)"
	_vaccinated.button_pressed = GameState.vaccinated
	_vaccinated.add_theme_font_size_override("font_size", UiKit.FONT_SMALL)
	_vaccinated.focus_mode = Control.FOCUS_NONE
	box.add_child(_vaccinated)
	box.add_child(HSeparator.new())
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 8)
	tools.add_child(UiKit.button("Download results", func() -> void:
		_status.text = "Saved to " + DataLogger.download_results()))
	if not OS.has_feature("web"):
		tools.add_child(UiKit.button("Quit", func() -> void: get_tree().quit()))
	box.add_child(tools)
	_status = UiKit.label("", 10, Color(1, 1, 1, 0.6))
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(420, 0)
	box.add_child(_status)


func _start_defense(entry: Dictionary) -> void:
	GameState.vaccinated = _vaccinated.button_pressed and entry.get("vaccine", false)
	GameState.mode = &"defense"
	get_tree().change_scene_to_file(entry.scene)


func _start(route: Dictionary) -> void:
	# Only routes with a vaccine option use it (the flu shot).
	GameState.vaccinated = _vaccinated.button_pressed and route.get("vaccine", false)
	GameState.route_id = route.id
	get_tree().change_scene_to_file(route.scene)
