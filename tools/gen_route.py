"""Generates the route map scenes from the layouts below.
    python3 tools/gen_route.py            # all routes
    python3 tools/gen_route.py food       # one route
Layout numbers are hand-tuned; cells are placed on a jittered grid with a fixed seed,
so regenerating gives the same map. Edit the dicts, rerun, and the .tscn is rewritten.
Region modes: 0 = CELLS (viruses infect cells), 1 = COLONY (bacteria settle), 2 = TRANSIT (cross it)."""
import os
import random
import sys

H = 720
SEP = 64
GAP_TOP, GAP_BOTTOM = 300, 420

ROUTES = {
    "droplet": dict(
        scene="maps/droplet/droplet_route.tscn", title="Droplet route (flu)", seed=7,
        swarm="res://config/red/swarm_flu.tres", body="res://config/blue/body_flu.tres", commander_stats="res://config/red/commander_flu.tres",
        upgrades=["unlock_mutant", "faster_replication"],
        regions=[
            dict(id="nose", name="Nose", w=960, mode=0, cells=12, residents=1, airway=True, floor=(0.97, 0.80, 0.78),
                 mucus=[((560, 560), (240, 130), (-28, 0)), ((330, 150), (200, 110), (-28, 0))],
                 obstacles=[((250, 470), (70, 40)), ((700, 230), (50, 90))],
                 spawns=[(480, 24), (700, 696)], rally=(120, 360)),
            dict(id="throat", name="Throat", w=880, mode=0, cells=18, residents=2, airway=True, floor=(0.95, 0.72, 0.72),
                 mucus=[((300, 180), (200, 150), (0, 30)), ((640, 560), (220, 140), (0, 30))],
                 obstacles=[((450, 360), (60, 120)), ((200, 600), (90, 36))],
                 spawns=[(440, 24), (440, 696), (840, 120)], rally=(70, 360)),
            dict(id="lungs", name="Lungs", w=1280, mode=0, cells=26, residents=3, airway=True, floor=(0.96, 0.82, 0.86),
                 mucus=[((200, 360), (200, 200), (-30, 0))],
                 obstacles=[((520, 200), (80, 50)), ((760, 520), (60, 60)), ((1040, 260), (50, 110)), ((420, 600), (100, 34))],
                 spawns=[(420, 24), (820, 696), (1250, 360), (1000, 24)], rally=(70, 360)),
        ]),
    "food": dict(
        scene="maps/food/food_route.tscn", title="Food route (salmonella)", seed=11,
        swarm="res://config/red/swarm_salmonella.tres", body="res://config/blue/body_food.tres", commander_stats="res://config/red/commander_salmonella.tres",
        upgrades=["unlock_toxin", "unlock_biofilm", "thicker_capsule", "faster_division"],
        regions=[
            dict(id="mouth", name="Mouth", w=760, mode=2, transit=10, exit=(600, 280, 150, 160), residents=1, floor=(0.93, 0.62, 0.64),
                 obstacles=[((300, 200), (60, 40)), ((380, 520), (80, 40))], spawns=[(380, 24), (380, 696)], rally=(110, 360)),
            dict(id="stomach", name="Stomach", w=960, mode=2, transit=10, exit=(800, 280, 150, 160), residents=1, floor=(0.95, 0.85, 0.7),
                 acid=[((300, 200), (300, 260)), ((300, 560), (300, 220)), ((640, 360), (220, 520))],
                 obstacles=[((150, 360), (40, 100))], spawns=[(480, 24), (480, 696)], rally=(70, 360)),
            dict(id="small_intestine", name="Small intestine", w=1100, mode=1, colony=16, good=6, residents=2, floor=(0.93, 0.75, 0.66),
                 obstacles=[((300, 180), (40, 120)), ((560, 540), (40, 120)), ((820, 180), (40, 120))],
                 spawns=[(400, 24), (700, 696), (1060, 120)], rally=(70, 360)),
            dict(id="large_intestine", name="Large intestine", w=1200, mode=1, colony=22, good=14, residents=2, floor=(0.88, 0.7, 0.62),
                 obstacles=[((360, 360), (60, 160)), ((760, 200), (90, 40)), ((900, 560), (90, 40))],
                 spawns=[(500, 24), (900, 696), (1160, 360)], rally=(70, 360)),
        ]),
    "hands": dict(
        scene="maps/hands/hands_route.tscn", title="Dirty hands route (norovirus)", seed=23,
        swarm="res://config/red/swarm_norovirus.tres", body="res://config/blue/body_hands.tres", commander_stats="res://config/red/commander_norovirus.tres",
        upgrades=["unlock_noro_mutant", "faster_replication"],
        events=dict(script="res://maps/hands/hand_events.gd", props={}),
        regions=[
            dict(id="hand", name="Hand", w=900, mode=2, transit=8, exit=(740, 270, 150, 180), residents=0, outside=True, floor=(0.96, 0.84, 0.74),
                 obstacles=[((260, 220), (140, 26)), ((260, 500), (140, 26)), ((520, 360), (30, 140))], spawns=[(450, 24)], rally=(110, 360)),
            dict(id="mouth", name="Mouth", w=700, mode=2, transit=8, exit=(540, 280, 150, 160), residents=1, floor=(0.93, 0.62, 0.64),
                 obstacles=[((300, 200), (60, 40)), ((330, 520), (80, 40))], spawns=[(350, 24), (350, 696)], rally=(70, 360)),
            dict(id="stomach", name="Stomach", w=900, mode=2, transit=8, exit=(740, 280, 150, 160), residents=1, floor=(0.95, 0.85, 0.7),
                 acid=[((300, 200), (300, 260)), ((300, 560), (300, 220)), ((600, 360), (200, 520))], acid_card="acid_resistant",
                 obstacles=[((150, 360), (40, 100))], spawns=[(450, 24), (450, 696)], rally=(70, 360)),
            dict(id="small_intestine", name="Small intestine", w=1280, mode=0, cells=24, residents=3, floor=(0.93, 0.75, 0.66),
                 obstacles=[((320, 180), (40, 120)), ((620, 540), (40, 120)), ((920, 180), (40, 120))],
                 spawns=[(420, 24), (820, 696), (1250, 360)], rally=(70, 360)),
        ]),
    "wound": dict(
        scene="maps/wound/wound_route.tscn", title="Wound route (staphylococcus)", seed=31,
        swarm="res://config/red/swarm_staph.tres", body="res://config/blue/body_wound.tres", commander_stats="res://config/red/commander_staph.tres",
        upgrades=["unlock_toxin", "unlock_biofilm", "faster_division"],
        events=dict(script="res://maps/wound/wound_events.gd", props={"vessel_rect": "Rect2(600, 0, 44, 720)"}),
        regions=[
            dict(id="skin", name="Skin", w=900, mode=2, transit=10, exit=(740, 250, 150, 220), residents=0, good=5, floor=(0.95, 0.8, 0.7),
                 obstacles=[((300, 230), (90, 30)), ((420, 520), (90, 30))], spawns=[(450, 24), (450, 696), (860, 120)], rally=(110, 360)),
            dict(id="subcutaneous", name="Under the skin", w=1100, mode=1, colony=18, residents=2, floor=(0.96, 0.86, 0.6),
                 obstacles=[((300, 200), (70, 70)), ((380, 560), (70, 70)), ((880, 300), (60, 140))],
                 spawns=[(300, 24), (850, 696), (1060, 120)], rally=(70, 360)),
            dict(id="lymph_node", name="Lymph node", w=1100, mode=1, colony=24, residents=4, floor=(0.9, 0.82, 0.86),
                 obstacles=[((400, 260), (90, 90)), ((700, 480), (90, 90))],
                 spawns=[(300, 24), (550, 696), (1060, 360), (800, 24)], rally=(70, 360)),
        ]),
    "mosquito": dict(
        scene="maps/mosquito/mosquito_route.tscn", title="Mosquito route (malaria)", seed=41,
        swarm="res://config/red/swarm_plasmodium.tres", body="res://config/blue/body_mosquito.tres", commander_stats="res://config/red/commander_plasmodium.tres",
        upgrades=["faster_cycle"],
        extra_ext={"rbc_healthy": ("Resource", "res://config/global/healthy_rbc.tres"), "rbc_infected": ("Resource", "res://config/global/infected_rbc.tres")},
        regions=[
            dict(id="blood", name="Blood", w=1000, mode=2, transit=7, exit=(840, 270, 150, 180), residents=0, floor=(0.72, 0.28, 0.3),
                 mucus=[((300, 180), (420, 140), (45, 0)), ((300, 540), (420, 140), (45, 0)), ((640, 360), (260, 200), (45, 0))],
                 mucus_props={"card_id": '&"blood_flow"', "slow": "1.0", "fill_color": "Color(0.9, 0.35, 0.35, 0.25)", "line_color": "Color(1, 0.75, 0.75, 0.7)"},
                 obstacles=[], spawns=[(500, 24), (500, 696)], rally=(110, 360)),
            dict(id="liver", name="Liver", w=900, mode=0, cells=8, residents=2, keep=True, silent=True, floor=(0.78, 0.55, 0.45),
                 cell_props={"tissue": '&"liver"', "look": "1", "incubation_override": "12.0"},
                 obstacles=[((350, 200), (60, 60)), ((650, 520), (60, 60))], spawns=[(500, 24), (960, 360)], rally=(70, 360)),
            dict(id="red_blood_cells", name="Red blood cells", w=1200, mode=0, cells=30, residents=2, floor=(0.8, 0.42, 0.42),
                 cell_props={"tissue": '&"rbc"', "look": "2", "incubation_override": "9.0", "regrow_override": "8.0", "healthy_stats": "EXT:rbc_healthy", "infected_stats": "EXT:rbc_infected"},
                 mucus=[((600, 360), (1000, 120), (25, 0))],
                 mucus_props={"card_id": '&"blood_flow"', "slow": "1.0", "fill_color": "Color(0.9, 0.35, 0.35, 0.2)", "line_color": "Color(1, 0.75, 0.75, 0.6)"},
                 obstacles=[((400, 180), (60, 40)), ((800, 560), (60, 40))], spawns=[(300, 24), (900, 696), (1160, 360)], rally=(70, 360)),
        ]),
}

