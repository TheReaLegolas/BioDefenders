class_name DoctorsReport
## "What really happened in this match?" - three short lines (design doc 12).


static func build(result: StringName, route: Route, director: BodyDirector) -> PackedStringArray:
	if GameState.mode == &"defense":
		return build_defense(result)
	var lines: PackedStringArray = []
	if result == &"sepsis":
		lines.append(Texts.get_text("report.sepsis"))
		lines.append(Texts.get_text("report.sepsis_real"))
		lines.append(Texts.get_text("report.prevention_" + String(GameState.route_id)))
		return lines
	if result == &"win":
		var key := "report.won_" + String(GameState.route_id)
		lines.append(Texts.format(key if Texts.has(key) else "report.won", {"days": GameState.day}))
	else:
		var region := route.front_region() if route else null
		lines.append(Texts.format("report.lost", {"region": region.display_name.to_lower() if region else "body"}))

	var adaptive_day := 99
	if director:
		adaptive_day = mini(director.config.killer_t_day, director.config.b_cell_day)
	if GameState.day >= adaptive_day:
		lines.append(Texts.format("report.adaptive_seen", {"day": adaptive_day}))
	else:
		lines.append(Texts.get_text("report.adaptive_not_seen"))

	if director and director._antibiotic_given and Routes.get_route(GameState.route_id).get("microbe_type", "") == "bacteria":
		lines.append(Texts.get_text("report.antibiotic_note"))
		return lines

	var mutant_used := int((DataLogger.current.get("throws_by_form", {}) as Dictionary).get("mutant", 0)) > 0
	if GameState.vaccinated and mutant_used:
		lines.append(Texts.get_text("report.vaccinated_mutant"))
	elif GameState.vaccinated:
		lines.append(Texts.get_text("report.vaccinated"))
	else:
		lines.append(Texts.get_text("report.prevention_" + String(GameState.route_id)))
	return lines


static func build_defense(result: StringName) -> PackedStringArray:
	var lines: PackedStringArray = []
	if result == &"win":
		lines.append(Texts.format("report.defense_won", {"days": GameState.day}))
	else:
		lines.append(Texts.get_text("report.defense_lost"))
	var defense: Dictionary = DataLogger.current.get("defense", {})
	var doses := int(defense.get("antibiotics_used", 0))
	if int(defense.get("antibiotics_vs_virus", 0)) > 0:
		lines.append(Texts.get_text("report.defense_antibiotic_misuse"))
	elif doses > 1:
		lines.append(Texts.format("report.defense_resistance", {"doses": doses}))
	lines.append(Texts.get_text("report.defense_adaptive"))
	return lines
