class_name Damage
## SHARED CONTRACT #1 - the ONE damage function. Every attack in the game goes through here:
##     Damage.apply(target, DamageInfo.create(3.0, DamageType.PHYSICAL, self))
## `target` can be the Combatant itself or the node that owns it.
## Returns the damage actually dealt (0 if the target is immune, dead or has no Combatant).
## The rules for immunity, resistance and antibody specificity live in Combatant.take_damage().


static func apply(target: Node, info: DamageInfo) -> float:
	var combatant := Combatant.of(target)
	if combatant == null:
		push_warning("Damage.apply: %s has no Combatant" % [target])
		return 0.0
	return combatant.take_damage(info)
