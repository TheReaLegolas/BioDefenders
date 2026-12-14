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
enum Look { BODY_CELL, LIVER_CELL, RED_BLOOD_CELL }

@export var healthy_stats: UnitStats
@export var infected_stats: UnitStats
@export var rules: RegionRules
## Which pathogens can enter: only forms whose UnitStats.cell_tissue matches ("" = ordinary cells).
@export var tissue: StringName = &""
@export var look: Look = Look.BODY_CELL
## Seconds before an infected cell starts releasing (0 = use the region rules' incubation_time).
@export var incubation_override: float = 0.0
## Seconds before a destroyed cell is replaced (0 = use the region rules' regrow_time).
@export var regrow_override: float = 0.0

## True while this cell is a burst-open shell the parasite has already used.
var burst_open: bool = false

var state: CellState = CellState.HEALTHY
## The form this cell was infected with; new units are the same form.
var virus_stats: UnitStats = null
var _alert_left := 0.0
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
	return state == CellState.HEALTHY and _alert_left <= 0.0


## Interferon: warned by an infected neighbor, this cell resists infection for a while.
func is_alerted() -> bool:
	return _alert_left > 0.0


func alert(seconds: float) -> void:
	if state == CellState.HEALTHY:
		_alert_left = maxf(_alert_left, seconds)
		queue_redraw()


## A newly infected cell releases interferon: healthy cells nearby are warned (design: flu).
func _warn_neighbors(swarm: SwarmManager) -> void:
	if rules.alert_radius <= 0.0 or (swarm and swarm.blocks_alerts):
		return
	EventBus.card_requested.emit(&"interferon")
	var radius_sq := rules.alert_radius * rules.alert_radius
	for node in get_tree().get_nodes_in_group(GROUP):
		var cell := node as HostCell
		if cell != self and cell.global_position.distance_squared_to(global_position) <= radius_sq:
			cell.alert(rules.alert_time)


## Can this pathogen form infect this cell right now?
func accepts(stats: UnitStats) -> bool:
	return can_be_infected() and stats.can_infect_cells() and stats.cell_tissue == tissue


func is_infected() -> bool:
	return state == CellState.INCUBATING or state == CellState.FACTORY


## Counts toward the pathogen's control: infected, or already burst open by it.
func is_taken() -> bool:
	return is_infected() or (state == CellState.DEAD and burst_open)


func infect(virus: UnitStats) -> bool:
	if not can_be_infected():
		return false
	virus_stats = virus
	state = CellState.INCUBATING
	_timer = incubation_override if incubation_override > 0.0 else rules.incubation_time
	var swarm := get_tree().get_first_node_in_group(SwarmManager.GROUP) as SwarmManager
	if swarm:
		_timer *= swarm.production_interval_multiplier # faster copying / faster cycle upgrades
	combatant.set_stats(infected_stats)
	combatant.team = UnitTags.Team.RED
	_warn_neighbors(swarm)
	EventBus.cell_infected.emit(self, virus.form)
	queue_redraw()
	return true


## Instantly back to healthy (used when the body clears a region).
func heal() -> void:
	state = CellState.HEALTHY
	burst_open = false
	virus_stats = null
	combatant.team = UnitTags.Team.NEUTRAL
	combatant.set_stats(healthy_stats)
	combatant.revive()
	queue_redraw()


func _process(delta: float) -> void:
	_pulse += delta * 3.0
	if _alert_left > 0.0:
		_alert_left -= delta
		if _alert_left <= 0.0:
			queue_redraw()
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
	var offspring := virus_stats.produces if virus_stats.produces else virus_stats
	if virus_stats.burst_count > 0:
		_burst(swarm, offspring)
		return
	var spot := global_position + Vector2.from_angle(randf() * TAU) * (combatant.stats.radius + 6.0)
	if swarm.spawn_unit(swarm.offspring_form(offspring), spot, false) != null:
		_timer = rules.production_interval * swarm.production_interval_multiplier
	else:
		_timer = 1.0 # unit cap reached: try again soon


## The cell bursts open and releases a whole batch at once (malaria: liver cells and
## red blood cells rupture). The cell is destroyed; the body replaces it later.
func _burst(swarm: SwarmManager, offspring: UnitStats) -> void:
	if not swarm.is_unlocked(offspring):
		swarm.unlock_form(offspring.form)
	for i in virus_stats.burst_count:
		var spot := global_position + Vector2.from_angle(TAU * i / virus_stats.burst_count) * (combatant.stats.radius + 8.0)
		swarm.spawn_unit(offspring, spot, false)
	EventBus.cell_burst.emit(self, offspring.form)
	state = CellState.DEAD
	burst_open = true
	_timer = regrow_override if regrow_override > 0.0 else rules.regrow_time
	combatant.team = UnitTags.Team.NEUTRAL
	combatant.set_stats(healthy_stats)
	queue_redraw()


func _on_died(info: DamageInfo) -> void:
	state = CellState.DEAD
	_timer = rules.regrow_time
	combatant.team = UnitTags.Team.NEUTRAL
	EventBus.factory_destroyed.emit(self, info.type)
	queue_redraw()


func _draw() -> void:
	var r := healthy_stats.radius
	var body := Color(0.98, 0.66, 0.64)
	var nucleus := Color(0.72, 0.36, 0.48)
	if look == Look.LIVER_CELL:
		body = Color(0.82, 0.5, 0.38)
		nucleus = Color(0.55, 0.28, 0.25)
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
	Art.shadow(self, Vector2.ZERO, r, 0.18)
	var center := Vector2(0, -r * 0.8)
	if _alert_left > 0.0 and state == CellState.HEALTHY:
		# Warned by interferon: a pale blue ring.
		draw_arc(center, r * 1.45, 0.0, TAU, 20, Color(0.55, 0.8, 1.0, 0.8), 2.0)
	if look == Look.RED_BLOOD_CELL:
		var rbc := Color(0.86, 0.2, 0.22)
		match state:
			CellState.INCUBATING, CellState.FACTORY:
				rbc = Color(0.7, 0.3, 0.55)
			CellState.DEAD:
				rbc = Color(0.6, 0.45, 0.45, 0.5)
		if _flash > 0.0:
			rbc = Color.WHITE
		Art.red_blood_cell(self, center, r, rbc, is_infected())
		return
	if state == CellState.DEAD:
		# A shriveled husk.
		for i in 4:
			draw_circle(center + Vector2.from_angle(i * 1.6) * r * 0.5, r * 0.4, body)
		return
	Art.body_cell(self, center, r, body, nucleus, look == Look.LIVER_CELL, _pulse, state == CellState.FACTORY)
