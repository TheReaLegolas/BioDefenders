class_name DamageInfo
extends RefCounted
## SHARED CONTRACT #1 - one attack. Build it with DamageInfo.create(), pass it to Damage.apply().

var amount: float = 0.0
var type: StringName = DamageType.PHYSICAL
## Who attacked. May be freed later: check is_instance_valid(source) before using it.
var source: Node = null
## Team of the attacker at the moment of the attack (-1 = no team, e.g. fever).
var source_team: int = -1

## ANTIBODY only: the antigen this antibody was made against (see UnitStats.antigen).
## Full damage if the target's antigen matches, otherwise amount * mismatch_multiplier.
## (Antibodies are specific: antibodies made against &"normal" barely touch &"mutant".)
var target_form: StringName = &""
var mismatch_multiplier: float = 0.2


static func create(p_amount: float, p_type: StringName, p_source: Node = null) -> DamageInfo:
	var info := DamageInfo.new()
	info.amount = p_amount
	info.type = p_type
	info.source = p_source
	var source_combatant := Combatant.of(p_source)
	if source_combatant:
		info.source_team = source_combatant.team
	return info


## Convenience for antibody attacks.
static func antibody(p_amount: float, against_antigen: StringName, p_source: Node = null) -> DamageInfo:
	var info := create(p_amount, DamageType.ANTIBODY, p_source)
	info.target_form = against_antigen
	return info
