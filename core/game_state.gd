extends Node
## Autoloaded as "GameState": session info and match-wide values everyone reads.
## Session values survive between matches; match values are reset by start_match().

# --- Session --------------------------------------------------------------------
var participant_code: String = ""
var match_number: int = 0

# --- Chosen before the match ----------------------------------------------------
var route_id: StringName = &"droplet"
## "Ali got his flu shot this year": antibodies ready from the start.
var vaccinated: bool = false
## &"attack" (you are the pathogen) or &"defense" (you are the immune system, design doc 14).
var mode: StringName = &"attack"

# --- Live match values ------------------------------------------------------------
var in_match: bool = false
var match_time: float = 0.0
var day: int = 1
## Multipliers on red units, changed by fever etc. (1.0 = normal).
var red_speed_multiplier: float = 1.0
var red_production_multiplier: float = 1.0
var mutation_points: int = 0


func start_match(p_route: StringName, p_vaccinated: bool) -> void:
	route_id = p_route
	vaccinated = p_vaccinated
	match_number += 1
	in_match = true
	match_time = 0.0
	day = 1
	red_speed_multiplier = 1.0
	red_production_multiplier = 1.0
	mutation_points = 0
	EventBus.match_started.emit(route_id, vaccinated)


func end_match(result: StringName, reason_id: StringName) -> void:
	if not in_match:
		return
	in_match = false
	EventBus.match_ended.emit(result, reason_id)


func add_mutation_points(amount: int) -> void:
	mutation_points = maxi(mutation_points + amount, 0)
	EventBus.mutation_points_changed.emit(mutation_points)


func _process(delta: float) -> void:
	if in_match and not get_tree().paused:
		match_time += delta
