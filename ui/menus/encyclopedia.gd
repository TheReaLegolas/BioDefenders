class_name Encyclopedia
## Every card the participant has met, collected (design doc 12). Optional to read.
## Unseen cards show as "???". Sepsis is a locked heart card until the secret route is found.

const SECTIONS := [
	{"title": "Microbes", "cards": [&"virus", &"mutant", &"infected_cell", &"bacteria", &"colony", &"flagellated", &"encapsulated",
		&"toxin", &"biofilm", &"norovirus", &"staph", &"mrsa", &"tb", &"tb_hiding", &"rabies", &"plasmodium", &"sporozoite",
		&"liver_stage", &"merozoite", &"rbc_burst", &"no_mhc"]},
	{"title": "Immune system", "cards": [&"macrophage", &"neutrophil", &"good_bacteria", &"adaptive", &"helper_t", &"killer_t",
		&"b_cell", &"vaccine", &"rabies_vaccine", &"fever", &"defense_fever"]},
	{"title": "The body and medicine", "cards": [&"mucus", &"cough", &"acid", &"acid_resistant", &"face_touch", &"hand_washing",
		&"clotting", &"blood_flow", &"nerve", &"antibiotic", &"resistance", &"defense", &"sepsis"]},
]


static func count_seen() -> Vector2i:
	var seen := 0
	var total := 0
	for section in SECTIONS:
		for id in section.cards:
			total += 1
			if DataLogger.has_seen_card(id):
				seen += 1
	return Vector2i(seen, total)


## Fills `box` with the collection; cards in a scrollable grid.
static func build(box: VBoxContainer) -> void:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(760, 380)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	for section in SECTIONS:
		list.add_child(UiKit.label(section.title, UiKit.FONT_NORMAL, Color(1.0, 0.8, 0.5)))
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		list.add_child(grid)
		for id: StringName in section.cards:
			grid.add_child(_card(id))


static func _card(id: StringName) -> Control:
	var p := UiKit.panel(6)
	p.custom_minimum_size = Vector2(240, 74)
	var v := VBoxContainer.new()
	p.add_child(v)
	var seen := DataLogger.has_seen_card(id)
	if seen:
		v.add_child(UiKit.label(Texts.get_text("cards.%s.title" % id), UiKit.FONT_SMALL, Color(1.0, 0.85, 0.5)))
		var text := UiKit.label(Texts.get_text("cards.%s.text" % id), 10, Color(1, 1, 1, 0.85))
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.custom_minimum_size = Vector2(226, 0)
		v.add_child(text)
	elif id == &"sepsis":
		var row := HBoxContainer.new()
		row.add_child(Heart.new())
		row.add_child(UiKit.label("???", UiKit.FONT_NORMAL, Color(1, 1, 1, 0.5)))
		v.add_child(row)
	else:
		v.add_child(UiKit.label("???", UiKit.FONT_NORMAL, Color(1, 1, 1, 0.35)))
	return p


## A heart silhouette for the locked sepsis card.
class Heart extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(28, 26)

	func _draw() -> void:
		var c := Color(0.55, 0.15, 0.2, 0.8)
		draw_circle(Vector2(9, 9), 7, c)
		draw_circle(Vector2(19, 9), 7, c)
		draw_colored_polygon(PackedVector2Array([Vector2(2.5, 11), Vector2(25.5, 11), Vector2(14, 24)]), c)
