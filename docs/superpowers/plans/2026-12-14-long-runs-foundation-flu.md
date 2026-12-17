# Long runs: foundation + flu route — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the shared base for 30–35 minute runs (body-shaped areas, three acts, mutation
trees) and rebuild the flu (droplet) route on it end to end.

**Architecture:** Regions gain an optional outline polygon; a map builder node creates a route's
areas, walls, cells, gates and hazards from one layout script per route, so maps are data, not
hand-written scenes. Each region belongs to an act; an act director announces acts and drives
act-level events. Mutation upgrades gain prerequisites and exclusions, shown as a tree on Tab.
Later routes each get their own short plan that reuses this base.

**Tech Stack:** Godot 4.8, GDScript, headless test runner (`tests/test_runner.tscn`), play bot
(`tests/play_bot.tscn`).

**Spec:** `docs/superpowers/specs/2026-12-14-long-runs-design.md`

## Global Constraints

- A typical student run of a route lasts **30–35 minutes**; three acts of about **10 minutes**.
- No invented biology: every new fact is well established and listed in `docs/biology_to_check.md`
  for the team (design doc §0, §22).
- No reading tutorial; nothing pauses play except Esc and the end screen (design doc §3, §12).
- No padding: length comes from more to do, not from slower numbers alone.
- All in-game text in English, in `config/texts/en.json`; numbers in config resources (design doc §16.5).
- Other routes keep working unchanged: rectangle regions stay the default (empty outline).
- Run with 100+ units stays fast (native perf probe average ≥ 100 FPS on the new flu map).
- The game stays playable and is published after this plan.

## Review Focus

1. A thrown unit aimed past a slanted outer wall must land inside the map, never outside it.
2. Immune spawns, resident macrophages and cell placement must all fall inside an area's
   polygon, including thin or curved areas (trachea, bronchioles).
3. Camera limits on a non-rectangular map must still never show past the map's bounding box.
4. Buying a tree upgrade whose prerequisite isn't bought, or one excluded by an earlier pick,
   must be refused, and the Tab menu must say why.
5. A retreat (front lost) must move the army to a rally point inside the previous area's polygon.

---

### Task 1: Polygon regions

**Files:**
- Modify: `regions/region.gd`, `blue/body_director.gd`
- Test: `tests/organ_tests.gd` (new suite, registered in `tests/test_runner.gd`, `SUITES` +1)

**Interfaces:**
- Produces: `Region.outline: PackedVector2Array` (region-local; empty = the `size` rectangle),
  `Region.contains(point: Vector2) -> bool`, `Region.get_rect() -> Rect2` (bounding box, global),
  `Region.random_point(margin: float = 30.0) -> Vector2` (global, inside the polygon, at least
  `margin` from its edges where possible).

- [ ] **Step 1: Write failing tests** in `tests/organ_tests.gd` with an L-shaped region
  (outline `[(0,0),(400,0),(400,100),(100,100),(100,400),(0,400)]` at position (1000,0)):
  - `contains(Vector2(1050, 300))` is true, `contains(Vector2(1300, 300))` is false
  - `get_rect() == Rect2(1000, 0, 400, 400)`
  - 200 calls of `random_point()` all satisfy `contains()`
  - a region with empty outline and `size = (960, 720)` behaves exactly as before
