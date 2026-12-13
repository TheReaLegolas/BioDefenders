class_name MutationUpgrade
extends Resource
## Something mutation points can buy (design doc 8.4). Microbes reproduce fast,
## so they mutate fast, and selection favors the variants that survive.

enum Kind {
	UNLOCK_FORM,     ## Makes `form` throwable / producible
	FASTER_REPLICATION, ## New units come faster: factories and bacterial division (interval x `value`)
	TOUGHER_FORM,    ## `form` gets `value` times its max health (e.g. a thicker capsule)
}

@export var id: StringName = &"upgrade"
@export var display_name: String = "Upgrade"
## One short line for the shop (biology teacher should check it).
@export var description: String = ""
@export var cost: int = 3
@export var kind: Kind = Kind.UNLOCK_FORM
@export var form: StringName = &""
@export var value: float = 0.8
