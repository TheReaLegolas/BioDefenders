class_name CommanderStats
extends UnitStats
## Commander numbers (contract #5). Extends UnitStats, so the commander is a normal Combatant too.

@export_group("Melee (Q)")
@export var melee_damage: float = 6.0
@export var melee_range: float = 22.0
## Width of the spear swing, centered on the aim direction.
@export var melee_arc_degrees: float = 100.0
@export var melee_cooldown: float = 0.35

@export_group("Special (E)")
enum Special {
	NONE,          ## No ability (yet) for this microbe
	BUILD_BIOFILM, ## Bacteria: a few followers merge into a biofilm where the commander stands
	GIVE_ANTIBIOTIC, ## Defense mode: the doctor gives antibiotics (works on bacteria only)
}
@export var special: Special = Special.NONE
@export var special_cooldown: float = 25.0
## Followers used up by the ability.
@export var special_unit_cost: int = 3
## What the ability creates (e.g. the biofilm form).
@export var special_form: UnitStats
