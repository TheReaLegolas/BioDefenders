class_name MutationUpgrade
extends Resource
## Something mutation points can buy (design doc 8.4). Microbes reproduce fast,
## so they mutate fast, and selection favors the variants that survive.

enum Kind {
	UNLOCK_FORM,     ## Makes `form` throwable / producible
	FASTER_REPLICATION, ## New units come faster: factories and bacterial division (interval x `value`)
	TOUGHER_FORM,    ## `form` gets `value` times its max health (e.g. a thicker capsule)
	MOVE_SPEED,      ## Every form moves `value` times as fast
	RESIST,          ## Every form takes `value` times the damage of type `form` (a damage type)
	BLOCK_ALERT,     ## Infected cells no longer warn their neighbors (flu's NS1 protein)
	MUCUS_GRIP,      ## Mucus slows and sweeps `value` times as much (flu's neuraminidase)
}

@export var id: StringName = &"upgrade"
@export var display_name: String = "Upgrade"
## One short line for the shop (biology teacher should check it).
@export var description: String = ""
@export var cost: int = 3
@export var kind: Kind = Kind.UNLOCK_FORM
@export var form: StringName = &""
@export var value: float = 0.8
## Tree: these must be bought first.
@export var requires: Array[StringName] = []
## Tree: can't be bought once any of these is (a trade-off between branches).
@export var excludes: Array[StringName] = []
## Tree row in the Tab menu (1-3).
@export var tier: int = 1
