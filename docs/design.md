# Pathogen Commander — Game Design Document (v3)

*Working title. Team: **Kaan Koçak** + **Çağan**. Last updated: 15 December 2026. TÜBİTAK 2204-A application deadline: **4 January 2027**.*
*v1 (the immune-system survivor-like idea) is cancelled. v3 = v2 plus every decision up to 15 December 2026.*

**Status, 15 December 2026: building is paused at the team's request.** This document holds the ideas and decisions so far. What is built and what is only planned is in section 23.

**Labels used below**
- **Decided:** chosen or approved by the team.
- **Builder's choice:** Claude Code picked it (section 20 allows this). The team can change it.
- **Planned:** agreed direction, not built yet.
- **Open:** still needs an answer from the team (all listed in section 21).

---

## 0. Reading notes for Claude Code

Keep this file in the repo as `docs/design.md`. Read it at the start of every session, before writing code.

**Mandatory rules:**
1. **Biological accuracy.** Visuals can be invented (spear-carrying virus soldiers, cartoon style), but **rules must match real biology**: what affects what, what reproduces where, what recognizes what. If a mechanic would be biologically wrong, ask the team before implementing it. Never invent your own biological rule.
2. **No reading tutorial.** The game must not teach through text screens that explain the lesson. Teaching happens through game rules and short texts that never pause the game (see section 12).
3. **Ownership.** The split in section 15 is on hold: Kaan asked Claude Code to build both halves.
4. Anything marked **Open** is not settled. Confirm it with the team before implementing it.
5. All in-game text is in **English**. Our school teaches biology in English, and testers know the terms in English.
6. **New biology goes on the check list.** Every new fact is added to `docs/biology_to_check.md`, and the team marks it.

---

## 1. Game summary

The player is the **commander of a pathogen army** (🔴 red team). They enter a person's body through a chosen **transmission route** (sneeze, dirty hands, spoiled food, wound, mosquito bite). They fight the body's **immune system** (🔵 blue team) **region by region**. If they capture every region, the person gets sick and the player wins.

- **Genre:** Pikmin-style action-strategy. The player is a commander who runs around the field personally. The army follows them, the player **throws** units at targets, **recalls** them with a whistle, and fights personally when needed.
- **Look:** The Escapists style: **2D, top-down at a slight angle (3/4), pixel art.**
- **One run:** **30–35 minutes** for a typical student. One run is one body and one transmission route (for example the mosquito bite). The 30–35 minutes is for one run, not for the whole game.
- **Every run is different:** each route has its own map, main mechanic, details and mutations (section 10).
- **Replayability:** 5 different transmission routes (each with its own microbe, map and unit set), unlockable secret diseases, time records, a secret sepsis route, and a defense mode.
- **Defense mode:** unlocks after the first win. You defend the same body, this time as the immune system.

**Main goal:** players learn about microorganisms, transmission routes and the immune system without feeling like they're studying. A day later they should think "that was really fun yesterday, let me play another round."

---

## 2. Project context (TÜBİTAK)

- **Main area:** Software (Yazılım). **Thematic area:** Digital Game Design (Dijital Oyun Tasarımı); backup: Epidemics and Fighting Epidemics (Salgın Hastalıklar ve Salgınla Mücadele). To be confirmed with the advisor teacher.
- The project is not just the game. **The game is the tool; the experiment is the project.** What the game teaches will be measured (section 18).
- **Research question (draft):** *"Is a transmission-route-based strategy game more effective than traditional teaching at correcting 9th-grade students' misconceptions about microorganisms, transmission routes and the immune system?"*
- **AI use:** TÜBİTAK requires declaring significant AI use. The idea, design and experiment belong to the team, but Claude is used to write code. The team must be able to explain every part of the code to the jury. The declaration will be written with the advisor teacher.

---

## 3. Core design principles

