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
			var stats := swarm.slot_for_form(upgrade.form)
			var changed := swarm.add_mutation(upgrade.form)
			if stats and stats.is_structure:
				EventBus.radio.emit("%s unlocked: press E where bacteria settle" % upgrade.display_name)
			elif changed > 0:
				EventBus.radio.emit("%d of your followers became %s!" % [changed, stats.display_name])
			else:
				EventBus.radio.emit("New %s will be born from now on" % upgrade.display_name)
		MutationUpgrade.Kind.FASTER_REPLICATION:
			swarm.production_interval_multiplier *= upgrade.value
			EventBus.radio.emit("New units now come %d%% faster" % roundi((1.0 / upgrade.value - 1.0) * 100.0))
		MutationUpgrade.Kind.TOUGHER_FORM:
			var stats := swarm.slot_for_form(upgrade.form)
			if stats:
				stats.max_hp *= upgrade.value
				# The ones already alive get tougher too, not just the newborn.
				for unit in swarm.units:
					if unit.stats == stats:
						unit.combatant.hp *= upgrade.value
				EventBus.radio.emit("%s are now %d%% tougher" % [stats.display_name, roundi((upgrade.value - 1.0) * 100.0)])
	EventBus.upgrade_bought.emit(upgrade.id)
	return true
