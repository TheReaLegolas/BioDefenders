class_name BodyConfig
extends Resource
## How the body (immune AI) behaves over a match (contract #5).

@export_group("Units")
@export var macrophage: ImmuneStats
@export var neutrophil: ImmuneStats
@export var killer_t: ImmuneStats
@export var b_cell: ImmuneStats
@export var helper_t: ImmuneStats
## Good gut bacteria (only regions with good_bacteria > 0 get them).
@export var good_bacteria: ImmuneStats
## Performance cap on living immune units.
@export var max_units: int = 60

@export_group("Days")
## Real seconds per in-game day.
@export var day_length: float = 70.0
## Adaptive immunity takes a few days to develop (design doc 7.4 / 9.2).
@export var killer_t_day: int = 5
@export var helper_t_day: int = 5
@export var b_cell_day: int = 6

@export_group("Waves")
## Seconds before the first reinforcements (lets the first region work as a tutorial).
@export var first_wave_delay: float = 50.0
@export var wave_interval: float = 18.0
@export var wave_base_size: float = 1.5
@export var wave_size_per_day: float = 0.7
## Extra reinforcements per infected cell in the region.
@export var wave_size_per_infected_cell: float = 0.25
## Counterattacks on captured regions are this strong (relative to the front).
@export var counterattack_strength: float = 0.8
## Share of innate reinforcements that are macrophages (the rest are neutrophils).
@export_range(0.0, 1.0) var macrophage_share: float = 0.3

@export_group("Fever")
@export var fever_day: int = 2
@export var fever_duration: float = 40.0
@export var fever_gap: float = 45.0
## Fever slows pathogens and their replication.
@export var fever_speed_multiplier: float = 0.8
@export var fever_production_multiplier: float = 0.7

@export_group("Cough (airways)")
@export var cough_min_interval: float = 35.0
@export var cough_max_interval: float = 60.0
## Share of free pathogens in the region thrown out by one cough.
@export_range(0.0, 1.0) var cough_eject_share: float = 0.2

@export_group("Antibiotic (doctor's prescription)")
## Day the doctor prescribes antibiotics (0 = never).
@export var antibiotic_day: int = 0
@export var antibiotic_duration: float = 30.0
## Damage per second to every bacterium (pathogen or good gut bacteria). Viruses are immune.
@export var antibiotic_damage_per_second: float = 1.5

@export_group("Vaccinated patient")
## B cells already in each region at the start (memory from the vaccine).
@export var vaccinated_b_cells_per_region: int = 2
## The antigen the vaccine taught the body to recognize.
@export var vaccine_antigen: StringName = &"flu_a"
