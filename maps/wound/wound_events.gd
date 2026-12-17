extends Node2D
## Wound route events (design doc 10.4 and 11):
##   Clotting - the cut (the Skin region's exit) slowly closes: platelets and fibrin seal it.
##              If it closes before enough bacteria got through, the infection is over.
##   Sepsis   - a blood vessel runs through the subcutaneous tissue. Bacteria thrown into it
##              enter the bloodstream; enough of them = sepsis, the secret fast finish.
##              No written hint; the vessel only pulses faintly (team-approved hint).

@export var skin_index: int = 0
## Seconds until the cut is fully sealed.
@export var clot_time: float = 110.0
@export var vessel_region_index: int = 1
## The vessel, in that region's coordinates.
@export var vessel_rect: Rect2 = Rect2(560, 0, 44, 720)
## Bacteria that must enter the blood for sepsis.
@export var sepsis_units: int = 8

var skin: Region
var vessel_region: Region
var bacteria_in_blood: int = 0
var _clot_elapsed := 0.0
var _full_exit: Rect2
var _clot_warned := false
var _flow := 0.0


func _ready() -> void:
	z_index = -4
	_setup.call_deferred()


## Deferred: this node is ready before its parent Route has collected its regions.
func _setup() -> void:
	var route := get_tree().get_first_node_in_group(Route.GROUP) as Route
	skin = route.regions[skin_index]
	vessel_region = route.regions[vessel_region_index]
	_full_exit = skin.exit_rect


func vessel_global_rect() -> Rect2:
	return Rect2(vessel_region.global_position + vessel_rect.position, vessel_rect.size)


func _physics_process(delta: float) -> void:
	if skin == null:
		return
	_flow += delta
	queue_redraw()
	if not GameState.in_match:
		return
	_update_clot(delta)
	_update_vessel()


func _update_clot(delta: float) -> void:
	if skin.state == Region.State.CAPTURED:
		return
	_clot_elapsed += delta
	var open := clampf(1.0 - _clot_elapsed / clot_time, 0.0, 1.0)
	var h := _full_exit.size.y * open
	skin.exit_rect = Rect2(_full_exit.position.x, _full_exit.get_center().y - h * 0.5, _full_exit.size.x, h)
	skin.redraw_floor()
	if not _clot_warned and open <= 0.5:
		_clot_warned = true
		EventBus.news.emit(Texts.get_text("news.clotting"))
		EventBus.radio.emit(Texts.get_text("radio.clotting"))
		EventBus.card_requested.emit(&"clotting")
	if open <= 0.0:
		var match_controller := get_tree().get_first_node_in_group(MatchController.GROUP) as MatchController
		if match_controller:
			match_controller.end_with(&"loss", &"clotting")


func _update_vessel() -> void:
	var swarm := get_tree().get_first_node_in_group(SwarmManager.GROUP) as SwarmManager
	var rect := vessel_global_rect()
	for unit in swarm.units.duplicate():
		if unit.state == Unit.State.THROWN or unit.state == Unit.State.FOLLOW:
			continue
		if rect.has_point(unit.global_position):
			# Swept away by the blood flow.
			swarm.consume_unit(unit)
			bacteria_in_blood += 1
	if bacteria_in_blood >= sepsis_units:
		var match_controller := get_tree().get_first_node_in_group(MatchController.GROUP) as MatchController
		if match_controller:
			match_controller.end_with(&"sepsis", &"sepsis")


func _draw() -> void:
	if skin == null:
		return
	# Plain blood vessel: part of the tissue, nothing marks it as special.
	var rect := vessel_global_rect()
	# A faint heartbeat pulse, about 70 beats a minute.
	var beat := pow(maxf(sin(_flow * TAU * 70.0 / 60.0), 0.0), 8.0)
	draw_rect(rect, Color(0.62, 0.12, 0.16, 0.55 + 0.12 * beat))
	draw_line(rect.position, Vector2(rect.position.x, rect.end.y), Color(0.45, 0.08, 0.1, 0.8), 2.0)
	draw_line(Vector2(rect.end.x, rect.position.y), rect.end, Color(0.45, 0.08, 0.1, 0.8), 2.0)
	var y := fmod(_flow * 60.0, 24.0)
	while y < rect.size.y:
		draw_circle(Vector2(rect.get_center().x + 6.0 * sin(y * 0.1), rect.position.y + y), 3.0, Color(0.8, 0.2, 0.22, 0.7))
		y += 24.0