# Secret diseases (design doc 13.1).
_drop = ROUTES["droplet"]["regions"]
ROUTES["tuberculosis"] = dict(
    scene="maps/tuberculosis/tuberculosis_route.tscn", title="Tuberculosis (secret)", seed=53,
    swarm="res://config/red/swarm_tb.tres", body="res://config/blue/body_tb.tres", commander_stats="res://config/red/commander_tb.tres",
    upgrades=["faster_division"],
    regions=[
        dict(_drop[0], mode=2, transit=10, exit=(800, 280, 150, 160), cells=0),
        dict(_drop[1], mode=2, transit=10, exit=(720, 280, 150, 160), cells=0),
        dict(_drop[2], mode=1, colony=22, cells=0, residents=4),
    ])
ROUTES["rabies"] = dict(
    scene="maps/rabies/rabies_route.tscn", title="Rabies (secret)", seed=61,
    swarm="res://config/red/swarm_rabies.tres", body="res://config/blue/body_rabies.tres", commander_stats="res://config/red/commander_rabies.tres",
    upgrades=["faster_replication"],
    events=dict(script="res://maps/rabies/rabies_events.gd", props={}),
    regions=[
        dict(id="bite", name="Bite wound", w=900, mode=0, cells=10, residents=1, floor=(0.85, 0.5, 0.5),
             obstacles=[((300, 220), (80, 40)), ((420, 520), (80, 40))], spawns=[(450, 24), (450, 696)], rally=(110, 360)),
        dict(id="nerve", name="Nerve", w=1300, mode=2, transit=8, exit=(1140, 290, 150, 140), residents=0, privileged=True, floor=(0.92, 0.86, 0.62),
             obstacles=[((650, 130), (1300, 260)), ((650, 590), (1300, 260))],
             mucus=[((650, 360), (1100, 190), (0, 0))],
             mucus_props={"card_id": '&"nerve"', "slow": "0.6", "fill_color": "Color(1, 0.95, 0.6, 0.18)", "line_color": "Color(0.8, 0.7, 0.3, 0.6)"},
             spawns=[(650, 360)], rally=(70, 360)),
        dict(id="spinal_cord", name="Spinal cord", w=900, mode=0, cells=12, residents=0, privileged=True, floor=(0.9, 0.82, 0.7),
             obstacles=[((450, 200), (300, 30)), ((450, 520), (300, 30))], spawns=[(450, 360)], rally=(70, 360)),
        dict(id="brain", name="Brain", w=1100, mode=0, cells=18, residents=1, privileged=True, floor=(0.93, 0.78, 0.8),
             obstacles=[((350, 250), (70, 70)), ((750, 470), (70, 70))], spawns=[(550, 24)], rally=(70, 360)),
    ])
