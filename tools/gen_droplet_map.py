"""Generates maps/droplet/droplet_route.tscn (Nose -> Throat -> Lungs).
Rerun after changing the layout:  python3 tools/gen_droplet_map.py
Positions are hand-tuned numbers; cells are placed on a jittered grid with a fixed seed."""
import random
random.seed(7)
H = 720
SEP = 64
regions = [
    dict(id="nose", name="Nose", x=0, w=960, cells=12, residents=1, floor=(0.97, 0.80, 0.78),
         mucus=[((560, 560), (240, 130), (-28, 0)), ((330, 150), (200, 110), (-28, 0))],
         obstacles=[((250, 470), (70, 40)), ((700, 230), (50, 90))],
         spawns=[(480, 24), (700, 696)], rally=(120, 360)),
    dict(id="throat", name="Throat", x=960 + SEP, w=880, cells=18, residents=2, floor=(0.95, 0.72, 0.72),
         mucus=[((300, 180), (200, 150), (0, 30)), ((640, 560), (220, 140), (0, 30))],
         obstacles=[((450, 360), (60, 120)), ((200, 600), (90, 36))],
         spawns=[(440, 24), (440, 696), (840, 120)], rally=(70, 360)),
    dict(id="lungs", name="Lungs", x=960 + SEP + 880 + SEP, w=1280, cells=26, residents=3, floor=(0.96, 0.82, 0.86),
         mucus=[((200, 360), (200, 200), (-30, 0))],
         obstacles=[((520, 200), (80, 50)), ((760, 520), (60, 60)), ((1040, 260), (50, 110)), ((420, 600), (100, 34))],
         spawns=[(420, 24), (820, 696), (1250, 360), (1000, 24)], rally=(70, 360)),
]
GAP_TOP, GAP_BOTTOM = 300, 420
TOTAL_W = regions[-1]["x"] + regions[-1]["w"]

ext = [
    ("Script", "res://regions/route.gd"),            # 1
    ("Script", "res://regions/region.gd"),           # 2
    ("Resource", "res://config/global/region_rules.tres"),  # 3
    ("PackedScene", "res://regions/host_cell.tscn"),  # 4
    ("Script", "res://maps/test/wall.gd"),           # 5
    ("Script", "res://regions/gate.gd"),             # 6
    ("Script", "res://regions/mucus_zone.gd"),       # 7
    ("PackedScene", "res://red/commander/commander.tscn"),  # 8
    ("Script", "res://red/swarm/swarm_manager.gd"),  # 9
    ("Resource", "res://config/red/swarm_flu.tres"), # 10
    ("PackedScene", "res://red/units/unit.tscn"),    # 11
    ("Script", "res://blue/body_director.gd"),       # 12
    ("Resource", "res://config/blue/body_flu.tres"), # 13
    ("PackedScene", "res://blue/immune_unit.tscn"),  # 14
    ("Script", "res://red/mutations/mutation_shop.gd"),  # 15
    ("Script", "res://red/mutations/mutation_upgrade.gd"),  # 16
    ("Resource", "res://config/red/upgrades/unlock_mutant.tres"),  # 17
    ("Resource", "res://config/red/upgrades/faster_replication.tres"),  # 18
    ("Script", "res://game/match_controller.gd"),    # 19
    ("Script", "res://ui/teaching/teaching_director.gd"),  # 20
    ("Script", "res://ui/teaching/tutorial_hints.gd"),  # 21
    ("Script", "res://ui/hud/game_hud.gd"),          # 22
    ("Script", "res://maps/droplet/blood_vessel.gd"),  # 23
]
out = ["[gd_scene format=3]", ""]
for i, (t, p) in enumerate(ext, 1):
    out.append(f'[ext_resource type="{t}" path="{p}" id="{i}"]')
out.append("")
def node(name, typ=None, parent=None, inst=None, paths=None, **props):
    head = f'[node name="{name}"'
    if typ: head += f' type="{typ}"'
    if parent is not None: head += f' parent="{parent}"'
    if paths: head += ' node_paths=PackedStringArray(' + ", ".join(f'"{p}"' for p in paths) + ')'
    if inst: head += f' instance=ExtResource("{inst}")'
    out.append(head + "]")
    for k, v in props.items():
        out.append(f"{k} = {v}")
    out.append("")
V = lambda x, y: f"Vector2({x}, {y})"
node("DropletRoute", "Node2D")
node("Walls", "Node2D", ".")
def wall(name, cx, cy, w, h, blocks):
    node(name, "StaticBody2D", "Walls", position=V(cx, cy), script='ExtResource("5")', size=V(w, h), blocks_throws="true" if blocks else "false")
wall("Top", TOTAL_W / 2, -16, TOTAL_W + 64, 32, True)
wall("Bottom", TOTAL_W / 2, H + 16, TOTAL_W + 64, 32, True)
wall("Left", -16, H / 2, 32, H + 64, True)
wall("Right", TOTAL_W + 16, H / 2, 32, H + 64, True)
for i, r in enumerate(regions[:-1]):
    sx = r["x"] + r["w"] + SEP / 2
    wall(f"Edge{i}Upper", sx, GAP_TOP / 2, SEP, GAP_TOP, True)
    wall(f"Edge{i}Lower", sx, (GAP_BOTTOM + H) / 2, SEP, H - GAP_BOTTOM, True)
