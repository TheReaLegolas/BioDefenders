class_name DoctorsReport
## "What really happened in this match?" - three short lines (design doc 12).


static func build(result: StringName, route: Route, director: BodyDirector) -> PackedStringArray:
	var lines: PackedStringArray = []
	if result == &"win":
		lines.append(Texts.format("report.won", {"days": GameState.day}))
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

	var mutant_used := int((DataLogger.current.get("throws_by_form", {}) as Dictionary).get("mutant", 0)) > 0
	if GameState.vaccinated and mutant_used:
		lines.append(Texts.get_text("report.vaccinated_mutant"))
	elif GameState.vaccinated:
		lines.append(Texts.get_text("report.vaccinated"))
	else:
		lines.append(Texts.get_text("report.prevention_" + String(GameState.route_id)))
	return lines
