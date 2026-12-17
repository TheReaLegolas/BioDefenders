class_name GameHUD
extends CanvasLayer
## In-match HUD: front line, unit counts, day / fever / mutation points, news ticker,
## radio callouts, info cards, banners, tutorial hints, Tab body map with mutation shop,
## pause menu and the end screen. Nothing here pauses the game except Esc and the end screen.

const GROUP := &"game_hud"
const REGION_BAR := preload("res://ui/hud/region_bar.gd")
const TICKER_LINES := 3
const TICKER_TIME := 8.0
const CARD_TIME := 8.0
const RADIO_TIME := 2.2

@export var swarm: SwarmManager
@export var route: Route
@export var shop: MutationShop
@export var director: BodyDirector
@export var menu_scene: String = "res://ui/menus/main_menu.tscn"

var _forms_label: Label
var _info_label: Label
var _goal_label: Label
var _radio_label: Label
var _banner_label: Label
var _hint_label: Label
var _ticker_box: VBoxContainer
var _cards_box: VBoxContainer
var _tab_overlay: Control
var _tab_content: VBoxContainer
var _pause_overlay: Control
var _end_overlay: Control

var _radio_timer := 0.0
var _last_radio := ""
var _last_radio_time := -10.0
var _banner_timer := 0.0
var _card_queue: Array[StringName] = []
var _cards_this_match: Dictionary[StringName, bool] = {}


var _new_achievements: Array[StringName] = []
var _body_map: BodyMap


func _ready() -> void:
	add_to_group(GROUP)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	swarm.counts_changed.connect(_refresh_forms)
	swarm.selected_slot_changed.connect(func(_s: int) -> void: _refresh_forms())
	EventBus.form_unlocked.connect(func(_f: StringName) -> void: _refresh_forms())
	EventBus.news.connect(_add_news)
	EventBus.radio.connect(_show_radio)
	EventBus.card_requested.connect(_request_card)
	EventBus.retreat_started.connect(func(_a: StringName, _b: StringName) -> void: _banner("RETREAT!", Color(1, 0.5, 0.4)))
	EventBus.region_captured.connect(func(id: StringName) -> void:
		var region := route.region_by_id(id)
		_banner("%s CAPTURED" % (region.display_name.to_upper() if region else "REGION"), Color(0.85, 0.6, 1.0)))
	EventBus.act_started.connect(func(act: int) -> void:
		var title := ActDirector.title(route.route_id, act)
		_banner("ACT %d%s" % [act, (" · " + title.to_upper()) if title != "" else ""], Color(1.0, 0.85, 0.5)))
	EventBus.adaptive_immunity_started.connect(func() -> void: _banner("ADAPTIVE IMMUNITY", Color(0.6, 0.8, 1.0)))
	EventBus.mutation_points_changed.connect(func(_p: int) -> void: _refresh_tab())
	EventBus.match_ended.connect(_on_match_ended)
	EventBus.achievement_unlocked.connect(func(id: StringName) -> void: _new_achievements.append(id))
	_refresh_forms()


