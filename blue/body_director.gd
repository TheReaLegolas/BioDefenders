class_name BodyDirector
extends Node
## The body's side of the match: day counter, immune reinforcements and counterattack waves,
## adaptive immunity after a few days, fever and cough.
## Reinforcements enter at a region's Spawns markers (blood vessels).

@export var config: BodyConfig
@export var unit_scene: PackedScene
@export var route: Route
@export var swarm: SwarmManager
## Immune units are added here (the Y-sorted entities layer).
@export var unit_parent: Node2D

var units: Array[ImmuneUnit] = []
var adaptive_started := false
var fever_active := false

var _elapsed := 0.0
var _wave_timer := 0.0
var _fever_timer := 0.0
var _cough_timers: Dictionary[StringName, float] = {}
var antibiotic_active := false
var _antibiotic_given := false
var _antibiotic_time := 0.0
var _antibiotic_tick := 0.0


func _ready() -> void:
	_wave_timer = config.first_wave_delay
	_fever_timer = 0.0
	for region in route.regions:
		for i in region.resident_macrophages:
			_spawn(config.macrophage, region)
		for i in region.good_bacteria:
			_spawn(config.good_bacteria, region, _random_point(region))
		if GameState.vaccinated:
			if region.outside_body or region.immune_privileged:
				continue
			for i in config.vaccinated_b_cells_per_region:
				var b := _spawn(config.b_cell, region)
				if b:
					b.antibody_antigen = config.vaccine_antigen
		_cough_timers[region.region_id] = randf_range(config.cough_min_interval, config.cough_max_interval)


func _physics_process(delta: float) -> void:
	if not GameState.in_match:
		return
	_elapsed += delta
	var day := 1 + int(_elapsed / config.day_length)
	if day != GameState.day:
		GameState.day = day
		EventBus.day_changed.emit(day)
		if not adaptive_started and day >= mini(config.killer_t_day, config.b_cell_day):
			adaptive_started = true
			EventBus.adaptive_immunity_started.emit()

	_wave_timer -= delta
	if _wave_timer <= 0.0:
		_wave_timer = config.wave_interval
		_send_waves()

	_update_fever(delta)
	_update_coughs(delta)
	_update_antibiotic(delta)


# --- Waves ----------------------------------------------------------------------

func _send_waves() -> void:
	for region in route.regions:
		if region.outside_body or region.immune_privileged:
			continue
		var presence := red_presence(region)
		if presence.units == 0 and presence.cells == 0:
			continue
		var weight := 1.0
		if region.state == Region.State.CAPTURED:
			weight = config.counterattack_strength
		var size: float = (config.wave_base_size + config.wave_size_per_day * (GameState.day - 1)
			+ config.wave_size_per_infected_cell * presence.cells) * weight
		var count := int(round(size))
		for i in count:
			var stats := config.macrophage if randf() < config.macrophage_share else config.neutrophil
			_spawn(stats, region)
		var day := GameState.day
		if day >= config.killer_t_day and presence.cells > 0:
			for i in ceili(presence.cells * 0.3 * weight):
				_spawn(config.killer_t, region)
		if day >= config.helper_t_day and count >= 3:
			_spawn(config.helper_t, region)
		if day >= config.b_cell_day and presence.units > 0:
			for i in 1 + int(presence.units / 25):
				var b := _spawn(config.b_cell, region)
				if b:
					b.antibody_antigen = most_common_antigen()


## How much of the pathogen is in a region: free units and infected cells.
func red_presence(region: Region) -> Dictionary:
	var unit_count := 0
	for unit in swarm.units:
		if region.contains(unit.global_position):
			unit_count += 1
	if region.contains(swarm.commander.global_position):
		unit_count += 1
	var cells := 0 if region.silent_infection else region.infected_count()
	return {"units": unit_count, "cells": cells}


## Antibodies are made against the antigen the body meets most (design doc 9.3).
func most_common_antigen() -> StringName:
	var counts: Dictionary[StringName, int] = {}
	for unit in swarm.units:
		var antigen := unit.combatant.antigen
		counts[antigen] = counts.get(antigen, 0) + 1
	var best: StringName = config.vaccine_antigen
	var best_count := -1
	for antigen in counts:
		if counts[antigen] > best_count:
			best = antigen
			best_count = counts[antigen]
	return best


