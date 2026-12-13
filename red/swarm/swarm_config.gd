class_name SwarmConfig
extends Resource
## Pikmin-system numbers (contract #5).

## Forms selectable with keys 1-4, in order.
@export var form_slots: Array[UnitStats] = []
## Test maps only: every form is unlocked from the start.
@export var unlock_all_forms: bool = false
## Hard cap on living units, for performance on school computers.
@export var max_units: int = 100
## The army the match starts with: how many of each form slot (same order as form_slots).
@export var starting_units: PackedInt32Array = PackedInt32Array()

@export_group("Follow")
## How far behind the commander the swarm's center sits.
@export var follow_distance: float = 30.0
## Spacing of the spiral formation.
@export var slot_spacing: float = 7.0
## A follower farther than this from its slot runs faster to catch up.
@export var catch_up_distance: float = 80.0
@export var catch_up_multiplier: float = 1.6
## An idle unit this close to the commander rejoins the swarm.
@export var rejoin_radius: float = 18.0

@export_group("Throw")
@export var throw_range: float = 180.0
## Flight time of a throw at full range (shorter throws are quicker).
@export var throw_flight_time: float = 0.45
@export var throw_min_flight_time: float = 0.2
@export var throw_arc_height: float = 36.0
@export var throw_cooldown: float = 0.12

@export_group("Whistle")
@export var whistle_min_radius: float = 12.0
@export var whistle_max_radius: float = 140.0
## Seconds of holding to reach the max radius.
@export var whistle_grow_time: float = 0.8

@export_group("In the field")
@export var target_search_radius: float = 120.0
@export var target_search_interval: float = 0.25
