class_name Combatant
extends Node
## SHARED CONTRACTS #1 + #2 - tags and health for anything that can be hurt.
## Add it as a child node named "Combatant" of the unit / commander / cell.
## Its parent is the "body": the Node2D that has the position.
##
## Teams are scene-tree groups: every Combatant is in &"combatants" and in its team group
## (UnitTags.team_group), so finding enemies is a group lookup, not a scan of every node.

signal damaged(info: DamageInfo, amount_dealt: float)
## The hit did nothing (immunity, or multiplier 0). Useful for juice and the news ticker,
## e.g. "Doctor prescribed antibiotics... but you're a virus."
signal damage_ignored(info: DamageInfo)
## Swallowed by a phagocyte but still alive inside it (tuberculosis).
signal swallowed(info: DamageInfo)
signal died(info: DamageInfo)
signal revived
signal team_changed(old_team: UnitTags.Team, new_team: UnitTags.Team)

const NODE_NAME := &"Combatant"
const GROUP := &"combatants"

@export var stats: UnitStats
@export var team: UnitTags.Team = UnitTags.Team.RED:
	set = set_team

var hp: float = 0.0
## Type of the last damage taken (used for defeat lines and logging).
var last_damage_type: StringName = &""
var is_alive: bool = true

var form: StringName:
	get:
		return stats.form if stats else &""
var antigen: StringName:
	get:
		return stats.get_antigen() if stats else &""
var microbe_type: UnitTags.MicrobeType:
	get:
		return stats.microbe_type if stats else UnitTags.MicrobeType.HOST_CELL
var body: Node2D:
	get:
		return get_parent() as Node2D


func _ready() -> void:
	assert(stats != null, "%s: Combatant needs a UnitStats resource" % get_path())
	hp = stats.max_hp
	add_to_group(GROUP)
	add_to_group(UnitTags.team_group(team))


## Find the Combatant of a node (or the node itself if it is one). Null if none.
static func of(node: Node) -> Combatant:
	if node == null or not is_instance_valid(node):
		return null
	if node is Combatant:
		return node
	return node.get_node_or_null(NodePath(NODE_NAME)) as Combatant


## All living combatants that `team` attacks.
static func find_hostiles(tree: SceneTree, team: UnitTags.Team) -> Array[Combatant]:
	var result: Array[Combatant] = []
	for enemy_team in UnitTags.hostile_teams(team):
		for node in tree.get_nodes_in_group(UnitTags.team_group(enemy_team)):
			var c := node as Combatant
			if c and c.is_alive:
				result.append(c)
	return result


func set_team(value: UnitTags.Team) -> void:
	var old := team
	team = value
	if is_inside_tree() and old != value:
		remove_from_group(UnitTags.team_group(old))
		add_to_group(UnitTags.team_group(value))
		team_changed.emit(old, value)


## Would damage of this type do anything to us? (AI uses it to skip pointless targets.)
func can_be_hurt_by(type: StringName) -> bool:
	return is_alive and not stats.immunities.has(type) and float(stats.resistances.get(type, 1.0)) > 0.0


## Swap stats (e.g. a healthy cell becoming an infected one). Keeps the hp ratio.
func set_stats(new_stats: UnitStats) -> void:
	var ratio := hp / stats.max_hp if stats and stats.max_hp > 0.0 else 1.0
	stats = new_stats
	hp = new_stats.max_hp * ratio


## Use Damage.apply() from gameplay code; this is where the rules are.
func take_damage(info: DamageInfo) -> float:
	if not is_alive or info.amount <= 0.0:
		return 0.0
	if stats.immunities.has(info.type):
		damage_ignored.emit(info)
		return 0.0

	var amount := info.amount * float(stats.resistances.get(info.type, 1.0))
	if info.type == DamageType.ANTIBODY and info.target_form != antigen:
		amount *= info.mismatch_multiplier
	amount *= Shelter.multiplier(self, info.type) # inside a biofilm's slime
	if amount <= 0.0:
		damage_ignored.emit(info)
		return 0.0

	hp = maxf(hp - amount, 0.0)
	last_damage_type = info.type
	damaged.emit(info, amount)
	if hp <= 0.0 and stats.hides_in_phagocytes and info.type == DamageType.PHAGOCYTOSIS \
			and is_instance_valid(info.source) and info.source.has_method("carry_hidden"):
		# Swallowed alive (tuberculosis): not a death, it's hiding inside the phagocyte.
		is_alive = false
		info.source.carry_hidden(stats)
		swallowed.emit(info)
		return amount
	if hp <= 0.0:
		is_alive = false
		died.emit(info)
		EventBus.unit_died.emit(self, info)
	return amount


func revive() -> void:
	hp = stats.max_hp
	is_alive = true
	revived.emit()
