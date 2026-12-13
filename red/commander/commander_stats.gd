class_name CommanderStats
extends UnitStats
## Commander numbers (contract #5). Extends UnitStats, so the commander is a normal Combatant too.

@export_group("Melee (Q)")
@export var melee_damage: float = 6.0
@export var melee_range: float = 22.0
## Width of the spear swing, centered on the aim direction.
@export var melee_arc_degrees: float = 100.0
@export var melee_cooldown: float = 0.35
