class_name HostCell
extends Node2D
## A body cell. Viruses can only multiply inside one (design doc 8.2):
##   HEALTHY    - neutral; a virus unit that reaches it enters it
##   INCUBATING - infected, building new viruses (counts as captured)
##   FACTORY    - infected, releases a new virus unit every few seconds
##   DEAD       - destroyed (only killer T cells can do that), grows back later
## Infected cells are on the red team, so the immune AI can see them,
## but their stats make them immune to everything except killer_t damage.

const GROUP := &"host_cells"

enum CellState { HEALTHY, INCUBATING, FACTORY, DEAD }

@export var healthy_stats: UnitStats
@export var infected_stats: UnitStats
@export var rules: RegionRules

var state: CellState = CellState.HEALTHY
## The form this cell was infected with; new units are the same form.
var virus_stats: UnitStats = null
var region: Region = null

var _timer := 0.0
var _pulse := 0.0
var _flash := 0.0

@onready var combatant: Combatant = $Combatant


func _ready() -> void:
	add_to_group(GROUP)
	combatant.died.connect(_on_died)
	combatant.damaged.connect(func(_i: DamageInfo, _a: float) -> void: _flash = 0.08)
	_pulse = randf() * TAU


func can_be_infected() -> bool:
	return state == CellState.HEALTHY


func is_infected() -> bool:
	return state == CellState.INCUBATING or state == CellState.FACTORY


func infect(virus: UnitStats) -> bool:
	if not can_be_infected():
		return false
	virus_stats = virus
	state = CellState.INCUBATING
	_timer = rules.incubation_time
	combatant.set_stats(infected_stats)
	combatant.team = UnitTags.Team.RED
	EventBus.cell_infected.emit(self, virus.form)
	queue_redraw()
	return true


## Instantly back to healthy (used when the body clears a region).
func heal() -> void:
	state = CellState.HEALTHY
	virus_stats = null
	combatant.team = UnitTags.Team.NEUTRAL
	combatant.set_stats(healthy_stats)
	combatant.revive()
	queue_redraw()


func _process(delta: float) -> void:
	_pulse += delta * 3.0
	if _flash > 0.0:
		_flash -= delta
	match state:
		CellState.INCUBATING:
			_timer -= delta * GameState.red_production_multiplier
			if _timer <= 0.0:
				state = CellState.FACTORY
				_timer = 0.0
		CellState.FACTORY:
			_timer -= delta * GameState.red_production_multiplier
			if _timer <= 0.0:
				_produce()
		CellState.DEAD:
			_timer -= delta
			if _timer <= 0.0:
				heal()
	if state != CellState.HEALTHY or _flash > 0.0:
		queue_redraw()


func _produce() -> void:
	var swarm := get_tree().get_first_node_in_group(SwarmManager.GROUP) as SwarmManager
	if swarm == null:
		return
	var spot := global_position + Vector2.from_angle(randf() * TAU) * (combatant.stats.radius + 6.0)
	if swarm.spawn_unit(virus_stats, spot, false) != null:
		_timer = rules.production_interval * swarm.production_interval_multiplier
	else:
		_timer = 1.0 # unit cap reached: try again soon


func _on_died(info: DamageInfo) -> void:
	state = CellState.DEAD
	_timer = rules.regrow_time
	combatant.team = UnitTags.Team.NEUTRAL
	EventBus.factory_destroyed.emit(self, info.type)
	queue_redraw()


func _draw() -> void:
	var r := healthy_stats.radius
	var body := Color(0.98, 0.62, 0.62)
	var nucleus := Color(0.75, 0.35, 0.45)
	match state:
		CellState.INCUBATING:
			r *= 1.12
			body = Color(0.78, 0.5, 0.85)
			nucleus = Color(0.45, 0.2, 0.6)
		CellState.FACTORY:
			r *= 1.25 + 0.05 * sin(_pulse)
			body = Color(0.62, 0.32, 0.82)
			nucleus = Color(0.35, 0.12, 0.5)
		CellState.DEAD:
			r *= 0.6
			body = Color(0.6, 0.5, 0.5, 0.6)
			nucleus = Color(0.45, 0.38, 0.38, 0.6)
	if _flash > 0.0:
		body = Color.WHITE
	draw_set_transform(Vector2(0, 1), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, r, Color(0, 0, 0, 0.18))
	draw_set_transform(Vector2.ZERO)
	var center := Vector2(0, -r * 0.8)
	draw_circle(center, r, body)
	draw_arc(center, r, 0.0, TAU, 24, body.darkened(0.35), 1.0)
	draw_circle(center + Vector2(r * 0.15, -r * 0.1), r * 0.35, nucleus)
	if state == CellState.FACTORY:
		# Little viruses forming inside.
		for i in 3:
			var a := _pulse * 0.7 + i * TAU / 3.0
			draw_circle(center + Vector2.from_angle(a) * r * 0.55, 1.5, Color(0.95, 0.3, 0.35))
