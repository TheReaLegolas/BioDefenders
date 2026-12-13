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

const STEPS := [
	"WASD: move",
	"Left click: throw a virus at a body cell",
	"Hold right click: whistle your viruses back",
	"Infect enough cells to take the region. The passage opens when you do.",
]


func _ready() -> void:
	_start_pos = commander.global_position
	EventBus.cell_infected.connect(func(_c: Node, _f: StringName) -> void: _infections += 1)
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
			if _infections >= 1:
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
