class_name UnitStats
extends Resource
## SHARED CONTRACT #5 - balance numbers live in .tres files under config/, never in code.
## One UnitStats file per form (e.g. config/red/forms/virus_normal.tres).

@export var display_name: String = "Unit"
## Contract #2 tag: the specific form, e.g. &"normal", &"mutant", &"macrophage".
@export var form: StringName = &"normal"
## Contract #2 tag.
@export var microbe_type: UnitTags.MicrobeType = UnitTags.MicrobeType.VIRUS
## What antibodies recognize. Forms that look the same to the immune system share an antigen.
## Empty = same as `form`. (A mutant has a changed antigen; that is why antibodies miss it.)
@export var antigen: StringName = &""
## Red forms: available from the start of a match (otherwise unlocked with mutation points).
@export var unlocked_at_start: bool = true

@export_group("Health")
@export var max_hp: float = 10.0
## Damage types this unit ignores completely (e.g. viruses: &"antibiotic").
@export var immunities: Array[StringName] = []
## Damage multipliers by type, e.g. {&"phagocytosis": 0.5} for an encapsulated bacterium.
@export var resistances: Dictionary[StringName, float] = {}

@export_group("Movement")
@export var move_speed: float = 100.0

@export_group("Attack")
@export var attack_damage: float = 1.0
@export var attack_interval: float = 0.5
## Reach measured from this unit's center to the target's edge.
@export var attack_range: float = 6.0
## Damage type of this unit's attacks (immune units in defense mode: phagocytosis, killer_t, antibody).
@export var attack_damage_type: StringName = &"physical"

@export_group("Pathogen traits")
## Throw distance compared to the swarm's normal throw range (flagellated bacteria fly far).
@export var throw_range_multiplier: float = 1.0
## Tuberculosis: a phagocyte that swallows it doesn't kill it; it hides and multiplies inside.
@export var hides_in_phagocytes: bool = false
## Bacteria: settles in a region when left alone, and then divides there.
@export var settles: bool = false
## Seconds idle with nothing to do before settling.
@export var settle_delay: float = 2.0
## Seconds between divisions while settled (0 = never divides).
@export var division_interval: float = 0.0
## Biofilm: settles the moment it lands and never walks again.
@export var is_structure: bool = false
## Settled structures only: own-team units within this radius are sheltered (see Shelter).
@export var shelter_radius: float = 0.0
## Damage multiplier for sheltered units (phagocytosis and antibiotics only).
@export var shelter_multiplier: float = 1.0
## How much one settled unit counts toward a region's control.
@export var control_points: int = 1
## Toxin producers: damage to enemies around them while settled or fighting.
@export var toxin_damage: float = 0.0
@export var toxin_radius: float = 40.0
@export var toxin_interval: float = 1.0

@export_group("Cell infection")
## Multiplies inside host cells (all viruses; also the malaria parasite).
@export var infects_cells: bool = false
## Only cells of this tissue can be infected ("" = ordinary cells). E.g. liver, rbc.
@export var cell_tissue: StringName = &""
## What an infected cell releases (null = more of this same form).
@export var produces: UnitStats
## 0 = the cell keeps releasing one unit at a time. >0 = it bursts open, releasing this many at once.
@export var burst_count: int = 0

@export_group("Placeholder look")
## Bacteria: round cocci in clusters (staphylococcus) instead of rods.
@export var coccus: bool = false
## Body radius in pixels (also used for attack reach).
@export var radius: float = 4.0
@export var color: Color = Color.WHITE


## The antigen antibodies match against (falls back to the form).
func can_infect_cells() -> bool:
	return infects_cells or microbe_type == UnitTags.MicrobeType.VIRUS


func get_antigen() -> StringName:
	return antigen if antigen != &"" else form
