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
	return why_not(upgrade) == ""


## "" when the upgrade can be bought now, otherwise a short reason for the Tab menu.
func why_not(upgrade: MutationUpgrade) -> String:
	if is_bought(upgrade):
		return "Already have it"
	for id in upgrade.requires:
		if not bought.has(id):
			return "Needs " + _name_of(id)
	for id in upgrade.excludes:
		if bought.has(id):
			return "Can't with " + _name_of(id)
	if GameState.mutation_points < upgrade.cost:
		return "Not enough points"
	return ""


func _name_of(id: StringName) -> String:
	for upgrade in upgrades:
		if upgrade.id == id:
			return upgrade.display_name
	return String(id)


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
		MutationUpgrade.Kind.MOVE_SPEED:
			for stats in swarm.config.form_slots:
				stats.move_speed *= upgrade.value
			EventBus.radio.emit("Your army moves %d%% faster" % roundi((upgrade.value - 1.0) * 100.0))
		MutationUpgrade.Kind.RESIST:
			for stats in swarm.config.form_slots:
				stats.resistances[upgrade.form] = float(stats.resistances.get(upgrade.form, 1.0)) * upgrade.value
			EventBus.radio.emit("%s hurts you %d%% less" % [String(upgrade.form).capitalize(), roundi((1.0 - upgrade.value) * 100.0)])
		MutationUpgrade.Kind.BLOCK_ALERT:
			swarm.blocks_alerts = true
			EventBus.radio.emit("Infected cells can't warn their neighbors now")
		MutationUpgrade.Kind.MUCUS_GRIP:
			swarm.mucus_multiplier *= upgrade.value
			EventBus.radio.emit("Mucus holds you back %d%% less" % roundi((1.0 - upgrade.value) * 100.0))
	EventBus.upgrade_bought.emit(upgrade.id)
	return true
