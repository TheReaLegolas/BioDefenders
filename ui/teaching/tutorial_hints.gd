extends Node
## The first region is a hidden tutorial (design doc 12): controls are revealed one at a time,
## each hint disappears when the player has done it. Hints explain controls only, never biology
## (biology is taught by the rules and the cards). Nothing pauses.

@export var hud: GameHUD
@export var commander: Commander

var _step := 0
var _start_pos := Vector2.ZERO
var _infections := 0
var _tab_hint_done := false
var _spear_hint_done := false
var _hint_timer := 0.0

const VIRUS_STEPS: Array[String] = [
	"WASD: move",
	"Left click: throw a virus at a body cell",
	"Hold right click: whistle your viruses back",
	"Infect enough cells to take the region. The passage opens when you do.",
]
## Routes whose first region is crossed, not captured (mouth, hand, skin).
const CROSSING_STEPS: Array[String] = [
	"WASD: move",
	"Left click: throw toward the marked exit",
	"Hold right click: whistle your army back",
	"Get enough of your army into the marked exit to move on.",
]
const BACTERIA_STEPS: Array[String] = [
	"WASD: move",
	"Left click: throw bacteria",
	"Hold right click: whistle your bacteria back",
	"Let bacteria settle and divide here to take the region.",
]

var STEPS: Array[String] = VIRUS_STEPS
var _throws := 0
var _special_hint_done := false


func _ready() -> void:
	_start_pos = commander.global_position
	var route := get_tree().get_first_node_in_group(Route.GROUP) as Route
	if route and route.regions[0].control_mode == Region.ControlMode.TRANSIT:
		STEPS = CROSSING_STEPS
	elif route and Routes.get_route(route.route_id).get("microbe_type", "virus") == "bacteria":
		STEPS = BACTERIA_STEPS
	EventBus.cell_infected.connect(func(_c: Node, _f: StringName) -> void: _infections += 1)
	EventBus.unit_thrown.connect(func(_u: Node, _f: StringName) -> void: _throws += 1)
	EventBus.form_unlocked.connect(func(form: StringName) -> void:
		if form == &"biofilm" and not _special_hint_done:
			_special_hint_done = true
			_timed_hint("E: build a biofilm (uses 3 followers)", 6.0))
	EventBus.region_captured.connect(func(_id: StringName) -> void:
		if _step == 3:
			_advance())
	EventBus.mutation_points_changed.connect(_on_points)
	if DataLogger.matches_played() > 1:
		_step = STEPS.size() # played before: no tutorial
	else:
		hud.show_hint.call_deferred(STEPS[0])


func _process(delta: float) -> void:
	if _hint_timer > 0.0:
		_hint_timer -= delta
		if _hint_timer <= 0.0:
			hud.show_hint("")
	match _step:
		0:
			if commander.global_position.distance_to(_start_pos) > 80.0:
				_advance()
		1:
			if _infections >= 1 or (STEPS != VIRUS_STEPS and _throws >= 3):
				_advance()
		2:
			if Input.is_action_pressed("whistle"):
				_advance()
	if not _spear_hint_done and _step >= STEPS.size() - 1:
		for unit in get_tree().get_nodes_in_group(ImmuneUnit.GROUP):
			if (unit as Node2D).global_position.distance_to(commander.global_position) < 90.0:
				_spear_hint_done = true
				_timed_hint("Q: spear attack", 5.0)
				break
	if not _tab_hint_done and Input.is_action_just_pressed("region_map"):
		_tab_hint_done = true


func _advance() -> void:
	_step += 1
	if _step < STEPS.size():
		hud.show_hint(STEPS[_step])
	else:
		hud.show_hint("")


func _timed_hint(text: String, seconds: float) -> void:
	if _step < STEPS.size() and _hint_timer <= 0.0 and _step != STEPS.size() - 1:
		return # don't interrupt an unfinished control hint
	hud.show_hint(text)
	_hint_timer = seconds


func _on_points(points: int) -> void:
	if not _tab_hint_done and points >= 3:
		_tab_hint_done = true
		_timed_hint("Tab: body map and mutations", 6.0)