1. **"Visuals can be imaginary; rules must be real."**
2. **Lesson = rule.** Everything we want to teach enters the game as a unit ability, an enemy behavior or a map obstacle. The player can't win without learning the rule, and the rule itself is biology.
3. **Know your enemy.** The player is on the bad side. They learn the immune system *in order to beat it*.
4. **Game feel matters.** Juice (hit effects, particles, screen shake, sound), smooth controls and satisfying swarm management. This must feel like a video game, not educational software.
5. **Every route is its own game.** Two routes must never feel like the same level with a new skin. Each has one main mechanic the others don't have, and lots of its own details.
6. **Maps mean something.** A map is the shape of the real body part, not a row of rectangles. Its ridges, narrow places and branches are real anatomy.
7. **Long, not padded.** A run is long because there is a lot to do. Making it long only by slowing the numbers down is a failure.
8. **Choices must be noticeable.** If a mutation or ability has no effect the player can see, it doesn't count as working.

---

## 4. Technical

| Topic | Decision |
|---|---|
| Engine | **Godot 4.8** (both team members must use exactly this version) |
| Language | **GDScript** (C# can't export to web) |
| Dimension | **2D** |
| Camera | The Escapists-style top-down 3/4 angle, camera follows the player |
| Graphics | Pixel art, base resolution **960×540** (scaled to fill the window). Free assets are OK (Kenney.nl CC0, OpenGameArt, itch.io; check licenses). **Every asset is credited in the report's References section.** |
| Platform | **Web export** (runs in a browser; no install on school computers). A desktop build is a bonus. |
| In-game language | English |
| Input | Keyboard + mouse |
| Version control | Shared GitHub repo, GitHub Desktop |
| Performance | Hundreds of units may be on screen at once. Must run smoothly on weak school computers. |

---

## 5. Controls

| Key | Action |
|---|---|
| **WASD** | Move the commander. The army follows. |
| **Mouse** | Aiming cursor |
| **Left click** | **Throw** one unit of the selected form to the cursor position |
| **Right click (hold)** | **Whistle:** a growing circle opens around the commander; units inside return |
| **1 / 2 / 3 / 4** | Select which unit form to throw |
| **Q** | Commander's own attack (melee, spear) |
| **E** | Salmonella, staph and MRSA: build a biofilm. The other microbes: no ability. In defense mode: give antibiotics. |
| **F** | Defense mode only: fever on/off |
| **Tab** | Mutations and front-line status |
| **Esc** | Pause |

**Feedback rules (decided after playtesting):**
- The screen always shows the current goal, e.g. "Goal: infect cells here 0 / 10".
- A status line shows whether E is ready, recharging or locked. If E can't be used, the radio says why.
- A locked mutation says why it's locked.

---

## 6. Core game loop

```
Choose a transmission route
   ↓
Start in the entry region (e.g. nose)
   ↓
Attack the next region → capture cells, build factories, defeat immune units
   ↓
Region captured → the front line advances
   ↓
The body grows stronger over time and counterattacks
   ↓
If a region is lost → AUTOMATIC retreat to the previous region; defend it, grow stronger, attack again
   ↓
Final region captured → YOU WIN (the person is sick)
Entry region lost, or the whole army gone → YOU LOSE (start over)
(Secret: sepsis route → instant finish, see section 11)
```

---

### 6.1 Three acts per run (decided)
Every run has three acts of about 10 minutes. An act can cover several connected areas.

| Act | What happens |
|---|---|
| **1. Getting in** | Enter the body, learn the controls in real situations, meet the first enemies one at a time |
| **2. Spreading** | Spread through the main organ, where the route's main mechanic is strongest |
| **3. The body fights back** | Fever, adaptive immunity and medicine arrive; the win comes at the end |

A banner announces each act, and a news line says how Ali is doing. The area bar shows only the current act's areas.

We also considered adding more regions to the same loop (still feels the same) and slowing the numbers down (padding). Both were rejected.

---

## 7. Region and front-line system

### 7.1 Structure
- Each transmission route is a chain of **sequential areas**, grouped into three acts.
- **Areas have the shape of the real body part** (decided), joined by narrow passages. An area can branch and have side areas worth exploring.
- Units find their own way around walls and through open doors.
- Region states: **Enemy** (body-controlled), **Contested** (fighting ongoing), **Captured** (player-controlled).

### 7.2 Capturing a region
- Each region has a **control bar** (0–100%).
- Control rises by **capturing body cells** (viruses) or by **settling and multiplying in the region** (bacteria, parasites).
- Control falls as immune units destroy captured cells.
- **At 100% control**, the region is captured and the passage to the next region opens.
- **Three kinds of area:** infect cells (viruses, malaria), settle and divide (bacteria), or **cross** (lead a set number of units to the far side).
- *Builder's choice:* a cell area is taken when 70% of its cells are infected (80% on the new flu map).
- *Builder's choice:* on the new maps, units left idle in areas you already hold march up to the new front.

### 7.3 Automatic retreat (team decision: automatic)
- While the player attacks the front region, the body counterattacks.
- **If the player had a foothold in the front region (at least 10% control) and it falls to 0%**, the region is lost. A captured region is lost below 30%. *(Builder's choice.)*
- Areas you only cross can't be lost once taken. *(Builder's choice.)*
- When lost, **all units automatically retreat to the previous region**, and so does the commander. The retreat should be felt through a short cinematic or screen effect ("Retreat!").
- The body then **attacks the previous region too.** The player defends while growing stronger and preparing a counterattack.
- **Losing the entry region = game over.** So is losing the whole army (no units and no infected cells).

### 7.4 Preventing ping-pong (no endless back-and-forth)
- **The body grows stronger over time.** There's a "day" counter (in-game time). In the first days there's only innate defense (macrophages, neutrophils). **Killer T and helper T cells come on day 5, antibodies on day 6.** On the long flu run a day lasts 5 minutes. *(Biologically accurate: adaptive immunity develops within a few days.)* A stalling player loses, which also fits the record system.
- **The player also gains while retreating:** factories in held regions keep producing, and time spent defending earns **mutation points** (see 8.4).

---

## 8. Red team: commander and units

### 8.1 Pikmin mechanics (shared by all microbes)
- **Follow:** units attached to the commander roam behind them as a swarm.
- **Throw:** one unit of the selected form flies in an arc to the cursor. Where it lands, it automatically heads for the nearest valid target: attacks an enemy, captures a cell or settles.
- **Whistle:** a circle that grows while right click is held. All units inside return to the commander.
- **Losses are permanent.** A dead unit doesn't come back; new ones must be produced.
- **Unit counts** are shown on screen (in swarm / in field / total).
- **Army limit:** about 100 units (55 on the new flu route, so the army can't flood an area).
- **Throwing:** units fly over low obstacles; area walls block throws.

### 8.2 Production
- **Viruses:** can't reproduce on their own. **They must capture a body cell.** A captured cell turns purple, swells, and produces new virus units at regular intervals (a **factory**). *(Accurate: viruses only replicate inside a host cell.)*
- **Bacteria:** multiply on their own by **dividing in two**. A bacterial group settled in a region grows over time. No factory needed, but vulnerable to antibiotics.
- **Parasites (malaria):** multiply through life-cycle stages (see 10.5).

### 8.3 Unit forms (each microbe has its own set; the equivalent of Pikmin colors)
Variety comes from the microbe's **real biological traits**.

**Virus forms (e.g. flu, norovirus):**
| Form | Role | Biological basis |
|---|---|---|
| Normal virus | Captures cells, builds factories | Entering and replicating in a host cell |
| Mutant virus | Antibodies can't recognize it | Antigenic change / mutation |

**Latent virus: dropped (decided).** Flu doesn't cause latent infections, so flu has only the normal and mutant forms.

**Bacteria forms (e.g. salmonella, staphylococcus):**
| Form | Role | Biological basis |
|---|---|---|
| Flagellated bacterium | Fast scout, thrown far | Movement by flagellum |
| Encapsulated bacterium | Tank. Hard for macrophages to swallow | Capsule hinders phagocytosis |
| Toxin-producing bacterium | Area damage, weakens body cells | Bacterial toxins |
| Biofilm | A fixed shelter. Bacteria inside take much less damage from phagocytes and antibiotics | Biofilm formation |

Staphylococci have **no flagella**, so they have no long-throw form.

**Parasite forms (malaria):** see section 10.5.

Not every form has to be available from the start. Forms can unlock during a match by capturing regions or with mutation points.

### 8.4 Mutations
- Points come from capturing areas (3 each) and from holding out on defense.
- Every microbe gets a **mutation tree of about 8–10 choices** (decided): some need another one first, and some rule each other out, so two players end up with different microbes.
- Effects must be noticeable. Unlocking a form changes some of your army at once, and upgrades also reach units already alive.
- The tree differs per microbe and uses that microbe's real proteins and traits.
- *(Accurate: microbes reproduce quickly, so they mutate quickly, and selection favors forms that survive.)*

**Flu tree (built):**

| Step | Mutation | Cost | Effect | Needs / rules out |
|---|---|---|---|---|
| 1 | Mutant virus | 3 | Antibodies for the old shape don't fit | |
| 1 | Faster copying | 5 | Infected cells release viruses sooner | |
| 1 | Neuraminidase boost | 3 | Mucus slows and sweeps you half as much | |
| 2 | NS1 blocker | 8 | Infected cells can't warn their neighbors | Needs Faster copying |
| 2 | Immune-cell killer (PB1-F2) | 4 | Phagocytes hurt you 25% less | |
| 2 | Quick release | 4 | Army moves 25% faster | Needs Neuraminidase boost |
| 3 | Second drift | 5 | Antibodies do 40% less damage | Needs Mutant virus |
| 3 | Deep-lung grip | 5 | Viruses made 25% faster | Rules out Quick release |
| 3 | Burst copying | 6 | Viruses made 30% faster | Rules out NS1 blocker |

**Other microbes:** still the old short lists of 1–4 upgrades. Their trees are planned.

### 8.5 Commander
- The player character on the field: the "leader" version of the microbe (larger, distinct sprite).
- Melee attack (Q). Visually a spear; this is a visual choice, not a rule.
- Special ability (E): **salmonella, staph and MRSA build a biofilm** (unlock it first; uses 3 bacteria that follow you). **Viruses have none** (decided): mutation isn't something a virus does on command, and the mutant form already teaches it.
- If the commander dies, they return after 6 seconds in the nearest captured area. The army has no commander meanwhile.

---

## 9. Blue team: immune system (AI)

### 9.1 Innate immunity: from day one
| Unit / barrier | Behavior | Biological basis |
|---|---|---|
| **Macrophage** | Patrols and **swallows** pathogens (phagocytosis). Slow but strong | Phagocytosis |
| **Neutrophil** | Fast but short-lived. First to rush to the infection site | Neutrophils are first responders |
| **Mucus + cilia** | In the airways, slows units and sweeps them outward | Mucociliary clearance |
| **Stomach acid** | Dissolves part of the units entering the stomach | Stomach acid barrier |
| **Good gut bacteria** | Occupy space in the gut, making it hard to settle | Microbiota competition |
| **Clotting** | Closes passages in the wound region | Blood clotting |
| **Fever** (global event) | Slows all your units | Fever slows pathogen replication |
| **Cough / sneeze** (global event, airways) | Ejects part of the units in the region. The more of the airway is infected, the more often it happens | Reflex clearance |
| **Interferon** (flu route so far) | A newly infected cell warns nearby healthy cells, which resist infection for a while | Interferon response |

### 9.2 Adaptive immunity: kicks in after a few "days"
| Unit | Behavior | Biological basis |
|---|---|---|
| **B cell / antibodies** | **Lock onto** a specific form, hitting it very hard and others weakly. **Can't recognize the mutant virus** form. | Antibodies are specific |
| **Killer T cell** | **Destroys captured (infected) cells**, meaning it targets your factories | Cytotoxic T cells. They can't do this to infected red blood cells (no MHC I) |
| **Helper T cell** | Doesn't attack; boosts nearby immune units | Helper T cells coordinate |

### 9.3 AI behavior
- The body launches **counterattacks in waves** to retake regions it lost.
- Counterattack strength grows with the "day" counter (see 7.4).
- Antibodies tend to lock onto whichever form you use most. This pushes players toward form variety. *(Accurate: the immune system develops responses specific to the antigens it meets.)*

### 9.4 Vaccine (a starting condition, not a mid-match event)
- In reality vaccines are given **before** infection. So in the game it's a **difficulty option**: *"Ali got his flu shot this year."*
- In a vaccinated patient, antibodies are **ready from the start** and recognize the normal virus form. The player's counter is the **mutant form**.
- ❌ The "block the vaccine on its way" idea was **removed**: biologically wrong, and it could read as an anti-vaccine message.

### 9.5 Medication events
- **Antibiotic:** "Doctor prescribed Ali antibiotics." Deals heavy damage to bacterial units, the good gut bacteria included. Not used on the malaria and rabies routes. **Has no effect on viruses.** On virus routes the event happens and nothing changes; the news ticker shows this humorously. *(The key misconception: antibiotics don't work on viruses.)*

---

## 10. Transmission routes

Each route has **its own microbe** (education comes before freedom), **its own organ-shaped map** and **its own main mechanic**.

| # | Route | Microbe (type) | Main mechanic | Map shape | Prevention lesson |
|---|---|---|---|---|---|
| 1 | **Droplet** (sneeze, cough) | Flu virus (virus) | Hijack cells and stay ahead of the cough clearing your army | The airway, branching from the nose to the air sacs | Masks, covering your mouth when coughing |
| 2 | **Dirty hands** | Norovirus (virus) | Time your way through hand washing and vomiting | Hand, then the winding gut | Hand washing |
| 3 | **Food** (spoiled food) | Salmonella (bacterium) | A turf war with the good gut bacteria | The gut: a long winding tube with villi | Food hygiene, proper cooking |
| 4 | **Wound** (cut) | Staphylococcus (bacterium) | Race the blood clot; sepsis is the risky secret shortcut | Skin layers down to vessels and a lymph node | Cleaning wounds |
| 5 | **Mosquito bite** | Malaria parasite (parasite) | Switch between the stages of the life cycle | Blood vessels to the liver and red blood cells | Protection from mosquitoes |

Only the flu route has the new design so far. The notes below say what each route has today and what is planned.

### 10.1 Droplet: flu (new design built)
- Forms: normal and mutant.

| Act | Areas | Details |
|---|---|---|
| 1. The nose | Nostril → Nasal cavity → Back of the nose | Nose hairs; three ridges (turbinates); mucus that sweeps you outward |
| 2. The throat | Throat → Voice box → Windpipe | Lead 14 viruses across the narrow voice box while it coughs; the mucus escalator carries you back up |
| 3. The lungs | Bronchi → Bronchioles → Air sacs | Left and right branches, the right one wider; more macrophages in the air sacs |

- Interferon and irritation coughing (section 9.1) are this route's own rules.
- Each area has a symptom line for Ali: sneezing, stuffy nose, sore throat, hoarse voice, dry cough, tight chest, short of breath, in bed.

### 10.2 Dirty hands: norovirus
- **Today:** Hand → Mouth → Stomach → Small intestine. The way off the hand opens only when Ali touches his face. Hand washing, announced by a short warning, removes most of the viruses on the hand. Norovirus survives stomach acid. Forms: normal and mutant.
- **Planned:** organ-shaped map, three acts, vomiting as a timed event, full mutation tree.

### 10.3 Food: salmonella
- **Today:** Mouth → Stomach → Small intestine → Large intestine. Cross the stomach acid quickly, then fight the good bacteria for space. Forms: flagellated, encapsulated, toxin-producing, biofilm. Antibiotics are a real danger here.
- **Planned:** winding gut with villi, three acts, a deeper turf war, full mutation tree.

### 10.4 Wound: staphylococcus
- **Today:** Skin → Under the skin → Lymph node. The cut slowly closes, and if it seals first, you lose. Forms: normal, toxin-producing, biofilm. **The secret sepsis route is here** (section 11).
- **Planned:** skin-layer map, three acts, full mutation tree.

### 10.5 Mosquito: malaria
Forms and map were decided on 13 December: Blood → Liver → Red blood cells.
- **Sporozoite:** fast, and only infects liver cells.
- **Liver stage:** multiplies hidden; the immune system doesn't respond to it.
- **Merozoite:** bursts out and infects red blood cells, which burst in turn. Killer T cells can't destroy infected red blood cells, but phagocytes can remove them.
- **Planned:** vessel-shaped map, three acts, switching between stages as the main mechanic, full mutation tree.

---

## 11. Secret sepsis route (the only secret fast finish)

- The game has **exactly one** secret fast finish: **sepsis** (blood poisoning).
- **Location:** the wound route (staphylococcus). There's a **blood vessel** in the subcutaneous tissue.
- If the player manages to get bacteria into the vessel, the infection **enters the bloodstream**, reaches the heart, and the game ends instantly: *"Ali was taken to intensive care: sepsis."*
- *(Real: sepsis is a life-threatening emergency where infection enters the blood and the body overreacts. Endocarditis is when bacteria in the blood settle on the heart valves.)*
- **No written hints are given.** Approved visual hints: the vessel pulses faintly on the map, and a locked "???" card with a heart sits in the encyclopedia.
- Tone: medical language ("intensive care", "sepsis"), not "died."
- **The record board is split in two:** "Normal" and "Secret route" (like speedrun categories).

---

## 12. Teaching system (no reading tutorial)

| Tool | How it works |
|---|---|
| **Game rules** | This is where the real teaching happens (every rule in sections 8–10 is real biology) |
| **First region = hidden tutorial** | Each route's first region is designed to teach mechanics through situations. First encounters are with a single enemy; controls are revealed one at a time. |
| **Unit/enemy cards** | When a new form or enemy first appears, a 1–2 sentence game-card-style info pops in a corner. The game doesn't pause. |
| **Patient log (news ticker)** | Short lines scrolling at the screen edge: *"Ali's temperature: 38.5°C"*, *"Ali is coughing."*, *"Doctor prescribed antibiotics… but you're a virus."* |
| **Commander radio lines** | 3–5 word callouts: *"Macrophage incoming!"*, *"Antibodies can't see our mutants!"* |
| **Defeat line** | One-sentence reason on loss: *"Killer T cells destroyed your factories: infected cells are their targets."* |
| **Post-match doctor's report** | "What really happened in this match?" 3-line summary |
| **Encyclopedia** | A card for everything encountered. Collectible, optional. |

All text must be short, witty, in game language, and **checked by the biology teacher**.

---

## 13. Progression, achievements and records

### 13.1 Unlockable secret diseases (achievements directly change the game)
| Condition | Unlocks | Feature |
|---|---|---|
| Win 3 different routes | **Tuberculosis** (bacterium, droplet) | **Can hide inside macrophages.** Being swallowed is hiding, not death. *(Real)* |
| Win all 5 routes | **Rabies** (virus) | Travels **along nerves to the brain** instead of through blood. A completely different map *(real)* |
| Win a bacterial match where the antibiotic event happened | **Superbug** (antibiotic-resistant bacterium) | Antibiotics don't work on it *(real)* |

The secret diseases get the three-act treatment too, after the five main routes (planned). Today:
- **Tuberculosis:** Nose → Throat → Lungs.
- **Rabies:** Bite wound → Nerve → Spinal cord → Brain. The doctor gives rabies shots, whose antibodies guard the wound but can't follow the virus into the nerves.
- **Superbug (MRSA):** the wound route with bacteria that antibiotics don't work on.

Cancer: **shelved.** Maybe added later as a separate mode (not contagious; it's the body's own cells; a sensitive topic).

### 13.2 Records
- **Fastest time to make the person sick**, per transmission route.
- Two categories: **Normal** / **Secret route** (sepsis).
- Record attempts are optional, for curious players.

### 13.3 Achievements (approved)
| Name | How |
|---|---|
| Never look back | Win without a single retreat |
| One of a kind | Win using only one form |
| Shot through | Make a vaccinated Ali sick with the flu |
| ??? | Find the secret route |
| Fast and furious | Win a route in under 5 minutes (**Open:** doesn't fit 30–35 minute runs) |
| Every way in | Win all five routes |
| Antibody hero | Win a defense match |
| Doctor's orders | Stop the flu without giving antibiotics |
| Survival of the fittest | Win with the superbug |

---

## 14. Defense mode (approved)

- **Unlock:** after the first win. Optional to play. The team wants it ready by 4 January.
- **Player:** commander of the immune system, with the same controls.
- **Matches today:** Stop the flu, Stop salmonella. Both still use the old maps. A flu defense map in the new airway shape is planned.
- **Army:** macrophages and neutrophils first; killer T and B cells join after a few days. Reinforcements arrive from the blood.
- **Win:** no pathogen left anywhere. **Lose:** the pathogen captures the last region.
- **Teaching decisions:**
  - **Antibiotic (E):** strong against bacteria, **zero effect on viruses.** It also kills good gut bacteria, and every dose after the first makes the bacteria **more resistant**.
  - **Fever (F):** slows the pathogen but drains the body's energy. At zero, the fever breaks.
  - **Vaccine:** a pre-match option for flu. B cells and antibodies are ready from day one.
- Attack and defense use **the same systems** (units, regions, damage, controls), with the sides swapped.

---

## 15. Team and ownership

**On hold (decided by Kaan):** Claude Code builds both halves and stops only for real decisions. The original split is kept below in case the team goes back to it.

Godot `.tscn` scene files are hard to merge. **Never edit the same scene at the same time.**

| Owner | Owns | Don't touch without asking |
|---|---|---|
| **Kaan** | Commander (movement, attack, ability), Pikmin system (follow, throw, whistle), red-team units and forms, production (factories, division), mutation points, menus and HUD, teaching UI (cards, news ticker, encyclopedia, doctor's report) | Immune AI, region system, data logging |
| **Çağan** | Immune units and AI, region and front-line system (control bar, automatic retreat, day counter), transmission-route maps and data, events (fever, cough, antibiotic, vaccine condition), secret sepsis route, records, data logging and export, participant-code screen | Commander, red-team units, menus |
| **Shared** | Defense mode (combines both sides' systems), sound and juice polish | — |

### Shared contracts (agree before coding)
1. **Damage:** every attack goes through one shared damage function and carries a **damage type** (`physical`, `phagocytosis`, `antibody:<form>`, `killer_t`, `antibiotic`, `acid`, `fever`…). Each unit decides what it's immune to (e.g. viruses ignore `antibiotic` damage).
2. **Unit tags:** every unit has `team` (red/blue), `microbe_type` (virus/bacteria/parasite/immune) and `form` fields.
3. **Region API:** the region system publishes control percentage, state and signals (`region_captured`, `region_lost`, `retreat_started`). The red team listens to them.
4. **Event bus:** global events (fever, cough, antibiotic, day change) are announced through one global signal system. The news ticker, AI and data logging all listen to the same signals.
5. **Settings in data:** numbers (health, damage, durations, thresholds) are not hard-coded; they live in config files (Resource/JSON) so balancing is easy.

---

## 16. Data logging (required for TÜBİTAK results)

- At the start, the player enters a **participant code** (e.g. `G-07`). Names are never asked for.
- **Log per match:**
  - participant code, match number, date/time
  - mode (attack/defense), transmission route, difficulty (vaccinated or not)
  - result (win/loss/sepsis), duration
  - regions captured/lost, number of retreats
  - forms used and how many times each was thrown
  - whether the mutant form was used against a vaccinated patient
  - **in defense mode:** how many antibiotics were used, **how many against viruses** (key misconception indicator), whether resistant bacteria appeared
  - encyclopedia cards opened
  - whether the sepsis route was found
- **Export:** in the web build, a **"Download results"** button at the end of the session downloads JSON/CSV. *(Alternatively, send to a Google Sheet; the builder decides. Pick whichever is reliable.)*
- **Privacy:** the code-to-name mapping is kept only in a private team list. No names in the game or the data files.

---

## 17. Learning goals (the pre/post test is written from these)

1. **Microbe types differ:** viruses only replicate in a host cell, bacteria divide on their own, parasites have a life cycle.
2. **Transmission routes and prevention:** droplet, contact/hands, food, wound, vector (mosquito), and how to protect against each.
3. **The body's first lines of defense:** skin, mucus/cilia, stomach acid, good bacteria, fever.
4. **Innate vs. adaptive immunity:** macrophages/neutrophils are fast and general; antibodies/T cells are slower but specific.
5. **Antibiotics only work on bacteria.** Unnecessary use creates resistance.
6. **Vaccines and mutation:** vaccines create memory, and microbes can escape it through mutation (why there's a new flu shot every year).

Pre/post test: 2 questions per goal, in English, written with the biology teacher.

---

## 18. Experiment (summary)

- **Participants:** 9th graders who haven't studied the topic in depth yet.
- **Permissions:** MEB research permit and parent consent forms. To be discussed with the advisor teacher right away.
- **Groups:** randomly split into a **game group** (`G-` codes) and a **lesson group** (`L-` codes, textbook or video for the same time).
- **Flow:** pre-test, then intervention, then post-test. Optional: a delayed test 1 week later and a short enjoyment survey.
- **Analysis:** compare score gains between the two groups, plus in-game behavior data.
- **Time:** plan for one 30–35 minute run per student, about one class period. *(Open: confirm with the advisor teacher.)*

---

## 19. Development order

The first version of everything is built (section 23). The redesign continues **one route at a time, finished end to end, published after each one**:

1. **Flu** (the template for the rest): settle the timing, check speed, review.
2. **Norovirus**
3. **Salmonella**
4. **Staphylococcus**
5. **Malaria**
6. **Tuberculosis, rabies, MRSA**
7. **Flu defense map** in the new shape
8. **Tests on school computers**, then the biology teacher's review of all texts

Each route needs: an organ-shaped map, three acts, its main mechanic, a mutation tree, its own cards and news lines, and its lines in `docs/biology_to_check.md`.

*Paused as of 15 December. With the deadline on 4 January, the team should decide how many routes get the full treatment (section 21).*

---

## 20. Left to the builder (Claude Code)
- All numeric values (health, damage, speeds, thresholds, day length, production rates).
- Code architecture and scene structure (following the contracts in section 15).
- Unit AI details and pathfinding method.
- Data export method.
- Map design details (following the obstacles in section 10).

## 21. Open questions (the team will answer)
1. **What changes now?** Building is paused. Which parts of this plan stay, and which change?
2. **How many routes** get the 30–35 minute version before 4 January? The rest could stay as they are.
3. **Flu timing:** nobody has timed a real run yet. How long does one take, and where is it too easy, too hard or confusing?
4. **Unlocks:** with 30-minute runs, rabies (win all 5 routes) takes 2.5 hours or more. Keep the conditions?
5. **"Fast and furious"** (under 5 minutes): what should the new time be?
6. **Biology check** of `docs/biology_to_check.md`, and the teacher's review of all in-game text.
7. **Thematic area, permits and class time**, with the advisor teacher.
8. **Working title.**

## 22. Biology accuracy checklist
Ask for every new mechanic:
- [ ] Does this rule match real biology?
- [ ] Could the player learn something wrong from it?
- [ ] Has the text been checked by the biology teacher?
- [ ] Is a sensitive topic (death, serious illness) handled with an appropriate tone?

---

## 23. Where the game stands (15 December 2026)

**Playable at** https://therealegolas.github.io/BioDefenders/

| Part | State |
|---|---|
| Throwing, whistle, regions, retreat, immune system | Built |
| Flu route, new design | Built and published. Timing not settled; no full review yet |
| Norovirus, salmonella, staph, malaria | Built in the old short version with rectangular maps |
| Tuberculosis, rabies, MRSA | Built in the old short version |
| Sepsis route, records, achievements, encyclopedia, doctor's report | Built |
| Defense mode: flu and salmonella | Built on the old maps |
| Data logging and "Download results" | Built |
| New maps, acts and mutation trees for the other routes | Planned |
| Biology check and teacher review | Not done |

**Flu timing so far:** a test bot won the current version in 11.3 and 14 minutes. The goal for the bot was 18–24, because it plays much better than a person. The bot only gives a rough idea; a real timed run is the true check.

**Ideas we dropped:** the survivor-like game (v1), blocking the vaccine (wrong and could look anti-vaccine), the latent flu virus, an E ability for viruses, and cancer (shelved).

**Other files:** `docs/decisions.md` (builder's choices in detail), `docs/biology_to_check.md` (facts to check), `docs/contracts.md` (how the code parts fit together).