func _random_point(region: Region) -> Vector2:
	return region.random_point(40.0)


func _spawn(stats: ImmuneStats, region: Region, at: Vector2 = Vector2.INF) -> ImmuneUnit:
	if stats == null or units.size() >= config.max_units:
		return null
	if at == Vector2.INF:
		var points := region.spawn_points()
		at = points[randi() % points.size()] + Vector2(randf_range(-8, 8), randf_range(-8, 8))
	var unit: ImmuneUnit = unit_scene.instantiate()
	unit.setup(stats, at, region)
	unit.position = at
	unit_parent.add_child(unit)
	units.append(unit)
	unit.removed.connect(_on_unit_removed)
	EventBus.immune_unit_spawned.emit(unit, stats.form)
	return unit


func _on_unit_removed(unit: ImmuneUnit) -> void:
	units.erase(unit)


# --- Fever ----------------------------------------------------------------------

func _update_fever(delta: float) -> void:
	if GameState.day < config.fever_day:
		return
	_fever_timer -= delta
	if _fever_timer > 0.0:
		return
	fever_active = not fever_active
	if fever_active:
		_fever_timer = config.fever_duration
		GameState.red_speed_multiplier = config.fever_speed_multiplier
		GameState.red_production_multiplier = config.fever_production_multiplier
		EventBus.fever_started.emit()
	else:
		_fever_timer = config.fever_gap
		GameState.red_speed_multiplier = 1.0
		GameState.red_production_multiplier = 1.0
		EventBus.fever_ended.emit()


# --- Antibiotic -----------------------------------------------------------------

## Antibiotics only work on bacteria (design doc 9.5). They hit every bacterium:
## the pathogen and the good gut bacteria alike. Viruses are immune, so nothing happens to them.
func _update_antibiotic(delta: float) -> void:
	if config.antibiotic_day <= 0:
		return
	if not _antibiotic_given and GameState.day >= config.antibiotic_day:
		give_antibiotic()
	if not antibiotic_active:
		return
	_antibiotic_time -= delta
	if _antibiotic_time <= 0.0:
		antibiotic_active = false
		return
	_antibiotic_tick -= delta
	if _antibiotic_tick > 0.0:
		return
	_antibiotic_tick = 1.0
	for node in get_tree().get_nodes_in_group(Combatant.GROUP):
		var c := node as Combatant
		if c.is_alive and c.microbe_type == UnitTags.MicrobeType.BACTERIA:
			Damage.apply(c, DamageInfo.create(config.antibiotic_damage_per_second, DamageType.ANTIBIOTIC))


func give_antibiotic() -> void:
	_antibiotic_given = true
	antibiotic_active = true
	_antibiotic_time = config.antibiotic_duration
	EventBus.antibiotic_given.emit()


# --- Cough ----------------------------------------------------------------------

func _update_coughs(delta: float) -> void:
	for region in route.regions:
		if not region.is_airway:
			continue
		_cough_timers[region.region_id] -= delta
		if _cough_timers[region.region_id] > 0.0:
			continue
		_cough_timers[region.region_id] = cough_interval(_airway_infected()) * randf_range(0.85, 1.15)
		cough(region)


## Seconds to the next cough: an irritated airway (many infected cells) coughs more often.
func cough_interval(infected_airway_cells: int) -> float:
	return lerpf(config.cough_max_interval, config.cough_min_interval, clampf(infected_airway_cells / 20.0, 0.0, 1.0))


func _airway_infected() -> int:
	var n := 0
	for region in route.regions:
		if region.is_airway:
			n += region.infected_count()
	return n


## Throws a share of the free pathogens in the region out of the body.
func cough(region: Region) -> int:
	var free_units: Array[Unit] = []
	for unit in swarm.units:
		if region.contains(unit.global_position):
			free_units.append(unit)
	if free_units.is_empty():
		return 0
	free_units.shuffle()
	var count := ceili(free_units.size() * config.cough_eject_share)
	for i in count:
		swarm.consume_unit(free_units[i])
	EventBus.cough.emit(region.region_id)
	EventBus.screen_shake.emit(6.0)
	return count
