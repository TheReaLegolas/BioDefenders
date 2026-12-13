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
	EventBus.unit_thrown.connect(_on_unit_thrown)
	EventBus.unit_settled.connect(func(_unit: Node) -> void: _card(&"colony"))
	EventBus.antibiotic_given.connect(_on_antibiotic)


func _on_match_started(route_id: StringName, vaccinated: bool) -> void:
	_news(Texts.get_text("news.start_" + String(route_id)))
	if vaccinated:
		_news(Texts.get_text("news.vaccinated"))
		_card(&"vaccine")


## Each route's microbe gets its own card on the first throw.
const MICROBE_CARDS := {&"hands": &"norovirus", &"wound": &"staph"}


func _on_unit_thrown(unit: Node, form: StringName) -> void:
	if MICROBE_CARDS.has(GameState.route_id):
		_card(MICROBE_CARDS[GameState.route_id])
	var c := Combatant.of(unit)
	if c and c.microbe_type == UnitTags.MicrobeType.BACTERIA:
		_card(&"bacteria")
		_card(form) # flagellated / encapsulated / toxin / biofilm cards
	else:
		_card(&"virus")


func _on_antibiotic() -> void:
	var bacterial: bool = Routes.get_route(GameState.route_id).get("microbe_type", "virus") == "bacteria"
	_news(Texts.get_text("news.antibiotic_bacteria" if bacterial else "news.antibiotic_virus"))
	if bacterial:
		_radio("antibiotic")
	_card(&"antibiotic")


func _on_region_captured(region_id: StringName) -> void:
	var key := "news.captured_" + String(region_id)
	var route_key := key + "_" + String(GameState.route_id)
	if Texts.has(route_key):
		key = route_key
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