func _process(delta: float) -> void:
	if not get_tree().paused:
		_update_info()
	if _radio_timer > 0.0:
		_radio_timer -= delta
		_radio_label.modulate.a = clampf(_radio_timer / 0.4, 0.0, 1.0)
	if _banner_timer > 0.0:
		_banner_timer -= delta
		_banner_label.modulate.a = clampf(_banner_timer / 0.5, 0.0, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if _end_overlay.visible:
		return
	if event.is_action_pressed("pause"):
		_set_paused(not _pause_overlay.visible)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("region_map") and not _pause_overlay.visible:
		_tab_overlay.visible = not _tab_overlay.visible
		_refresh_tab()
		get_viewport().set_input_as_handled()


## Tutorial hints (short, never pause). Empty text hides the hint.
func show_hint(text: String) -> void:
	_hint_label.text = text
	_hint_label.visible = text != ""


# --- Build ------------------------------------------------------------------------

func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var bar := REGION_BAR.new()
	bar.route = route
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_top = 4
	root.add_child(bar)

	_goal_label = UiKit.label("", UiKit.FONT_SMALL, Color(1.0, 0.95, 0.75))
	_goal_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_goal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_goal_label.offset_left = -300
	_goal_label.offset_right = 300
	_goal_label.offset_top = 38
	root.add_child(_goal_label)

	_forms_label = UiKit.label("", UiKit.FONT_SMALL)
	_forms_label.position = Vector2(10, 46)
	root.add_child(_forms_label)

	_info_label = UiKit.label("", UiKit.FONT_SMALL)
	_info_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_info_label.offset_left = -260
	_info_label.offset_right = -10
	_info_label.offset_top = 46
	root.add_child(_info_label)

	_radio_label = UiKit.label("", UiKit.FONT_NORMAL, Color(1.0, 0.9, 0.5))
	_radio_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_radio_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_radio_label.offset_left = -250
	_radio_label.offset_right = 250
	_radio_label.offset_top = 62
	_radio_label.modulate.a = 0.0
	root.add_child(_radio_label)

	_banner_label = UiKit.label("", UiKit.FONT_BIG)
	_banner_label.set_anchors_preset(Control.PRESET_CENTER)
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_label.offset_left = -300
	_banner_label.offset_right = 300
	_banner_label.offset_top = -120
	_banner_label.modulate.a = 0.0
	root.add_child(_banner_label)

	_hint_label = UiKit.label("", UiKit.FONT_NORMAL, Color(1, 1, 1, 0.95))
	_hint_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.offset_left = -300
	_hint_label.offset_right = 300
	_hint_label.offset_top = -110
	_hint_label.visible = false
	root.add_child(_hint_label)

	_ticker_box = VBoxContainer.new()
	_ticker_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ticker_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_ticker_box.offset_left = 10
	_ticker_box.offset_top = -70
	_ticker_box.offset_right = 520
	_ticker_box.offset_bottom = -8
	_ticker_box.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(_ticker_box)

	_cards_box = VBoxContainer.new()
	_cards_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cards_box.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_cards_box.offset_left = -250
	_cards_box.offset_right = -10
	_cards_box.offset_top = 110
	_cards_box.add_theme_constant_override("separation", 6)
	root.add_child(_cards_box)

	_tab_overlay = UiKit.panel(12)
	_tab_overlay.set_anchors_preset(Control.PRESET_CENTER)
	_tab_overlay.offset_left = -320
	_tab_overlay.offset_right = 320
	_tab_overlay.offset_top = -170
	_tab_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_tab_overlay.visible = false
	root.add_child(_tab_overlay)
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 16)
	_tab_overlay.add_child(tab_row)
	_body_map = BodyMap.new()
	tab_row.add_child(_body_map)
	_tab_content = VBoxContainer.new()
	_tab_content.custom_minimum_size = Vector2(380, 0)
	tab_row.add_child(_tab_content)

	_pause_overlay = Control.new()
	_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.visible = false
	root.add_child(_pause_overlay)
	var pause_box := UiKit.centered_dialog(_pause_overlay, 260)
	pause_box.add_child(UiKit.label("Paused", 20))
	pause_box.add_child(UiKit.button("Resume", func() -> void: _set_paused(false)))
	pause_box.add_child(UiKit.button("Give up (back to menu)", _go_to_menu))

	_end_overlay = Control.new()
	_end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.visible = false
	root.add_child(_end_overlay)


# --- Live info ------------------------------------------------------------------------

func _refresh_forms() -> void:
	var lines: PackedStringArray = []
	var counts := swarm.get_counts()
	for i in counts.size():
		var entry := counts[i]
		var stats: UnitStats = entry.stats
		var marker := ">" if i == swarm.selected_slot else "  "
		if not swarm.is_unlocked(stats):
			var how := "joins later" if not swarm.is_pathogen else "locked: Tab"
			lines.append("%s[%d] %s  (%s)" % [marker, i + 1, stats.display_name, how])
			continue
		lines.append("%s[%d] %s   swarm %d   field %d   total %d" % [
			marker, i + 1, stats.display_name, entry.swarm, entry.field, entry.total])
	_forms_label.text = "\n".join(lines)


func _update_info() -> void:
	var defense := get_tree().get_first_node_in_group(DefenseController.GROUP) as DefenseController
	if defense:
		_update_defense_info(defense)
		return
	_goal_label.text = goal_text()
	var fever := "   FEVER" if GameState.red_speed_multiplier < 1.0 else ""
	var minutes := int(GameState.match_time) / 60
	var seconds := int(GameState.match_time) % 60
	_info_label.text = "Day %d%s   %d:%02d\nMutation points: %d  [Tab]\n%s%d FPS" % [
		GameState.day, fever, minutes, seconds, GameState.mutation_points, _special_line(), Engine.get_frames_per_second()]


## "[E] Biofilm: ready" (or seconds left); empty for microbes without an E ability.
func _special_line() -> String:
	var commander := swarm.commander
	if commander == null or commander.special_name() == "":
		return ""
	var state := "ready" if commander.special_cooldown <= 0.0 else "%d s" % ceili(commander.special_cooldown)
	if not commander.special_unlocked():
		state = "locked (Tab)"
	return "[E] %s: %s\n" % [commander.special_name(), state]


