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

# --- Regions (Çağan's side emits) -------------------------------------------
signal region_control_changed(region_id: StringName, control: float) ## control is 0..100
signal region_captured(region_id: StringName)
signal region_lost(region_id: StringName)
signal retreat_started(from_region: StringName, to_region: StringName)

# --- Body and global events (Çağan's side emits) ----------------------------
signal day_changed(day: int)
signal fever_started
signal fever_ended
signal cough(region_id: StringName)
signal antibiotic_given

@warning_ignore_restore("unused_signal")