for r in regions:
    for j, ((cx, cy), (w, h)) in enumerate(r["obstacles"]):
        wall(f'{r["name"]}Obstacle{j}', r["x"] + cx, cy, w, h, False)

node("Route", "Node2D", ".", y_sort_enabled="true", script='ExtResource("1")', route_id='&"droplet"', display_name='"Droplet route (flu)"')
node("Regions", "Node2D", "Route", y_sort_enabled="true")
for r in regions:
    rp = f'Route/Regions/{r["name"]}'
    fc = "Color(%s, %s, %s, 1)" % r["floor"]
    node(r["name"], "Node2D", "Route/Regions", position=V(r["x"], 0), y_sort_enabled="true", script='ExtResource("2")',
         region_id=f'&"{r["id"]}"', display_name=f'"{r["name"]}"', size=V(r["w"], H), rules='ExtResource("3")',
         is_airway="true", resident_macrophages=str(r["residents"]), floor_color=fc)
    node("Rally", "Marker2D", rp, position=V(*r["rally"]))
    node("Spawns", "Node2D", rp)
    for k, s in enumerate(r["spawns"]):
        node(f"Vessel{k}", "Marker2D", f"{rp}/Spawns", position=V(*s), script='ExtResource("23")')
    node("Cells", "Node2D", rp, y_sort_enabled="true")
    # jittered grid, avoid obstacles, mucus, spawns, rally and the passages
    blocked = [((cx, cy), max(w, h) / 2 + 22) for (cx, cy), (w, h) in r["obstacles"]]
    blocked += [((cx, cy), max(w, h) / 2 + 10) for (cx, cy), (w, h), _ in r["mucus"]]
    blocked += [(s, 40) for s in r["spawns"]] + [(r["rally"], 90), ((0, 360), 80), ((r["w"], 360), 80)]
    placed = []
    tries = 0
    while len(placed) < r["cells"] and tries < 5000:
        tries += 1
        x = random.uniform(50, r["w"] - 50); y = random.uniform(60, H - 50)
        if any(((x - bx) ** 2 + (y - by) ** 2) ** 0.5 < rad for (bx, by), rad in blocked): continue
        if any(((x - px) ** 2 + (y - py) ** 2) ** 0.5 < 46 for px, py in placed): continue
        placed.append((round(x), round(y)))
    for k, (x, y) in enumerate(placed):
        node(f"Cell{k}", None, f"{rp}/Cells", inst="4", position=V(x, y))
node("Gates", "Node2D", "Route")
for i, r in enumerate(regions[:-1]):
    sx = r["x"] + r["w"] + SEP / 2
    node(f"Gate{i}", "StaticBody2D", "Route/Gates", position=V(sx, (GAP_TOP + GAP_BOTTOM) / 2), script='ExtResource("6")',
         size=V(SEP, GAP_BOTTOM - GAP_TOP), from_index=str(i))
node("Hazards", "Node2D", "Route", z_index="-5")
for r in regions:
    for j, ((cx, cy), (w, h), (fx, fy)) in enumerate(r["mucus"]):
        node(f'{r["name"]}Mucus{j}', "Area2D", "Route/Hazards", position=V(r["x"] + cx, cy), script='ExtResource("7")', size=V(w, h), flow=V(fx, fy))
node("Commander", None, "Route", inst="8", paths=["swarm"], position=V(100, 360), swarm='NodePath("../../Swarm")')

node("Swarm", "Node", ".", paths=["commander", "unit_parent"], script='ExtResource("9")', config='ExtResource("10")', unit_scene='ExtResource("11")',
     commander='NodePath("../Route/Commander")', unit_parent='NodePath("../Route")')
node("Body", "Node", ".", paths=["route", "swarm", "unit_parent"], script='ExtResource("12")', config='ExtResource("13")', unit_scene='ExtResource("14")',
     route='NodePath("../Route")', swarm='NodePath("../Swarm")', unit_parent='NodePath("../Route")')
node("Shop", "Node", ".", paths=["swarm"], script='ExtResource("15")', swarm='NodePath("../Swarm")',
     upgrades='Array[ExtResource("16")]([ExtResource("17"), ExtResource("18")])')
node("Match", "Node", ".", paths=["route", "swarm", "director", "commander"], script='ExtResource("19")', route='NodePath("../Route")',
     swarm='NodePath("../Swarm")', director='NodePath("../Body")', commander='NodePath("../Route/Commander")')
node("Teaching", "Node", ".", paths=["route"], script='ExtResource("20")', route='NodePath("../Route")')
node("HUD", "CanvasLayer", ".", paths=["swarm", "route", "shop", "director"], script='ExtResource("22")', swarm='NodePath("../Swarm")',
     route='NodePath("../Route")', shop='NodePath("../Shop")', director='NodePath("../Body")')
node("Tutorial", "Node", ".", paths=["hud", "commander"], script='ExtResource("21")', hud='NodePath("../HUD")', commander='NodePath("../Route/Commander")')
open("maps/droplet/droplet_route.tscn", "w").write("\n".join(out))
print("cells:", sum(r["cells"] for r in regions))
