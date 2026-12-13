# Pathogen Commander — Game Design Document (v2)

*Working title. Team: **Kaan Koçak** + **Çağan**. Date: 13 December 2026. TÜBİTAK 2204-A application deadline: **4 January 2027**.*
*This document replaces the immune-system survivor-like idea (v1). v1 is cancelled.*

---

## 0. Reading notes for Claude Code

Keep this file in the repo as `docs/design.md`. Read it at the start of every session, before writing code.

**Mandatory rules:**
1. **Biological accuracy.** Visuals can be invented (spear-carrying virus soldiers, cartoon style), but **rules must match real biology**: what affects what, what reproduces where, what recognizes what. If a mechanic would be biologically wrong, ask the team before implementing it. Never invent your own biological rule.
2. **No reading tutorial.** The game must not teach through text screens that explain the lesson. Teaching happens through game rules and short texts that never pause the game (see section 12).
3. **Ownership.** See the table in section 15. If a change is needed in the other person's files, say so; don't edit them.
4. Sections marked **"DRAFT"** are not yet approved by the team. Confirm with the team before implementing them.
5. All in-game text is in **English**. Our school teaches biology in English, and testers know the terms in English.

---

## 1. Game summary

The player is the **commander of a pathogen army** (🔴 red team). They enter a person's body through a chosen **transmission route** (sneeze, dirty hands, spoiled food, wound, mosquito bite). They fight the body's **immune system** (🔵 blue team) **region by region**. If they capture every region, the person gets sick and the player wins.

- **Genre:** Pikmin-style action-strategy. The player is a commander who runs around the field personally. The army follows them, the player **throws** units at targets, **recalls** them with a whistle, and fights personally when needed.
- **Look:** The Escapists style: **2D, top-down at a slight angle (3/4), pixel art.**
- **One match:** 25–30+ minutes. One body, one transmission route.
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

## 5. Controls (draft, adjustable later)

