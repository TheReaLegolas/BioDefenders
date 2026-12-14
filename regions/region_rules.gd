class_name RegionRules
extends Resource
## Numbers for regions and host cells (contract #5).

@export_group("Control")
## Share of a region's cells that must be infected for 100% control.
@export_range(0.1, 1.0) var capture_ratio: float = 0.7
## Control (%) the player must reach in the front region before it can be "lost".
@export var foothold_control: float = 10.0
## A captured region whose control falls below this (%) is lost.
@export var lose_threshold: float = 30.0
@export var update_interval: float = 0.25

@export_group("Host cells")
## Seconds between a virus entering a cell and the first new virus leaving it.
@export var incubation_time: float = 3.0
## Seconds between new viruses from one infected cell (before fever / upgrades).
@export var production_interval: float = 7.0
## Seconds for a destroyed cell to grow back as a healthy cell.
@export var regrow_time: float = 25.0
## Interferon: a newly infected cell warns healthy cells this close (0 = off). Flu only so far.
@export var alert_radius: float = 0.0
## Seconds a warned cell resists infection.
@export var alert_time: float = 20.0