## One short line saying what the front region needs, with a live count (attack mode).
func goal_text() -> String:
	var front := route.front_region() if route else null
	if front == null or not swarm.is_pathogen:
		return ""
	var free := 0 # bacteria not stuck in a colony (following, thrown, waiting)
	for unit in swarm.units:
		if unit.state != Unit.State.SETTLED:
			free += 1
	match front.control_mode:
		Region.ControlMode.TRANSIT:
			if not front.exit_open:
				return "Goal: wait at the marked exit until it opens"
			return "Goal: get %d into the marked exit   %d / %d" % [
				front.required_transit, front.units_at_exit(), front.required_transit]
		Region.ControlMode.COLONY:
			var text := "Goal: throw bacteria here and leave them to settle   colony %d / %d" % [
				front.colony_points(), front.required_colony]
			if free == 0:
				text += "\nNo free bacteria: hold right click to whistle some back"
			return text
	return "Goal: infect cells here   %d / %d" % [front.taken_count(), front.required_cells()]


func _update_defense_info(defense: DefenseController) -> void:
	var minutes := int(GameState.match_time) / 60
	var seconds := int(GameState.match_time) % 60
	var fever := "FEVER ON" if defense.fever_on else "fever off"
	var medicine := "working" if defense.antibiotic_active() else "ready"
	_info_label.text = "Day %d   %d:%02d\nBody energy %d%%   [F] %s\n[E] antibiotic: %s\n%d FPS" % [
		GameState.day, minutes, seconds, int(defense.body_energy), fever, medicine, Engine.get_frames_per_second()]


func _add_news(text: String) -> void:
	if text == "" or text.begins_with("news."):
		return
	var line := UiKit.label("> " + text, UiKit.FONT_SMALL, Color(0.85, 1.0, 0.85))
	_ticker_box.add_child(line)
	while _ticker_box.get_child_count() > TICKER_LINES:
		_ticker_box.get_child(0).queue_free()
		_ticker_box.remove_child(_ticker_box.get_child(0))
	var tween := line.create_tween()
	tween.tween_interval(TICKER_TIME)
	tween.tween_property(line, "modulate:a", 0.0, 1.0)
	tween.tween_callback(line.queue_free)


func _show_radio(text: String) -> void:
	var now := GameState.match_time
	if text == _last_radio and now - _last_radio_time < 6.0:
		return
	_last_radio = text
	_last_radio_time = now
	_radio_label.text = "\"" + text + "\""
	_radio_timer = RADIO_TIME


func _banner(text: String, color: Color) -> void:
	_banner_label.text = text
	_banner_label.add_theme_color_override("font_color", color)
	_banner_timer = 1.8


func _request_card(card_id: StringName) -> void:
	if _cards_this_match.has(card_id) or DataLogger.has_seen_card(card_id):
		return
	if not Texts.has("cards.%s.title" % card_id):
		return
	_cards_this_match[card_id] = true
	var card := UiKit.panel(8)
	card.custom_minimum_size = Vector2(240, 0)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(box)
	box.add_child(UiKit.label(Texts.get_text("cards.%s.title" % card_id), UiKit.FONT_NORMAL, Color(1.0, 0.8, 0.5)))
	var text := UiKit.label(Texts.get_text("cards.%s.text" % card_id), UiKit.FONT_SMALL)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(224, 0)
	box.add_child(text)
	_cards_box.add_child(card)
	while _cards_box.get_child_count() > 3:
		var oldest := _cards_box.get_child(0)
		_cards_box.remove_child(oldest)
		oldest.queue_free()
	EventBus.card_shown.emit(card_id)
	var tween := card.create_tween()
	tween.tween_interval(CARD_TIME)
	tween.tween_property(card, "modulate:a", 0.0, 0.8)
	tween.tween_callback(card.queue_free)


# --- Tab: body map + mutations ------------------------------------------------------

