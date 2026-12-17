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
	EventBus.front_changed.connect(func(region_id: StringName) -> void:
		var region := route.region_by_id(region_id) if route else null
		if region and region.entry_card != &"":
			_card(region.entry_card))
	EventBus.immune_unit_spawned.connect(_on_immune_spawned)
	EventBus.cell_infected.connect(_on_cell_infected)
	EventBus.cell_burst.connect(_on_cell_burst)
	EventBus.form_unlocked.connect(func(form: StringName) -> void:
		if form == &"mutant":
			_card(&"mutant"))
	EventBus.unit_thrown.connect(_on_unit_thrown)
	EventBus.unit_settled.connect(func(_unit: Node) -> void: _card(&"colony"))
	EventBus.antibiotic_given.connect(_on_antibiotic)


func _on_match_started(route_id: StringName, vaccinated: bool) -> void:
	if Texts.has("news.start_" + String(route_id)):
		_news(Texts.get_text("news.start_" + String(route_id)))
	if vaccinated:
		_news(Texts.get_text("news.vaccinated"))
		_card(&"vaccine")


## Each route's microbe gets its own card on the first throw.
const MICROBE_CARDS := {&"hands": &"norovirus", &"wound": &"staph", &"mosquito": &"plasmodium",
	&"tuberculosis": &"tb", &"rabies": &"rabies", &"superbug": &"mrsa"}


func _on_unit_thrown(unit: Node, form: StringName) -> void:
	if MICROBE_CARDS.has(GameState.route_id):
		_card(MICROBE_CARDS[GameState.route_id])
	var c := Combatant.of(unit)
	if c and c.microbe_type == UnitTags.MicrobeType.BACTERIA:
		_card(&"bacteria")
	elif c and c.microbe_type == UnitTags.MicrobeType.VIRUS:
		_card(&"virus")
	if form != &"normal" and form != &"mutant":
		_card(form) # flagellated / encapsulated / toxin / biofilm / sporozoite ...


func _on_cell_infected(_cell: Node, form: StringName) -> void:
	match form:
		&"sporozoite":
			_card(&"liver_stage")
		&"merozoite":
			_card(&"no_mhc")
		_:
			_card(&"infected_cell")


var _last_burst_news := -100.0


func _on_cell_burst(cell: Node, _form: StringName) -> void:
	if (cell as HostCell).look == HostCell.Look.RED_BLOOD_CELL:
		_card(&"rbc_burst")
		if GameState.match_time - _last_burst_news > 25.0:
			_last_burst_news = GameState.match_time
			_news(Texts.get_text("news.rbc_burst"))
	else:
		_card(&"merozoite")


func _on_antibiotic() -> void:
	if GameState.mode == &"defense":
		return # DefenseController writes its own news for the doctor's antibiotics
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
