class_name Step8Tests
## Integration checks for step 8: the dirty-hands (norovirus) and wound (staphylococcus) routes.

const HANDS := preload("res://maps/hands/hands_route.tscn")
const WOUND := preload("res://maps/wound/wound_route.tscn")


static func run(t: Node) -> void:
	await _hands(t)
	await _wound_clotting(t)
	await _wound_sepsis(t)
	t.finished()


static func _hands(t: Node) -> void:
	print("Dirty hands route")
	var scene: Node2D = HANDS.instantiate()
	t.add_child(scene)
	await RouteTests.frames(t, 3)
	var route: Route = scene.get_node("Route")
	var swarm: SwarmManager = scene.get_node("Swarm")
	var director: BodyDirector = scene.get_node("Body")
	var events := scene.get_node("Route/Events")
	var hand := route.regions[0]
	var normal := swarm.config.form_slots[0]

	t.check(route.regions.size() == 4 and swarm.units.size() == 22, "4 regions and a starting army of 22 noroviruses")
	var in_hand := 0
	for u in director.units:
		if hand.contains(u.global_position):
			in_hand += 1
	t.check(in_hand == 0, "no immune cells on the hand's skin surface")
	for u in swarm.units.duplicate():
		swarm.consume_unit(u)

	# The way into the mouth only opens when Ali touches his face.
	var exit_center := hand.global_position + hand.exit_rect.get_center()
	for i in hand.required_transit:
		swarm.spawn_unit(normal, exit_center + Vector2(randf_range(-20, 20), randf_range(-20, 20)), false)
	route.evaluate()
	t.check(hand.state != Region.State.CAPTURED and hand.control == 0.0, "waiting at the exit does nothing while the hand is away from the face")
	events.touch_face()
	route.evaluate()
	t.check(hand.state == Region.State.CAPTURED and route.gates[0].is_open, "touching the face lets the waiting viruses into the mouth")

	# Hand washing removes the pathogens it reaches (share 1.0 here for a fixed result).
	for u in swarm.units.duplicate():
		swarm.consume_unit(u)
	for i in 10:
		swarm.spawn_unit(normal, hand.global_position + Vector2(200 + i * 10, 120), false)
	var match_controller: MatchController = scene.get_node("Match")
	events.wash_share = 1.0
	events.wash()
	await RouteTests.frames(t, int(events.wash_duration * 60) + 10)
	t.check(swarm.units.is_empty(), "hand washing washed the viruses off")
	t.check(match_controller._defeat_reason() == DamageType.WASH, "defeat line knows it was hand washing")

	# Norovirus barely minds stomach acid.
	var acid: DamageZone = scene.get_node("Route/Hazards/StomachAcid2")
	t.check(acid.card_id == &"acid_resistant", "stomach acid shows the acid-proof card on this route")
	var noro := swarm.spawn_unit(normal, acid.global_position, false)
	var salmonella := swarm.spawn_unit(preload("res://config/red/forms/salmonella_encapsulated.tres"), acid.global_position, false)
	var noro_loss := Damage.apply(noro, DamageInfo.create(1.0, DamageType.ACID))
	var salmonella_loss := Damage.apply(salmonella, DamageInfo.create(1.0, DamageType.ACID))
	t.check(noro_loss < salmonella_loss, "norovirus resists stomach acid better than salmonella (%.1f vs %.1f)" % [noro_loss, salmonella_loss])

	GameState.end_match(&"loss", &"gave_up")
	scene.queue_free()
	await RouteTests.frames(t, 2)


static func _wound_clotting(t: Node) -> void:
	print("Wound route: clotting")
	var scene: Node2D = WOUND.instantiate()
	t.add_child(scene)
	await RouteTests.frames(t, 3)
	var route: Route = scene.get_node("Route")
	var swarm: SwarmManager = scene.get_node("Swarm")
	var events := scene.get_node("Route/Events")
	var skin := route.regions[0]
	var full_height := skin.exit_rect.size.y

	t.check(route.regions.size() == 3 and swarm.units.size() == 18, "3 regions and 18 staphylococci to start")
	t.check(swarm.config.form_slots[0].coccus and swarm.config.form_slots[0].throw_range_multiplier == 1.0,
		"staph are cocci without flagella (no long throw)")
	events._clot_elapsed = events.clot_time * 0.6
	await RouteTests.frames(t, 2)
	t.check(skin.exit_rect.size.y < full_height * 0.5, "the cut is closing over time")
	var result := [&""]
	var on_end := func(r: StringName, reason: StringName) -> void: result[0] = reason
	EventBus.match_ended.connect(on_end)
	events._clot_elapsed = events.clot_time
	await RouteTests.frames(t, 2)
	EventBus.match_ended.disconnect(on_end)
	t.check(result[0] == &"clotting" and not GameState.in_match, "a fully clotted cut ends the infection")

	t.get_tree().paused = false
	scene.queue_free()
	await RouteTests.frames(t, 2)


static func _wound_sepsis(t: Node) -> void:
	print("Wound route: sepsis")
	var scene: Node2D = WOUND.instantiate()
	t.add_child(scene)
	await RouteTests.frames(t, 3)
	var swarm: SwarmManager = scene.get_node("Swarm")
	var events := scene.get_node("Route/Events")
	var staph := swarm.config.form_slots[0]
	var result := [&""]
	var on_end := func(r: StringName, _reason: StringName) -> void: result[0] = r
	EventBus.match_ended.connect(on_end)
	var vessel: Rect2 = events.vessel_global_rect()
	for i in events.sepsis_units - 1:
		swarm.spawn_unit(staph, vessel.get_center() + Vector2(0, i * 20 - 80), false)
	await RouteTests.frames(t, 3)
	t.check(events.bacteria_in_blood == events.sepsis_units - 1 and GameState.in_match, "bacteria in the vessel are carried off by the blood")
	swarm.spawn_unit(staph, vessel.get_center(), false)
	await RouteTests.frames(t, 3)
	EventBus.match_ended.disconnect(on_end)
	t.check(result[0] == &"sepsis", "enough bacteria in the blood = sepsis (secret finish)")
	var last: Dictionary = DataLogger.data.matches.back()
	t.check(last.sepsis_found and DataLogger.best_time(&"wound", "secret") > 0.0, "sepsis is logged and recorded as a secret-route time")
	var report := DoctorsReport.build(&"sepsis", scene.get_node("Route"), scene.get_node("Body"))
	t.check(report.size() == 3 and report[0] == Texts.get_text("report.sepsis"), "doctor's report explains sepsis")

	t.get_tree().paused = false
	scene.queue_free()
	await RouteTests.frames(t, 2)
