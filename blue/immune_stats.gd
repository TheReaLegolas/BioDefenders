class_name ImmuneStats
extends UnitStats
## Immune unit numbers (contract #5). One file per immune unit type in config/blue/.

enum Behavior {
	HUNTER,   ## Macrophage / neutrophil: chases pathogens and swallows them (phagocytosis)
	KILLER_T, ## Cytotoxic T cell: hunts infected cells (virus factories) only
	B_CELL,   ## Shoots antibodies from a distance; antibodies are specific to one antigen
	HELPER_T, ## Doesn't attack; makes nearby immune cells faster and stronger
	RESIDENT, ## Stays put and only hits what comes close (good gut bacteria)
}

@export var behavior: Behavior = Behavior.HUNTER
## Damage type of this unit's attacks.
@export var damage_type: StringName = DamageType.PHAGOCYTOSIS
## Notices targets within this distance.
@export var aggro_radius: float = 140.0
## Wanders this far from where it entered when it has nothing to do.
@export var patrol_radius: float = 90.0
## Seconds until it dies on its own (0 = never). Neutrophils are short-lived.
@export var lifetime: float = 0.0

@export_group("B cell")
@export var shot_range: float = 110.0
@export var shot_speed: float = 160.0

@export_group("Helper T")
@export var buff_radius: float = 80.0
@export var buff_damage_multiplier: float = 1.5
@export var buff_speed_multiplier: float = 1.25
