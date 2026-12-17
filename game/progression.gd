class_name Progression
## Unlockable secret diseases and achievements (design doc 13). Pure rules: DataLogger stores the
## profile and calls check_match() when a match ends.

## The five transmission routes; secret diseases don't count toward "win N routes".
const BASE_ROUTES: Array[String] = ["droplet", "hands", "food", "wound", "mosquito"]
const BACTERIAL_ROUTES: Array[String] = ["food", "wound", "tuberculosis"]

const SECRET_DISEASES := [
	{"id": &"tuberculosis", "name": "Tuberculosis", "how": "Win 3 different routes"},
	{"id": &"rabies", "name": "Rabies", "how": "Win all 5 routes"},
	{"id": &"superbug", "name": "Superbug (MRSA)", "how": "Win a bacterial match where antibiotics were given"},
]

const ACHIEVEMENTS := [
	{"id": &"no_retreat", "title": "Never look back", "text": "Win without a single retreat."},
	{"id": &"one_form", "title": "One of a kind", "text": "Win using only one form."},
	{"id": &"vaccinated", "title": "Shot through", "text": "Make a vaccinated Ali sick with the flu."},
	{"id": &"sepsis", "title": "???", "text": "Find the secret route."},
	{"id": &"speedy", "title": "Fast and furious", "text": "Win a route in under 5 minutes."},
	{"id": &"all_routes", "title": "Every way in", "text": "Win all five routes."},
	{"id": &"defender", "title": "Antibody hero", "text": "Win a defense match."},
	{"id": &"doctors_orders", "title": "Doctor's orders", "text": "Stop the flu without giving antibiotics."},
	{"id": &"resistance", "title": "Survival of the fittest", "text": "Win with the superbug."},
]


static func base_wins(profile: Dictionary) -> Array[String]:
	var won: Array[String] = []
	for route in profile.get("wins", []):
		if BASE_ROUTES.has(String(route)) and not won.has(String(route)):
			won.append(String(route))
	return won


static func is_unlocked(disease_id: StringName, profile: Dictionary) -> bool:
	match disease_id:
		&"tuberculosis":
			return base_wins(profile).size() >= 3
		&"rabies":
			return base_wins(profile).size() >= BASE_ROUTES.size()
		&"superbug":
			return bool(profile.get("antibiotic_bacteria_win", false))
	return false


static func achievement(id: StringName) -> Dictionary:
	for a in ACHIEVEMENTS:
		if a.id == id:
			return a
	return {}


## Called with the finished match's record (already in profile.wins if won).
## Updates the profile and returns the achievements unlocked by this match.
static func check_match(record: Dictionary, profile: Dictionary) -> Array[StringName]:
	var route := String(record.get("route", ""))
	var won := String(record.get("result", "")) == "win" or String(record.get("result", "")) == "sepsis"
	var defense_mode := String(record.get("mode", "attack")) == "defense"
	if won and not defense_mode and BACTERIAL_ROUTES.has(route) and bool(record.get("antibiotic_event", false)):
		profile["antibiotic_bacteria_win"] = true

	var earned: Array[StringName] = []
	if won and not defense_mode:
		if int(record.get("retreats", 0)) == 0:
			earned.append(&"no_retreat")
		var used := 0
		for form in (record.get("throws_by_form", {}) as Dictionary):
			if int(record.throws_by_form[form]) > 0:
				used += 1
		if used == 1:
			earned.append(&"one_form")
		if route == "droplet" and String(record.get("difficulty", "")) == "vaccinated":
			earned.append(&"vaccinated")
		if float(record.get("duration_seconds", 9999.0)) < 300.0:
			earned.append(&"speedy")
		if base_wins(profile).size() >= BASE_ROUTES.size():
			earned.append(&"all_routes")
		if route == "superbug":
			earned.append(&"resistance")
	if String(record.get("result", "")) == "sepsis":
		earned.append(&"sepsis")
	if won and defense_mode:
		earned.append(&"defender")
		var defense: Dictionary = record.get("defense", {})
		if route == "defense_droplet" and int(defense.get("antibiotics_used", 0)) == 0:
			earned.append(&"doctors_orders")

	var have: Array = profile.get("achievements", [])
	var new_ones: Array[StringName] = []
	for id in earned:
		if not have.has(String(id)):
			have.append(String(id))
			new_ones.append(id)
	profile["achievements"] = have
	return new_ones