func _refresh_tab() -> void:
	if _tab_overlay == null or not _tab_overlay.visible:
		return
	for child in _tab_content.get_children():
		child.queue_free()
	_body_map.route = route
	_tab_content.add_child(UiKit.label("Body map", 18, Color(1.0, 0.8, 0.5)))
	for region in route.regions:
		var state_text: String = ["held by the body", "fighting", "captured"][region.state]
		if GameState.mode == &"defense":
			state_text = ["healthy", "infected", "taken by the infection"][region.state]
		var front := "  < front" if region.index == route.front_index else ""
		_tab_content.add_child(UiKit.label("%d. %s: %s (%d%%)%s" % [region.index + 1, region.display_name, state_text, int(region.control), front], UiKit.FONT_SMALL))
	_tab_content.add_child(HSeparator.new())
	if shop == null:
		return
	_tab_content.add_child(UiKit.label("Mutation points: %d" % GameState.mutation_points, UiKit.FONT_NORMAL, Color(0.85, 0.6, 1.0)))
	if shop:
		var sorted := shop.upgrades.duplicate()
		sorted.sort_custom(func(x: MutationUpgrade, y: MutationUpgrade) -> bool: return x.tier < y.tier)
		var is_tree: bool = sorted.size() > 0 and (sorted[-1] as MutationUpgrade).tier > 1
		var row := 0
		for upgrade: MutationUpgrade in sorted:
			if is_tree and upgrade.tier != row:
				row = upgrade.tier
				_tab_content.add_child(UiKit.label("Step %d" % row, UiKit.FONT_SMALL, Color(1.0, 0.85, 0.5)))
			var text := "%s  (%d)" % [upgrade.display_name, upgrade.cost]
			if shop.is_bought(upgrade):
				text = upgrade.display_name + "  (done)"
			var b := UiKit.button(text, func() -> void:
				shop.buy(upgrade)
				_refresh_tab())
			b.disabled = not shop.can_buy(upgrade)
			b.tooltip_text = upgrade.description
			_tab_content.add_child(b)
			var reason := shop.why_not(upgrade)
			if reason != "" and reason != "Already have it" and reason != "Not enough points":
				_tab_content.add_child(UiKit.label(reason, 10, Color(1.0, 0.6, 0.5)))
			var d := UiKit.label(upgrade.description, 10, Color(1, 1, 1, 0.7))
			d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			d.custom_minimum_size = Vector2(370, 0)
			_tab_content.add_child(d)
	_tab_content.add_child(UiKit.label("Tab to close", 10, Color(1, 1, 1, 0.5)))


# --- Pause / end ---------------------------------------------------------------------

func _set_paused(value: bool) -> void:
	_pause_overlay.visible = value
	get_tree().paused = value


func _go_to_menu() -> void:
	get_tree().paused = false
	if GameState.in_match:
		GameState.end_match(&"loss", &"gave_up")
	get_tree().change_scene_to_file(menu_scene)


func _on_match_ended(result: StringName, reason_id: StringName) -> void:
	_tab_overlay.visible = false
	_pause_overlay.visible = false
	if reason_id == &"gave_up":
		return
	get_tree().paused = true
	_end_overlay.visible = true
	var box := UiKit.centered_dialog(_end_overlay, 460)
	var won := result == &"win" or result == &"sepsis"
	var title := "Ali is sick!" if won else "Infection stopped"
	if GameState.mode == &"defense":
		title = "Ali is healthy!" if won else "Ali got sick"
	if result == &"sepsis":
		title = "Intensive care"
	box.add_child(UiKit.label(title, 24, Color(0.85, 0.6, 1.0) if won else Color(0.6, 0.8, 1.0)))
	var reason := UiKit.label(Texts.get_text("defeat." + String(reason_id), Texts.get_text("defeat.cleared")), UiKit.FONT_NORMAL)
	reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reason.custom_minimum_size = Vector2(428, 0)
	box.add_child(reason)
	var minutes := int(GameState.match_time) / 60
	var seconds := int(GameState.match_time) % 60
	var time_text := "Time: %d:%02d   Day %d" % [minutes, seconds, GameState.day]
	if won and DataLogger.last_match_record:
		time_text += "   NEW RECORD!"
	box.add_child(UiKit.label(time_text, UiKit.FONT_SMALL, Color(1, 1, 1, 0.8)))
	box.add_child(HSeparator.new())
	box.add_child(UiKit.label(Texts.get_text("report.title"), UiKit.FONT_NORMAL, Color(1.0, 0.8, 0.5)))
	for line in DoctorsReport.build(result, route, director):
		var l := UiKit.label("- " + line, UiKit.FONT_SMALL)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(428, 0)
		box.add_child(l)
	for id in _new_achievements:
		var a := Progression.achievement(id)
		box.add_child(UiKit.label("Achievement: %s  -  %s" % [a.title, a.text], UiKit.FONT_SMALL, Color(1.0, 0.85, 0.3)))
	box.add_child(HSeparator.new())
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	box.add_child(buttons)
	buttons.add_child(UiKit.button("Play again", func() -> void:
		get_tree().paused = false
		get_tree().reload_current_scene()))
	buttons.add_child(UiKit.button("Main menu", func() -> void:
		get_tree().paused = false
		get_tree().change_scene_to_file(menu_scene)))
	buttons.add_child(UiKit.button("Download results", func() -> void: DataLogger.download_results()))
