class_name MutationShop
extends Node
## Spends GameState.mutation_points on MutationUpgrades for the swarm. The HUD calls buy().

const GROUP := &"mutation_shop"

@export var swarm: SwarmManager
@export var upgrades: Array[MutationUpgrade] = []

var bought: Array[StringName] = []


func _ready() -> void:
	add_to_group(GROUP)


func is_bought(upgrade: MutationUpgrade) -> bool:
	return bought.has(upgrade.id)


func can_buy(upgrade: MutationUpgrade) -> bool:
	return not is_bought(upgrade) and GameState.mutation_points >= upgrade.cost


func buy(upgrade: MutationUpgrade) -> bool:
	if not can_buy(upgrade):
		return false
	GameState.add_mutation_points(-upgrade.cost)
	bought.append(upgrade.id)
	match upgrade.kind:
		MutationUpgrade.Kind.UNLOCK_FORM:
			swarm.unlock_form(upgrade.form)
		MutationUpgrade.Kind.FASTER_REPLICATION:
			swarm.production_interval_multiplier *= upgrade.value
		MutationUpgrade.Kind.TOUGHER_FORM:
			var stats := swarm.slot_for_form(upgrade.form)
			if stats:
				stats.max_hp *= upgrade.value
	EventBus.upgrade_bought.emit(upgrade.id)
	return true
