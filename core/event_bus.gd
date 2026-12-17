extends Node
## SHARED CONTRACT #4 (and the signal half of #3) - the global event bus, autoloaded as "EventBus".
## Anyone may ADD a signal (tell the other person). Renaming or removing one needs both owners.
## Listeners: news ticker, immune AI, data logging, HUD...
##     EventBus.region_captured.connect(_on_region_captured)
## Region/form/route ids are StringNames, e.g. &"nose", &"mutant".

@warning_ignore_start("unused_signal")

# --- Units (Kaan's side emits) ---------------------------------------------
signal unit_spawned(unit: Node)
## Any Combatant died (red or blue). `combatant.body` is the node; it may be freed next frame.
signal unit_died(combatant: Combatant, info: DamageInfo)
signal unit_thrown(unit: Node, form: StringName)
signal commander_died(commander: Node)
signal commander_respawned(commander: Node)
## A virus entered a healthy cell (it becomes a factory after a short delay).
signal cell_infected(cell: Node, form: StringName)
## An infected cell burst open, releasing a batch of `form` (malaria).
signal cell_burst(cell: Node, form: StringName)
## A bacterium settled in a region and starts dividing.
signal unit_settled(unit: Node)
## An infected cell (factory) was destroyed. `damage_type` says by what (usually killer_t).
signal factory_destroyed(cell: Node, damage_type: StringName)
signal mutation_points_changed(points: int)
signal upgrade_bought(upgrade_id: StringName)
signal form_unlocked(form: StringName)

# --- Regions (Çağan's side emits) -------------------------------------------
signal region_control_changed(region_id: StringName, control: float) ## control is 0..100
signal region_captured(region_id: StringName)
signal region_lost(region_id: StringName)
signal retreat_started(from_region: StringName, to_region: StringName)
## state: 0 = ENEMY, 1 = CONTESTED, 2 = CAPTURED (Region.State)
signal region_state_changed(region_id: StringName, state: int)
## The region the player is currently attacking changed.
signal front_changed(region_id: StringName)
## A new act of the run started (1-3), see ActDirector.
signal act_started(act: int)

# --- Body and global events (Çağan's side emits) ----------------------------
signal day_changed(day: int)
signal fever_started
signal fever_ended
signal cough(region_id: StringName)
signal antibiotic_given
## Adaptive immunity arrived (B cells / antibodies / T cells start appearing).
signal adaptive_immunity_started
## An immune unit type appeared on the field (cards use it for first encounters).
signal immune_unit_spawned(unit: Node, form: StringName)

# --- Match flow --------------------------------------------------------------
signal match_started(route_id: StringName, vaccinated: bool)
## result: &"win", &"loss" or &"sepsis". reason_id: key of the defeat/win line in the texts file.
## A new achievement for the current participant (design doc 13.3).
signal achievement_unlocked(id: StringName)
signal match_ended(result: StringName, reason_id: StringName)

# --- Teaching UI (anyone may request; the UI shows them) ---------------------
## Patient log / news ticker line.
signal news(text: String)
## Short commander radio callout.
signal radio(text: String)
## Ask the UI to show an info card (shown only the first time per player).
signal card_requested(card_id: StringName)
signal card_shown(card_id: StringName)
signal screen_shake(strength: float)

@warning_ignore_restore("unused_signal")
