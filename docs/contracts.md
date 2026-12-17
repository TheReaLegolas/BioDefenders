# Shared contracts — how to use them

The code for design doc section 15. Both of you depend on these files, so **change anything in `core/` only after you both agree.** Adding a new damage type or a new EventBus signal is fine: just tell the other person.

## Folders and owners

| Folder | Owner |
|---|---|
| `core/` | **Shared.** Contracts: change only with both of you agreeing |
| `red/`, `config/red/`, `ui/` | Kaan |
| `blue/`, `regions/`, `config/blue/`, route maps in `maps/` | Çağan |
| `maps/test/`, `config/test/`, `tests/` | Test-only (Kaan for now) |

Never edit the same `.tscn` at the same time.

## 1. Damage — `core/damage.gd`, `damage_info.gd`, `damage_type.gd`

Every attack goes through one function:

```gdscript
Damage.apply(target, DamageInfo.create(4.0, DamageType.PHAGOCYTOSIS, self))
Damage.apply(target, DamageInfo.antibody(5.0, &"normal", self))  # specific to one form
```

- `target` is either the unit node or its `Combatant`.
- It returns the damage actually dealt. The result is 0 if the target is immune or already dead.
- A unit is immune to the types listed in its `UnitStats.immunities`; every virus lists `&"antibiotic"`. Partial resistance goes in `UnitStats.resistances`, e.g. `{&"phagocytosis": 0.5}`.
- Antibodies deal full damage only to the form they target. Any other form takes `amount * mismatch_multiplier` (0.2 by default). This is how mutants escape antibodies.

## 2. Unit tags — `core/unit_tags.gd`, `core/combatant.gd`

Anything that can be hurt has a child node named **`Combatant`** (`core/combatant.gd`). That node holds:

- `team`: `RED`, `BLUE` or `NEUTRAL`. Healthy body cells are `NEUTRAL`; when captured, call `set_team(RED)`.
- `microbe_type` and `form`: read from the node's `UnitStats`. `microbe_type` is one of `VIRUS`, `BACTERIA`, `PARASITE`, `IMMUNE` or `HOST_CELL`.
- `hp` and `is_alive`, plus the signals `damaged`, `damage_ignored`, `died`, `revived` and `team_changed`.

Finding enemies: `Combatant.find_hostiles(get_tree(), my_team)`. It uses the team groups (`team_red`, `team_blue`, `team_neutral`), so it doesn't scan every node.

The same team setting is how defense mode will work: give the commander and its swarm `team = BLUE`.

## 3. Region API (Çağan)

Your `Region` node should fire these on the EventBus (ids are StringNames such as `&"nose"`):

- `region_control_changed(id, control_0_to_100)`
- `region_captured(id)`
- `region_lost(id)`
- `retreat_started(from_id, to_id)`

Red-team code only listens to these signals; it never reaches into a region directly.

## 4. Event bus — `core/event_bus.gd` (autoload `EventBus`)

These are typed signals, so a typo is an error rather than a silent bug.

```gdscript
EventBus.fever_started.emit()
EventBus.unit_died.connect(_on_unit_died)
```

| Group | Signals |
|---|---|
| Units (Kaan's side emits) | `unit_spawned`, `unit_died`, `unit_thrown(unit, form)`, `commander_died` |
| Regions (Çağan's side emits) | listed under 3 above |
| Body and events (Çağan's side emits) | `day_changed(day)`, `fever_started`, `fever_ended`, `cough(region_id)`, `antibiotic_given` |

## 5. Config — `.tres` files in `config/`

Numbers never go in code. Each kind of unit has a `UnitStats` resource; extend it if you need more fields, as `red/commander/commander_stats.gd` does. Edit the values in the Godot Inspector. Each `.tres` file has one owner.

## Physics layers — `core/physics_layers.gd`

| Layer | Name | Used for |
|---|---|---|
| 1 | `world` | Blocks walking |
| 2 | `throw_block` | Region edges: thrown units can't cross them. Low obstacles are on layer 1 only, so units can be thrown over them |
| 3 | `red_units` | Red-team units |
| 4 | `blue_units` | Blue-team units |

Units never collide with each other (for performance); they only collide with `world`.

## Tests

```bash
Godot --headless --path . res://tests/test_runner.tscn
```

Exit code 0 means every check passed. Add checks there when you change a contract.
