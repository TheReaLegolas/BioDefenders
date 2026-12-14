class_name Shelter
## Areas that protect units of their own team from some damage types. A settled biofilm is one:
## bacteria inside its slime are hard for phagocytes and antibiotics to reach (design doc 8.5).
## A shelter is any Node2D in GROUP with `team`, `shelter_radius` and `shelter_multiplier`.

const GROUP := &"shelter"
## Damage types a biofilm slows down (the biofilm card: immune cells and antibiotics).
const BLOCKED: Array[StringName] = [DamageType.PHAGOCYTOSIS, DamageType.ANTIBIOTIC]


## Damage multiplier for `combatant` from shelters around it (1.0 = unprotected).
static func multiplier(combatant: Combatant, type: StringName) -> float:
	if not BLOCKED.has(type) or combatant.body == null or not combatant.is_inside_tree():
		return 1.0
	var best := 1.0
	var at := combatant.body.global_position
	for node in combatant.get_tree().get_nodes_in_group(GROUP):
		if node == combatant.body or node.team != combatant.team:
			continue
		var radius: float = node.shelter_radius
		if at.distance_squared_to(node.global_position) <= radius * radius:
			best = minf(best, node.shelter_multiplier)
	return best