- [ ] **Step 2: Run** `$G --headless --path . res://tests/test_runner.tscn -- --test`; expect FAILs.
- [ ] **Step 3: Implement** in `region.gd`: `contains` uses `Geometry2D.is_point_in_polygon` when
  `outline` is set; `random_point` rejection-samples the bounding box (40 tries, then the
  polygon's centroid); `rally_point` and `spawn_points` fallbacks use `random_point`;
  `_draw_floor` fills the polygon (`draw_colored_polygon`) and keeps texture blotches only where
  their center is inside. `body_director._random_point(region)` becomes `region.random_point(40.0)`.
- [ ] **Step 4: Run tests**; expect all pass, previous count + 5.
- [ ] **Step 5: Commit** `regions/region.gd blue/body_director.gd tests/organ_tests.gd tests/test_runner.gd`.

### Task 2: Organ walls

**Files:**
- Create: `regions/organ_wall.gd` (`class_name OrganWall extends StaticBody2D`)
- Test: `tests/organ_tests.gd`

**Interfaces:**
- Produces: `OrganWall.boundary: PackedVector2Array` (global, closed, clockwise), layer
  `PhysicsLayers.WORLD | PhysicsLayers.THROW_BLOCK`. Builds one `CollisionPolygon2D` with
  `build_mode = BUILD_SEGMENTS`. Draws a dark tissue band (`draw_polyline`, width 28, closed) and
  a lighter inner edge line.

- [ ] **Step 1: Failing tests:** with a triangle boundary `[(0,0),(600,0),(0,600)]`:
  a commander walking (velocity (200,200) for 3 s) from (100,100) stays inside the triangle;
  `swarm.compute_landing(Vector2(100,100), Vector2(900,900))` returns `blocked == true` and a
  point inside the triangle (Review Focus 1).
- [ ] **Step 2: Run tests;** expect FAIL.
- [ ] **Step 3: Implement** `organ_wall.gd`.
- [ ] **Step 4: Run tests;** expect pass.
- [ ] **Step 5: Commit.**

### Task 3: Map builder

**Files:**
- Create: `maps/organ/organ_map.gd` (`class_name OrganMap extends Node2D`)
- Test: `tests/organ_tests.gd`

**Interfaces:**
- Consumes: Task 1 `Region.outline`, Task 2 `OrganWall`, existing `Gate`, `Wall`, `MucusZone`,
  `DamageZone`, `HostCell` (`res://regions/host_cell.tscn`).
- Produces: `OrganMap.layout: Script` (a layout script with `static func build() -> Dictionary`).
  On `_ready`, before `Route._ready` (OrganMap is the first child of `Route`), it creates under
  `Route/Regions`, `Route/Gates`, `Route/Hazards` and its own `Walls` node. Layout keys:
  - `boundary: PackedVector2Array`
  - `areas: Array[Dictionary]` each `{id, name, act, outline, cells, control_mode, required,
    exit_rect?, is_airway?, residents, floor_color, spawns: Array[Vector2], rally: Vector2}`;
    `cells` = number of host cells, placed by `random_point(36)` with ≥ 34 px spacing
  - `gates: Array[Dictionary]` `{from, position, size, rotation}`
  - `hazards: Array[Dictionary]` `{type: "mucus"|"conveyor"|"damage", rect, ...zone props}`
  - `obstacles: Array[Dictionary]` `{rect, blocks_throws}`
  - `start: Vector2` (commander start)

- [ ] **Step 1: Failing tests:** build a small 2-area test layout (`tests/fixtures/two_area_layout.gd`);
  check: 2 regions in order, each with the right outline and `cells.size()`, every cell inside
  its region (Review Focus 2), 1 gate closed, commander at `start`, `route.regions[0].index == 0`.
- [ ] **Step 2: Run tests;** expect FAIL.
- [ ] **Step 3: Implement** `organ_map.gd`.
- [ ] **Step 4: Run tests;** expect pass.
- [ ] **Step 5: Commit.**

### Task 4: Acts

**Files:**
- Modify: `regions/region.gd` (`@export var act: int = 1`), `core/event_bus.gd`
  (`signal act_started(act: int)`), `ui/hud/region_bar.gd`, `ui/hud/game_hud.gd`
- Create: `game/act_director.gd` (`class_name ActDirector extends Node`)
- Test: `tests/organ_tests.gd`

**Interfaces:**
- Produces: `ActDirector.current_act: int`; emits `EventBus.act_started(act)` at match start
  (act 1) and when `EventBus.front_changed` moves the front into a region with a higher `act`.
  Texts: `acts.<route_id>.<n>.title` and `.news` in `en.json`. HUD shows a banner
  "ACT 2 · <title>" and the news line. Region bar shows only the current act's regions plus
  "Act n/3" on the left.

- [ ] **Step 1: Failing tests:** 4-region route with acts `[1,1,2,3]`: capturing region 1 emits
  nothing; capturing region 2 emits `act_started(2)` once; region bar draws 1 box in act 2.
- [ ] **Step 2: Run tests;** FAIL. **Step 3: Implement.** **Step 4: Run;** pass. **Step 5: Commit.**

### Task 5: Mutation tree

**Files:**
- Modify: `red/mutations/mutation_upgrade.gd`, `red/mutations/mutation_shop.gd`,
  `ui/hud/game_hud.gd` (`_refresh_tab`)
- Test: `tests/organ_tests.gd`

**Interfaces:**
- Produces on `MutationUpgrade`: `requires: Array[StringName]`, `excludes: Array[StringName]`,
  `tier: int` (1–3), new kinds `MOVE_SPEED` (all forms × `value`), `RESIST` (all forms:
  `resistances[form] *= value`, `form` holds the damage type), `BLOCK_ALERT` (sets
  `swarm.blocks_alerts = true`, used by Task 6), `MUCUS_GRIP` (sets `swarm.mucus_multiplier = value`).
  `MutationShop.why_not(upgrade) -> String`: "" if buyable, else "Needs <name>", "Can't with
  <name>", "Not enough points".
- Tab: upgrades grouped by tier, each button disabled with `why_not` shown under it.

- [ ] **Step 1: Failing tests:** A (tier 1), B requires A, C excludes B: buying B first is
  refused with "Needs A"; after A then B, C is refused with "Can't with B" (Review Focus 4);
  `RESIST` on phagocytosis 0.7 makes a living unit take 30% less phagocytosis damage.
- [ ] **Step 2: Run;** FAIL. **Step 3: Implement.** **Step 4: Run;** pass. **Step 5: Commit.**

### Task 6: Flu mechanics

**Files:**
- Modify: `regions/host_cell.gd`, `blue/body_director.gd`, `regions/mucus_zone.gd`,
  `config/blue/body_flu.tres`
- Create: `regions/conveyor_zone.gd` (`class_name ConveyorZone extends MucusZone`: steady push
  along `direction`, the mucus escalator)
- Test: `tests/flu_tests.gd` (new suite)

**Interfaces:**
- Interferon alert: when a cell is infected, healthy cells within `rules.alert_radius` (120)
  become alerted for `rules.alert_time` (20 s): `HostCell.is_alerted() -> bool`,
  `can_be_infected()` false while alerted; skipped when `swarm.blocks_alerts`. Drawn as a pale
  blue ring.
- Irritation cough: `BodyDirector` cough interval scales down with infected cells in airway
  regions: `interval = lerp(cough_max_interval, cough_min_interval, clamp(infected / 20, 0, 1))`.
- Mucus grip: `MucusZone` multiplies drift and slow by `swarm.mucus_multiplier` (default 1.0).

- [ ] **Step 1: Failing tests:** infecting a cell alerts a healthy neighbor at 80 px and not one
  at 200 px; an alerted cell refuses infection; with `blocks_alerts` no alert happens;
  cough interval with 20 infected airway cells equals `cough_min_interval`; a unit in a
  `ConveyorZone` with direction (0,-1) moves up with no input.
- [ ] **Step 2: Run;** FAIL. **Step 3: Implement.** **Step 4: Run;** pass. **Step 5: Commit.**

### Task 7: Flu map, acts and mutation tree

**Files:**
- Create: `maps/droplet/flu_layout.gd`, `config/red/upgrades/flu_*.tres`, `docs/biology_to_check.md`
- Modify: `maps/droplet/droplet_route.tscn` (replace hand-placed regions, walls, gates and
  hazards with an `OrganMap` using `flu_layout.gd`), `config/texts/en.json`, `tests/route_tests.gd`
- Test: `tests/route_tests.gd`, `tests/flu_tests.gd`

**Layout (builder's call on exact shapes):**
- Act 1, the nose: Nostril (nose hairs as low obstacles) → Nasal cavity (three curved
  turbinate ridges, mucus) → Nasopharynx.
- Act 2, the throat: Pharynx → Larynx (narrow) → Trachea (long tube, `ConveyorZone` pushing
  toward the throat).
- Act 3, the lungs: Bronchi (left and right branch, the right one wider and steeper) →
  Bronchioles → Alveoli (grape-like clusters, extra resident macrophages). Win on the alveoli.
- `body_flu.tres`: `day_length = 300.0`, `killer_t_day = 5`, `b_cell_day = 6`, `fever_day = 3`.

**Flu mutation tree (9):** tier 1: Mutant surface (unlock mutant), Faster copying,
Neuraminidase boost (`MUCUS_GRIP` 0.5); tier 2: NS1 interferon blocker (`BLOCK_ALERT`, requires
Faster copying), Thicker envelope (`RESIST` phagocytosis 0.75), Quick spread (`MOVE_SPEED` 1.25);
tier 3: Second drift (`RESIST` antibody 0.6, requires Mutant surface), Lung-adapted
(`MOVE_SPEED` 1.15, excludes Quick spread), Burst copying (`FASTER_REPLICATION` 0.7, excludes
NS1). Descriptions one line each, listed in `docs/biology_to_check.md`.

**Biology list (`docs/biology_to_check.md`):** nose hairs trap particles; turbinates warm and
moisten air; the mucus escalator carries mucus up to the throat to be swallowed; flu infects
airway lining cells; infected cells release interferon that warns neighbors; flu's NS1 protein
blunts interferon; neuraminidase helps flu get through mucus; the right main bronchus is wider
and steeper; alveolar macrophages guard the air sacs; adaptive immunity after about 5–7 days.

- [ ] **Step 1: Update `tests/route_tests.gd`** to the new map: 9 regions, acts `[1,1,1,2,2,2,3,3,3]`,
  front is the nostril, resident counts per the layout, every cell inside its region, all
  existing flu checks still pass on the first area.
- [ ] **Step 2: Run;** FAIL. **Step 3: Implement** layout, upgrades, texts (act titles and news,
  one card per new mechanic: interferon, mucus escalator, alveoli). **Step 4: Run;** pass.
- [ ] **Step 5: Retreat check (Review Focus 5):** test that losing area 4 rallies the army inside
  area 3's polygon. **Step 6: Commit.**

### Task 8: Pacing to 30–35 minutes

**Files:**
- Modify: `maps/droplet/flu_layout.gd`, `config/blue/body_flu.tres`, `tests/play_bot.gd`
  (add `--report` printing minutes per act)

- [ ] **Step 1: Run the bot** `$G --headless --path . res://tests/play_bot.tscn -- --scene=res://maps/droplet/droplet_route.tscn --speed=8 --report`
  (raise the bot's 15-minute cap to 45). The bot plays near-perfectly, so target a bot win in
  **18–24 game minutes** with each act 5–9 minutes; tune `required` cells, area counts and
  event timings, not unit speeds alone.
- [ ] **Step 2: Native perf probe** on the new map: average ≥ 100 FPS with 100 units.
- [ ] **Step 3: Visual check:** record 30 s of each act with `--write-movie`; walls, polygons,
  camera limits (Review Focus 3) look right.
- [ ] **Step 4: Full test run;** 0 failed. **Step 5: Commit**, then ask Kaan to publish and to
  time one real run (the true 30–35 minute check).

---

## After this plan

One short plan per route, in this order: norovirus, salmonella, staph, malaria, then TB,
rabies, MRSA; and the defense flu map (`maps/defense/droplet_defense.tscn`) once the attack map settles.