| Key | Action |
|---|---|
| **WASD** | Move the commander. The army follows. |
| **Mouse** | Aiming cursor |
| **Left click** | **Throw** one unit of the selected form to the cursor position |
| **Right click (hold)** | **Whistle:** a growing circle opens around the commander; units inside return to the commander |
| **1 / 2 / 3 / 4** | Select which unit form to throw |
| **Q** | Commander's own attack (melee, spear) |
| **E** | Commander's special ability (depends on the microbe, see section 8) |
| **Tab** | Region map / front-line status |
| **Esc** | Pause |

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
Pushed back into the entry region → YOU LOSE (start over)
(Secret: sepsis route → instant finish, see section 11)
```

---

## 7. Region and front-line system

### 7.1 Structure
- Each transmission route is a chain of **sequential regions** (e.g. Nose → Throat → Lungs).
- Each region is its own play area, connected to the next by narrow passages.
- Region states: **Enemy** (body-controlled), **Contested** (fighting ongoing), **Captured** (player-controlled).

### 7.2 Capturing a region
- Each region has a **control bar** (0–100%).
- Control rises by **capturing body cells** (viruses) or by **settling and multiplying in the region** (bacteria, parasites).
- Control falls as immune units destroy captured cells.
- **At 100% control**, the region is captured and the passage to the next region opens.
- *(Left to the builder: a region could also have a "core" objective, e.g. a lymph node in the lungs.)*

### 7.3 Automatic retreat (team decision: automatic)
- While the player attacks the front region, the body counterattacks.
- **If the player's control in the front region drops below a threshold** (e.g. 0%), the region is lost.
- When lost, **all units automatically retreat to the previous region**, and so does the commander. The retreat should be felt through a short cinematic or screen effect ("Retreat!").
- The body then **attacks the previous region too.** The player defends while growing stronger and preparing a counterattack.
- **Being pushed back into the entry region = game over.**

### 7.4 Preventing ping-pong (no endless back-and-forth)
- **The body grows stronger over time.** There's a "day" counter (in-game time). In the first days there's only innate defense (macrophages, neutrophils). After a few days **adaptive immunity** (antibodies, T cells) kicks in. *(Biologically accurate: adaptive immunity develops within a few days.)* A stalling player loses, which also fits the record system.
- **The player also gains while retreating:** factories in held regions keep producing, and time spent defending earns **mutation points** (see 8.4).

---

## 8. Red team: commander and units

### 8.1 Pikmin mechanics (shared by all microbes)
- **Follow:** units attached to the commander roam behind them as a swarm.
- **Throw:** one unit of the selected form flies in an arc to the cursor. Where it lands, it automatically heads for the nearest valid target: attacks an enemy, captures a cell or settles.
- **Whistle:** a circle that grows while right click is held. All units inside return to the commander.
- **Losses are permanent.** A dead unit doesn't come back; new ones must be produced.
- **Unit counts** are shown on screen (in swarm / in field / total).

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
| Latent virus | Sleeps in a cell, then suddenly wakes up. Ambush unit | Latent infection |

**Bacteria forms (e.g. salmonella, staphylococcus):**
| Form | Role | Biological basis |
|---|---|---|
| Flagellated bacterium | Fast scout, thrown far | Movement by flagellum |
| Encapsulated bacterium | Tank. Hard for macrophages to swallow | Capsule hinders phagocytosis |
| Toxin-producing bacterium | Area damage, weakens body cells | Bacterial toxins |
| Biofilm | Static defensive structure. Critical during retreats | Biofilm formation |

**Parasite forms (malaria):** see section 10.5.

Not every form has to be available from the start. Forms can unlock during a match by capturing regions or with mutation points.

### 8.4 Mutation points
- Earned by capturing regions and by holding out on defense.
- Spent on unlocking and upgrading forms (e.g. "Thicker capsule": tanks become tougher).
- *(Accurate: microbes reproduce quickly, so they mutate quickly, and selection pressure favors resistant forms.)*

### 8.5 Commander
- The player character on the field: the "leader" version of the microbe (larger, distinct sprite).
- Melee attack (Q). Visually a spear; this is a visual choice, not a rule.
- Special ability (E), depends on the microbe. Examples: for viruses **"Mass mutation"** (hide from antibodies briefly), for bacteria **"Build biofilm"**.
- If the commander dies: respawns after a delay in the nearest captured region. The army has no commander meanwhile. *(Left to the builder.)*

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
| **Cough / sneeze** (global event, airways) | Ejects part of the units in the region | Reflex clearance |

### 9.2 Adaptive immunity: kicks in after a few "days"
| Unit | Behavior | Biological basis |
|---|---|---|
| **B cell / antibodies** | **Lock onto** a specific form, hitting it very hard and others weakly. **Can't recognize the mutant virus** form. | Antibodies are specific |
| **Killer T cell** | **Destroys captured (infected) cells**, meaning it targets your factories | Cytotoxic T cells |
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
- **Antibiotic:** "Doctor prescribed Ali antibiotics." Deals heavy damage to bacterial units. **Has no effect on viruses.** On virus routes the event happens and nothing changes; the news ticker shows this humorously. *(The key misconception: antibiotics don't work on viruses.)*

---

## 10. Transmission routes

Each route has **its own microbe** (team decision: education comes before freedom).

| # | Route | Microbe (type) | Region chain | Special obstacles | Prevention lesson |
|---|---|---|---|---|---|
| 1 | **Droplet** (sneeze, cough) | Flu virus (virus) | Nose → Throat → Lungs | Mucus + cilia, cough reflex | Masks, covering your mouth when coughing |
| 2 | **Dirty hands** (public transport, not washing hands) | Norovirus (virus) | Hand → Mouth → Stomach → Small intestine | Hand-washing hazard, stomach acid | Hand washing |
| 3 | **Food** (spoiled food) | Salmonella (bacterium) | Mouth → Stomach → Small intestine → Large intestine | Stomach acid, good gut bacteria | Food hygiene, proper cooking |
| 4 | **Wound** (cut) | Staphylococcus (bacterium) | Skin → Subcutaneous tissue → Lymph node | Clotting, neutrophil rush | Cleaning wounds |
| 5 | **Mosquito bite** | Malaria parasite (parasite) | Blood → Liver → Red blood cells | Blood flow drags you along | Protection from mosquitoes |

### 10.1 Droplet: flu (first route to build, the vertical slice)
- Entry: reaching the nose via a sneeze droplet (short entry animation).
- Forms: normal, mutant, latent virus.
- Special: mucus flow sweeps units back. The cough event ejects part of the units.

### 10.2 Dirty hands: norovirus
- First region "Hand": transfer from a public-transport handrail to the hand, then **the moment the person touches their face** opens a passage window. Meanwhile there's a **hand-washing** hazard: if water comes, units get washed away.
- After that, the stomach–intestine chain.

### 10.3 Food: salmonella
- Forms: flagellated, encapsulated, toxin-producing, biofilm.
- The stomach-acid region must be crossed quickly. In the intestine, a territory fight against good bacteria.
- The antibiotic event is genuinely dangerous here.

### 10.4 Wound: staphylococcus
- Entry through a cut. You must slip inside before clotting closes the passage.
- **The secret sepsis route is on this route** (see section 11).

### 10.5 Mosquito: malaria
The malaria parasite multiplies through its real life cycle:
- **Sporozoite:** enters the blood from the mosquito. Fast, rushes to the liver.
- **Liver stage:** multiplies secretly in liver cells.
- **Merozoite:** takes over red blood cells (factory logic).
- *(Form details to be settled between the builder and the team. Biology must be checked.)*

---

## 11. Secret sepsis route (the only secret fast finish)

- The game has **exactly one** secret fast finish: **sepsis** (blood poisoning).
- **Location:** the wound route (staphylococcus). There's a **blood vessel** in the subcutaneous tissue.
- If the player manages to get bacteria into the vessel, the infection **enters the bloodstream**, reaches the heart, and the game ends instantly: *"Ali was taken to intensive care: sepsis."*
- *(Real: sepsis is a life-threatening emergency where infection enters the blood and the body overreacts. Endocarditis is when bacteria in the blood settle on the heart valves.)*
- **No written hints are given.** *(DRAFT suggestion: the vessel could pulse faintly on the map. A locked "???" card with a heart silhouette could sit in the encyclopedia. Awaiting team approval.)*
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
| *(DRAFT)* Win a bacterial match where the antibiotic event happened | **Superbug** (antibiotic-resistant bacterium) | Antibiotics don't work on it *(real)* |

Cancer: **shelved.** Maybe added later as a separate mode (not contagious; it's the body's own cells; a sensitive topic).

### 13.2 Records
- **Fastest time to make the person sick**, per transmission route.
- Two categories: **Normal** / **Secret route** (sepsis).
- Record attempts are optional, for curious players.

### 13.3 Other achievements *(DRAFT; the builder and team can expand)*
Examples: "Win without retreating", "Win with only one form", "Infect a vaccinated patient".

---

## 14. Defense mode — ⚠️ DRAFT (not yet discussed with the team; confirm before implementing)

- **Unlock:** after the first win. Optional to play, but **it will be built by January 4** (team decision).
- **Player:** commander of the immune system (suggestion: a helper T cell "general").
- **Same Pikmin controls.** Army: macrophages, neutrophils, later B cells and killer T cells.
- **Same region and front-line system, from the other side.** The pathogen AI advances region by region; the player pushes it back.
- **Win:** clear all regions. **Lose:** the pathogen captures the final region.
- **Teaching decisions:**
  - **Medicine card (antibiotic):** very effective against bacteria, **zero effect on viruses.** Unnecessary use creates **resistant bacteria** and kills good gut bacteria.
  - **Fever:** slows enemies, but also tires the body (the player's health bar).
  - **Vaccine:** a pre-match option. Memory cells against the chosen microbe start ready.
- **Architecture suggestion:** attack and defense modes should use **the same systems** (units, regions, damage, Pikmin controls), with team and AI side as parameters. That way defense mode is mostly reuse.

---

## 15. Team and ownership — ⚠️ DRAFT suggestion (team will confirm)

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

---

## 19. Development order (playable at every step)

1. **Core Pikmin system:** commander movement, following swarm, throwing, whistle, camera, a simple test map.
2. **Region system:** control bar, cell capture and factory production, region capture, transitions between regions.
3. **Basic immune AI:** macrophage, neutrophil, counterattack waves.
4. **Automatic retreat, win/loss conditions, day counter.**
5. **Data logging and participant code.** Do this early; results depend on it.
6. **Droplet route (flu), fully finished:** 3 regions, 3 virus forms, mucus/cough, antibodies and killer T cells, news ticker, cards. **This is the first "vertical slice": a playable, testable game on its own.**
7. **Food route (salmonella):** bacteria forms, stomach acid, good bacteria, antibiotic event.
8. **Dirty hands, wound (including sepsis), mosquito routes.**
9. **Defense mode.**
10. **Secret diseases** (tuberculosis, rabies, superbug), **achievements, record board.**
11. **Encyclopedia, doctor's report, sound, juice, polish, web export tests** (try on school computers).

---

## 20. Left to the builder (Claude Code)
- All numeric values (health, damage, speeds, thresholds, day length, production rates).
- Code architecture and scene structure (following the contracts in section 15).
- Unit AI details and pathfinding method.
- Data export method.
- Map design details (following the obstacles in section 10).

## 21. Open questions (the team will answer)
- Defense mode details (section 14 is entirely a draft).
- Whether sepsis gets a visual hint (section 11).
- Malaria form details (10.5).
- Approval of the ownership table (section 15).
- Working title.

## 22. Biology accuracy checklist
Ask for every new mechanic:
- [ ] Does this rule match real biology?
- [ ] Could the player learn something wrong from it?
- [ ] Has the text been checked by the biology teacher?
- [ ] Is a sensitive topic (death, serious illness) handled with an appropriate tone?