ROUTES["superbug"] = dict(ROUTES["wound"], scene="maps/superbug/superbug_route.tscn", title="Superbug MRSA (secret)",
    swarm="res://config/red/swarm_mrsa.tres", body="res://config/blue/body_superbug.tres", commander_stats="res://config/red/commander_mrsa.tres")


## Defense mode (design doc 14): which routes, and where the infection starts.
DEFENSE = {"droplet": 0, "food": 2}


def generate(key, defense=False):
    cfg = ROUTES[key]
    random.seed(cfg["seed"])
    regions = cfg["regions"]
    x = 0
    for r in regions:
        r["x"] = x
        x += r["w"] + SEP
    total_w = regions[-1]["x"] + regions[-1]["w"]
    ext = []

    def res(t, p):
        ext.append((t, p))
        return len(ext)

    R = dict(route=res("Script", "res://regions/route.gd"), region=res("Script", "res://regions/region.gd"),
             rules=res("Resource", "res://config/global/region_rules.tres"), cell=res("PackedScene", "res://regions/host_cell.tscn"),
             wall=res("Script", "res://maps/test/wall.gd"), gate=res("Script", "res://regions/gate.gd"),
             mucus=res("Script", "res://regions/mucus_zone.gd"), acid=res("Script", "res://regions/damage_zone.gd"),
             commander=res("PackedScene", "res://red/commander/commander.tscn"), cstats=res("Resource", cfg["commander_stats"]),
             swarm=res("Script", "res://red/swarm/swarm_manager.gd"), swarm_cfg=res("Resource", cfg["swarm"]),
             unit=res("PackedScene", "res://red/units/unit.tscn"), body=res("Script", "res://blue/body_director.gd"),
             body_cfg=res("Resource", cfg["body"]), immune=res("PackedScene", "res://blue/immune_unit.tscn"),
             shop=res("Script", "res://red/mutations/mutation_shop.gd"), upgrade=res("Script", "res://red/mutations/mutation_upgrade.gd"),
             match=res("Script", "res://game/match_controller.gd"), teaching=res("Script", "res://ui/teaching/teaching_director.gd"),
             tutorial=res("Script", "res://ui/teaching/tutorial_hints.gd"), hud=res("Script", "res://ui/hud/game_hud.gd"),
             vessel=res("Script", "res://maps/droplet/blood_vessel.gd"))
    if defense:
        R.update(general=res("Resource", "res://config/defense/general.tres"), immune_cfg=res("Resource", "res://config/defense/swarm_immune.tres"),
                 pathogen_ai=res("Script", "res://game/pathogen_ai.gd"), defense=res("Script", "res://game/defense_controller.gd"))
    if "events" in cfg and not defense:
        R["events"] = res("Script", cfg["events"]["script"])
    for name, (t, path) in cfg.get("extra_ext", {}).items():
        R[name] = res(t, path)
    ups = [res("Resource", f"res://config/red/upgrades/{u}.tres") for u in cfg["upgrades"]]
    global R_ids
    R_ids = R
    out = ["[gd_scene format=3]", ""] + [f'[ext_resource type="{t}" path="{p}" id="{i}"]' for i, (t, p) in enumerate(ext, 1)] + [""]

    def E(k):
        return f'ExtResource("{R[k]}")'

    def V(x, y):
        return f"Vector2({x}, {y})"

    def node(name, typ=None, parent=None, inst=None, paths=None, **props):
        head = f'[node name="{name}"'
        if typ:
            head += f' type="{typ}"'
        if parent is not None:
            head += f' parent="{parent}"'
        if paths:
            head += ' node_paths=PackedStringArray(' + ", ".join(f'"{p}"' for p in paths) + ')'
        if inst:
            head += f' instance=ExtResource("{inst}")'
        out.append(head + "]")
        out.extend(f"{k} = {v}" for k, v in props.items())
        out.append("")

    node(key.capitalize() + "Route", "Node2D")
    node("Walls", "Node2D", ".")

    def wall(name, cx, cy, w, h, blocks):
        node(name, "StaticBody2D", "Walls", position=V(cx, cy), script=E("wall"), size=V(w, h), blocks_throws="true" if blocks else "false")

    wall("Top", total_w / 2, -16, total_w + 64, 32, True)
    wall("Bottom", total_w / 2, H + 16, total_w + 64, 32, True)
    wall("Left", -16, H / 2, 32, H + 64, True)
    wall("Right", total_w + 16, H / 2, 32, H + 64, True)
    for i, r in enumerate(regions[:-1]):
        sx = r["x"] + r["w"] + SEP / 2
        wall(f"Edge{i}Upper", sx, GAP_TOP / 2, SEP, GAP_TOP, True)
        wall(f"Edge{i}Lower", sx, (GAP_BOTTOM + H) / 2, SEP, H - GAP_BOTTOM, True)
    for r in regions:
        for j, ((cx, cy), (w, h)) in enumerate(r.get("obstacles", [])):
            wall(f'{r["name"].replace(" ", "")}Obstacle{j}', r["x"] + cx, cy, w, h, False)

    node("Route", "Node2D", ".", y_sort_enabled="true", script=E("route"), route_id=f'&"{key}"', display_name=f'"{cfg["title"]}"')
    node("Regions", "Node2D", "Route", y_sort_enabled="true")
    for r in regions:
        rname = r["name"].replace(" ", "")
        rp = f"Route/Regions/{rname}"
        props = dict(position=V(r["x"], 0), y_sort_enabled="true", script=E("region"), region_id=f'&"{r["id"]}"',
                     display_name=f'"{r["name"]}"', size=V(r["w"], H), rules=E("rules"), is_airway="true" if r.get("airway") else "false",
                     resident_macrophages=str(r["residents"]), floor_color="Color(%s, %s, %s, 1)" % r["floor"], control_mode=str(r["mode"]),
                     outside_body="true" if r.get("outside") else "false", good_bacteria=str(r.get("good", 0)),
                     keep_when_captured="true" if r.get("keep") else "false", silent_infection="true" if r.get("silent") else "false",
                     immune_privileged="true" if r.get("privileged") else "false")
        if r["mode"] == 1:
            props.update(required_colony=str(r["colony"]))
        if r["mode"] == 2:
            ex = r["exit"]
            props.update(required_transit=str(r["transit"]), exit_rect=f"Rect2({ex[0]}, {ex[1]}, {ex[2]}, {ex[3]})")
        node(rname, "Node2D", "Route/Regions", **props)
        node("Rally", "Marker2D", rp, position=V(*r["rally"]))
        node("Spawns", "Node2D", rp)
        for k, s in enumerate(r["spawns"]):
            node(f"Vessel{k}", "Marker2D", f"{rp}/Spawns", position=V(*s), script=E("vessel"))
        node("Cells", "Node2D", rp, y_sort_enabled="true")
        blocked = [((cx, cy), max(w, h) / 2 + 22) for (cx, cy), (w, h) in r.get("obstacles", [])]
        blocked += [((cx, cy), max(w, h) / 2 + 10) for (cx, cy), (w, h), _ in r.get("mucus", [])]
        blocked += [(s, 40) for s in r["spawns"]] + [(r["rally"], 90), ((0, 360), 80), ((r["w"], 360), 80)]
        placed, tries = [], 0
        while len(placed) < r.get("cells", 0) and tries < 5000:
            tries += 1
            x = random.uniform(50, r["w"] - 50)
            y = random.uniform(60, H - 50)
            if any(((x - bx) ** 2 + (y - by) ** 2) ** 0.5 < rad for (bx, by), rad in blocked):
                continue
            if any(((x - px) ** 2 + (y - py) ** 2) ** 0.5 < 46 for px, py in placed):
                continue
            placed.append((round(x), round(y)))
        cell_props = {k: (E(v[4:]) if str(v).startswith("EXT:") else v) for k, v in r.get("cell_props", {}).items()}
        for k, (x, y) in enumerate(placed):
            node(f"Cell{k}", None, f"{rp}/Cells", inst=str(R["cell"]), position=V(x, y), **cell_props)
            if "healthy_stats" in cell_props:
                node("Combatant", None, f"{rp}/Cells/Cell{k}", stats=cell_props["healthy_stats"])
    node("Gates", "Node2D", "Route")
    for i, r in enumerate(regions[:-1]):
        sx = r["x"] + r["w"] + SEP / 2
        node(f"Gate{i}", "StaticBody2D", "Route/Gates", position=V(sx, (GAP_TOP + GAP_BOTTOM) / 2), script=E("gate"),
             size=V(SEP, GAP_BOTTOM - GAP_TOP), from_index=str(i))
    node("Hazards", "Node2D", "Route", z_index="-5")
    for r in regions:
        rname = r["name"].replace(" ", "")
        for j, ((cx, cy), (w, h), (fx, fy)) in enumerate(r.get("mucus", [])):
            node(f"{rname}Mucus{j}", "Area2D", "Route/Hazards", position=V(r["x"] + cx, cy), script=E("mucus"), size=V(w, h), flow=V(fx, fy),
                 **r.get("mucus_props", {}))
        for j, ((cx, cy), (w, h)) in enumerate(r.get("acid", [])):
            node(f"{rname}Acid{j}", "Area2D", "Route/Hazards", position=V(r["x"] + cx, cy), script=E("acid"), size=V(w, h), damage_per_second="1.2",
                 card_id=f'&"{r.get("acid_card", "acid")}"')
    if "events" in cfg and not defense:
        node("Events", "Node2D", "Route", script=E("events"), **cfg["events"]["props"])
    if defense:
        _defense_nodes(cfg, regions, DEFENSE[key], node, E, V)
        path = f"maps/defense/{key}_defense.tscn"
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w") as f:
            f.write("\n".join(out))
        print(key, "defense ->", path)
        return
    start = regions[0]["rally"]
    node("Commander", None, "Route", inst=str(R["commander"]), paths=["swarm"], position=V(start[0] - 20, start[1]), swarm='NodePath("../../Swarm")')
    node("Combatant", None, "Route/Commander", stats=E("cstats"))
    node("Swarm", "Node", ".", paths=["commander", "unit_parent"], script=E("swarm"), config=E("swarm_cfg"), unit_scene=E("unit"),
         commander='NodePath("../Route/Commander")', unit_parent='NodePath("../Route")')
    node("Body", "Node", ".", paths=["route", "swarm", "unit_parent"], script=E("body"), config=E("body_cfg"), unit_scene=E("immune"),
         route='NodePath("../Route")', swarm='NodePath("../Swarm")', unit_parent='NodePath("../Route")')
    node("Shop", "Node", ".", paths=["swarm"], script=E("shop"), swarm='NodePath("../Swarm")',
         upgrades=f'Array[ExtResource("{R["upgrade"]}")]([' + ", ".join(f'ExtResource("{u}")' for u in ups) + "])")
    node("Match", "Node", ".", paths=["route", "swarm", "director", "commander"], script=E("match"), route='NodePath("../Route")',
         swarm='NodePath("../Swarm")', director='NodePath("../Body")', commander='NodePath("../Route/Commander")')
    node("Teaching", "Node", ".", paths=["route"], script=E("teaching"), route='NodePath("../Route")')
    node("HUD", "CanvasLayer", ".", paths=["swarm", "route", "shop", "director"], script=E("hud"), swarm='NodePath("../Swarm")',
         route='NodePath("../Route")', shop='NodePath("../Shop")', director='NodePath("../Body")')
    node("Tutorial", "Node", ".", paths=["hud", "commander"], script=E("tutorial"), hud='NodePath("../HUD")', commander='NodePath("../Route/Commander")')
    os.makedirs(os.path.dirname(cfg["scene"]), exist_ok=True)
    with open(cfg["scene"], "w") as f:
        f.write("\n".join(out))
    print(key, "->", cfg["scene"])


