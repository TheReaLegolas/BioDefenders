# Decisions log

Detail behind `design.md`, which is the main document (v3 includes these decisions). The biology teacher should still review
every in-game text in `config/texts/en.json`.

## Decided by Kaan

| Topic | Decision |
|---|---|
| Engine | Godot 4.8, base resolution 960×540 |
| Whistle | Grows around the commander while held |
| Throwing | Units fly over low obstacles; region edges block throws |
| Unit cap | About 100 pathogens (builder set 55 on the new flu route) |
| Run length | 30–35 minutes for one run, not the whole game; three acts; organ-shaped maps; one main mechanic and a mutation tree per route |
| Building | Paused on 15 December 2026 |
| Q attack | In from step 1 |
| Ownership | Kaan asked Claude Code to build both halves (section 15's split is on hold) |
| Malaria forms (10.5) | Sporozoite (fast, infects only liver cells) → liver stage (hidden, no immune response) → merozoite (bursts out, infects red blood cells). Map: Blood → Liver → Red blood cells |
| Flu latent virus | Dropped: influenza doesn't cause latent infections. Flu forms: normal + mutant |
| Virus E ability | None. Mutation isn't something a virus does on command; the mutant form already teaches antigen change. Bacteria: E = build biofilm |
| DRAFT items | Approved to build: defense mode (14), Superbug (13.1), other achievements (13.3), sepsis visual hint (11) |

## Builder's choices (section 20: left to the builder; tell us if any feel wrong)

**Front line and losing (section 7)**
- The front region is the first one not yet captured. It's captured at 100% control.
- Control for cell regions = infected cells ÷ 70% of the region's cells (80% on the new flu route).
- If the front region had a foothold (≥10% control) and falls to 0%, the army retreats to the previous region.
- A captured region below 30% control is lost; regions beyond it are cleared by the body.
- Losing the first region, or losing the whole army (no units, no infected cells), ends the match.
- Regions you only cross (mouth, stomach, hand, skin, blood) and the malaria liver stage can't be lost once taken.

**Biology rules in the code**
- Infected cells can only be destroyed by killer T cells. Healthy cells take no damage.
- Antibodies match on antigen: a mismatched antigen (the mutant) takes only 20% damage.
- Antibiotics: damage every bacterium (good gut bacteria too), zero effect on viruses. No antibiotic event on the malaria route.
- Adaptive immunity: killer T and helper T from day 5, B cells from day 6. Fever from day 2 or 3, depending on the route.
- Bacteria don't need host cells: left alone in a colony region they settle and divide by binary fission. They can't settle on top of good gut bacteria.
- Staphylococci have no flagella (no long throw). Norovirus resists stomach acid.
- The hand's skin surface has no immune cells. Hand washing removes most (70%) of the pathogens on the hand.
- Infected red blood cells can't be killed by killer T cells (no MHC I); phagocytes can remove them (the spleen's job).
- A cell burst open by the malaria parasite counts toward control until the body replaces it.
