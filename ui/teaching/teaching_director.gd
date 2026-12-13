class_name TeachingDirector
extends Node
## Turns game events into teaching UI requests (design doc 12): patient log (news ticker),
## commander radio lines and first-encounter cards. The HUD only displays them.
## All words come from config/texts/en.json.

@export var route: Route


func _ready() -> void:
	EventBus.match_started.connect(_on_match_started)
	EventBus.day_changed.connect(func(day: int) -> void: _news(Texts.format("news.day", {"day": day})))
	EventBus.fever_started.connect(func() -> void:
		_news(Texts.get_text("news.fever_started"))
		_radio("fever")
		_card(&"fever"))
	EventBus.fever_ended.connect(func() -> void: _news(Texts.get_text("news.fever_ended")))
	EventBus.cough.connect(func(_region: StringName) -> void:
		_news(Texts.get_text("news.cough"))
		_card(&"cough"))
	EventBus.adaptive_immunity_started.connect(func() -> void:
		_news(Texts.get_text("news.adaptive"))
		_card(&"adaptive"))
	EventBus.retreat_started.connect(func(_from: StringName, _to: StringName) -> void:
		_news(Texts.get_text("news.retreat")))
	EventBus.region_captured.connect(_on_region_captured)
	EventBus.immune_unit_spawned.connect(_on_immune_spawned)
	EventBus.cell_infected.connect(func(_cell: Node, _form: StringName) -> void: _card(&"infected_cell"))
	EventBus.form_unlocked.connect(func(form: StringName) -> void:
		if form == &"mutant":
			_card(&"mutant"))
	EventBus.unit_thrown.connect(func(_unit: Node, _form: StringName) -> void: _card(&"virus"))
	EventBus.antibiotic_given.connect(func() -> void: _news(Texts.get_text("news.antibiotic_virus")))


func _on_match_started(route_id: StringName, vaccinated: bool) -> void:
	_news(Texts.get_text("news.start_" + String(route_id)))
	if vaccinated:
		_news(Texts.get_text("news.vaccinated"))
		_card(&"vaccine")


func _on_region_captured(region_id: StringName) -> void:
	var key := "news.captured_" + String(region_id)
	if Texts.has(key):
		_news(Texts.get_text(key))
	_radio("captured")


func _on_immune_spawned(_unit: Node, form: StringName) -> void:
	if not _seen_this_match.has(form):
		_seen_this_match[form] = true
		_radio(String(form))
	_card(form)


var _seen_this_match: Dictionary[StringName, bool] = {}


func _news(text: String) -> void:
	EventBus.news.emit(text)


func _radio(key: String) -> void:
	var full := "radio." + key
	if Texts.has(full):
		EventBus.radio.emit(Texts.get_text(full))


func _card(card_id: StringName) -> void:
	EventBus.card_requested.emit(card_id)