def _defense_nodes(cfg, regions, start_index, node, E, V):
    first = regions[start_index]
    start = (first["x"] + first["rally"][0] + 20, first["rally"][1])
    node("Commander", None, "Route", inst=str(R_ids["commander"]), paths=["swarm"], position=V(*start), swarm='NodePath("../../Swarm")')
    node("Combatant", None, "Route/Commander", stats=E("general"), team="1")
    node("PathogenCommander", None, "Route", inst=str(R_ids["commander"]), paths=["swarm"], position=V(-5000, -5000), swarm='NodePath("../../PathogenSwarm")')
    node("Combatant", None, "Route/PathogenCommander", stats=E("cstats"))
    node("Swarm", "Node", ".", paths=["commander", "unit_parent"], script=E("swarm"), config=E("immune_cfg"), unit_scene=E("unit"), is_pathogen="false",
         commander='NodePath("../Route/Commander")', unit_parent='NodePath("../Route")')
    node("PathogenSwarm", "Node", ".", paths=["commander", "unit_parent"], script=E("swarm"), config=E("swarm_cfg"), unit_scene=E("unit"),
         commander='NodePath("../Route/PathogenCommander")', unit_parent='NodePath("../Route")')
    node("Pathogen", "Node", ".", paths=["route", "swarm"], script=E("pathogen_ai"), route='NodePath("../Route")', swarm='NodePath("../PathogenSwarm")',
         start_region=str(start_index))
    node("Defense", "Node", ".", paths=["route", "swarm", "pathogen", "general"], script=E("defense"), route='NodePath("../Route")', swarm='NodePath("../Swarm")',
         pathogen='NodePath("../Pathogen")', general='NodePath("../Route/Commander")', body=E("body_cfg"), resident_scene=E("immune"))
    node("Teaching", "Node", ".", paths=["route"], script=E("teaching"), route='NodePath("../Route")')
    node("HUD", "CanvasLayer", ".", paths=["swarm", "route"], script=E("hud"), swarm='NodePath("../Swarm")', route='NodePath("../Route")')


for k in (sys.argv[1:] or ROUTES.keys()):
    generate(k)
    if k in DEFENSE:
        generate(k, defense=True)
