extends Control
## First screen: the participant code (design doc 16). Names are never asked for.

const CODE_PATTERN := "^[A-Z]-\\d{1,3}$"

var _input: LineEdit
var _error: Label


func _ready() -> void:
	if OS.has_feature("perf_probe"):
		# The WebPerf export: go straight to the speed check (tests/perf_probe.tscn).
		get_tree().change_scene_to_file.call_deferred("res://tests/perf_probe.tscn")
		return
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.12, 0.05, 0.1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var box := UiKit.centered_dialog(self, 340)
	box.add_child(UiKit.label("Pathogen Commander", 24, UiKit.ACCENT))
	box.add_child(UiKit.label("Participant code (for example G-07)", UiKit.FONT_NORMAL))
	_input = LineEdit.new()
	_input.placeholder_text = "G-07"
	_input.max_length = 6
	_input.text = GameState.participant_code
	_input.text_submitted.connect(func(_t: String) -> void: _submit())
	box.add_child(_input)
	_error = UiKit.label("", UiKit.FONT_SMALL, Color(1, 0.5, 0.5))
	box.add_child(_error)
	box.add_child(UiKit.button("Continue", _submit))
	_input.grab_focus.call_deferred()


func _submit() -> void:
	var code := _input.text.strip_edges().to_upper()
	var regex := RegEx.create_from_string(CODE_PATTERN)
	if regex.search(code) == null:
		_error.text = "Use a letter, a dash and a number, like G-07."
		return
	GameState.participant_code = code
	get_tree().change_scene_to_file("res://ui/menus/main_menu.tscn")
