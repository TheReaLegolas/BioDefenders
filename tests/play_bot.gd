extends Node
## Plays a route like a careful player, to check it can be won and how long it takes.
## Run:  Godot --headless --path . res://tests/play_bot.tscn -- --scene=<route.tscn> [--speed=4]
## Prints when each region is captured and how the match ended.

var _route: Route
var _swarm: SwarmManager
var _commander: Commander
var _result := ""
var _target := Vector2.ZERO
var _retarget := 0.0
var _stuck := 0.0
var _whistle := 0.0
var _fetching := false
var _sidestep := 0.0
var _side := 1.0


func _ready() -> void:
	DataLogger.save_enabled = false
	Sfx.enabled = false
	GameState.participant_code = "T-1"
	var path := "res://maps/food/food_route.tscn"
	var speed := 4.0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--scene="):
			path = arg.trim_prefix("--scene=")
		elif arg.begins_with("--speed="):
			speed = float(arg.trim_prefix("--speed="))
		elif arg.begins_with("--minutes="):
			GIVE_UP = float(arg.trim_prefix("--minutes=")) * 60.0
		elif arg == "--report":
			_report = true
	Engine.time_scale = speed
	Engine.physics_ticks_per_second = 60
	var scene: Node = load(path).instantiate()
	add_child(scene)
	await get_tree().process_frame
	_route = get_tree().get_first_node_in_group(Route.GROUP)
	_swarm = get_tree().get_first_node_in_group(SwarmManager.GROUP)
	_commander = _swarm.commander
	EventBus.region_captured.connect(func(id: StringName) -> void:
		_log("captured %s, army %d" % [id, _swarm.units.size()])
		if _route.region_by_id(id).control_mode == Region.ControlMode.TRANSIT:
			_swarm.recall_in_radius(_commander.global_position, 450.0)) # whistle the army on
	EventBus.act_started.connect(func(act: int) -> void:
		_act_starts.append(GameState.match_time)
		_log("ACT %d" % act))
	EventBus.cough.connect(func(id: StringName) -> void: _log("cough in %s" % id))
	EventBus.region_lost.connect(func(id: StringName) -> void: _log("LOST %s" % id))
	EventBus.day_changed.connect(func(d: int) -> void: _log("day %d" % d))
	EventBus.radio.connect(func(t: String) -> void: _log("radio: " + t))
	EventBus.antibiotic_given.connect(func() -> void: _log("antibiotics given"))
	EventBus.match_ended.connect(func(r: StringName, why: StringName) -> void:
		_result = "%s (%s)" % [r, why]
		_log("END " + _result))


var _status_timer := 0.0
var _report := false
var _act_starts: Array[float] = [0.0]
var GIVE_UP := 45.0 * 60.0


## Minutes spent in each act (with --report).
func _print_report() -> void:
	var ends := _act_starts.slice(1)
	ends.append(GameState.match_time)
	for i in _act_starts.size():
		print("REPORT act %d: %.1f min" % [i + 1, (ends[i] - _act_starts[i]) / 60.0])
	print("REPORT total: %.1f min, %s" % [GameState.match_time / 60.0, _result if _result != "" else "gave up"])


func _status() -> String:
	var followers := 0
	var settled := 0
	for u in _swarm.units:
		if u.state == Unit.State.FOLLOW:
			followers += 1
		elif u.state == Unit.State.SETTLED:
			settled += 1
	var parts: PackedStringArray = []
	for r in _route.regions:
		parts.append("%s %d%%" % [r.region_id, int(r.control)])
	var front := _route.front_region()
	var cells := ""
	if front:
		var n := {"healthy": 0, "warned": 0, "infected": 0, "dead": 0}
		for c in front.cells:
			if c.is_infected(): n.infected += 1
			elif c.state == HostCell.CellState.DEAD: n.dead += 1
			elif c.is_alerted(): n.warned += 1
			else: n.healthy += 1
		cells = " | front %s cells %s, commander %s" % [front.region_id, n, _commander.global_position.round()]
		var states := {}
		var inside := 0
		for u in _swarm.units:
			states[Unit.State.keys()[u.state]] = states.get(Unit.State.keys()[u.state], 0) + 1
			if front.contains(u.global_position):
				inside += 1
		cells += " states %s, in front %d" % [states, inside]
		if front.control_mode == Region.ControlMode.TRANSIT:
			cells += ", at exit %d/%d" % [front.units_at_exit(), front.required_transit]
	return "army %d (following %d, settled %d) | %s%s" % [_swarm.units.size(), followers, settled, ", ".join(parts), cells]


func _log(text: String) -> void:
	print("[%5.0fs] %s" % [GameState.match_time, text])


func _physics_process(delta: float) -> void:
	if _route == null:
		return
	if _result != "" or GameState.match_time > GIVE_UP:
		if _result == "":
			_log("gave up after 45 minutes, army %d" % _swarm.units.size())
		if _report:
			_print_report()
		for a in ["move_left", "move_right", "move_up", "move_down"]:
			Input.action_release(a)
		Engine.time_scale = 1.0
		get_tree().quit()
		set_physics_process(false)
		return
	_status_timer -= delta
	if _status_timer <= 0.0:
		_status_timer = 60.0
		_log(_status())
	var front := _route.front_region()
	if front == null:
		return
	_retarget -= delta
	if _retarget <= 0.0:
		_retarget = 2.0
		_target = _pick_target(front)
	# Walk toward the target, stop a little before it.
	var goal := _target
	# Not in the front region yet: walk through the passage that leads into it first.
	if not _fetching and not front.contains(_commander.global_position):
		# The nearest open door out of the area before the front; once at it, step on through
		# toward the front's rally point (doors face any way on organ maps).
		var best := INF
		for g in _route.gates:
			var d := _commander.global_position.distance_to(g.global_position)
			if g.from_index == _route.front_index - 1 and g.is_open and d < best:
				best = d
				goal = g.global_position
		if best < 60.0:
			goal += (front.rally_point() - goal).normalized() * 160.0
	var to := goal - _commander.global_position
	var move := to.normalized() if to.length() > (110.0 if goal == _target else 8.0) else Vector2.ZERO
	# Stuck on a wall: step sideways for a moment.
	if move != Vector2.ZERO and _commander.get_real_velocity().length() < 15.0:
		_stuck += delta
	else:
		_stuck = maxf(_stuck - delta, 0.0)
	if _stuck > 0.3:
		_sidestep = 0.8
		_stuck = 0.0
		_side = 1.0 if randf() < 0.5 else -1.0
	if _sidestep > 0.0:
		_sidestep -= delta
		move = (move.orthogonal() * _side + move * 0.2).normalized()
	_press("move_right", maxf(move.x, 0.0))
	_press("move_left", maxf(-move.x, 0.0))
	_press("move_down", maxf(move.y, 0.0))
	_press("move_up", maxf(-move.y, 0.0))
	# Throw at the target when it's in range.
	if not _fetching and _commander.global_position.distance_to(_target) < 200.0:
		var n := _swarm.config.form_slots.size()
		for k in n:
			var i := n - 1 - k if front.control_mode == Region.ControlMode.CELLS else k
			_swarm.select_slot(i)
			if _swarm.throw_selected(_target + Vector2(randf_range(-40, 40), randf_range(-40, 40))):
				break
	# Out of followers: whistle back the ones lying around nearby (not settled colonies).
	_whistle -= delta
	if _whistle <= 0.0:
		_whistle = 1.5
		var following := 0
		for u in _swarm.units:
			if u.state == Unit.State.FOLLOW:
				following += 1
		var gathering := front.control_mode == Region.ControlMode.TRANSIT and following < front.required_transit + 4
		if following < 3 or gathering:
			for u in _swarm.units:
				if u.state == Unit.State.IDLE and u.global_position.distance_to(_commander.global_position) < 260.0 and not _at_exit(front, u):
					u.recall()
	# Spear nearby immune cells.
	for enemy in Combatant.find_hostiles(get_tree(), UnitTags.Team.RED):
		if enemy.body.global_position.distance_to(_commander.global_position) < 30.0:
			_commander.aim_direction = _commander.global_position.direction_to(enemy.body.global_position)
			_commander.melee()
			break
	if front.control_mode == Region.ControlMode.COLONY and _commander.special_unlocked():
		_commander.use_special()
	# Buy mutations as soon as there are points, like a player would.
	var shop := get_tree().get_first_node_in_group(MutationShop.GROUP) as MutationShop
	if shop:
		for upgrade in shop.upgrades:
			if shop.can_buy(upgrade):
				shop.buy(upgrade)
				_log("bought %s" % upgrade.display_name)


func _at_exit(front: Region, u: Unit) -> bool:
	return front.control_mode == Region.ControlMode.TRANSIT and Rect2(front.global_position + front.exit_rect.position, front.exit_rect.size).has_point(u.global_position)


func _press(action: String, strength: float) -> void:
	if strength > 0.05:
		Input.action_press(action, strength)
	else:
		Input.action_release(action)


func _pick_target(front: Region) -> Vector2:
	# No army with us: go and fetch idle units first, like a player walking back to whistle.
	var following := 0
	var nearest: Unit = null
	for u in _swarm.units:
		if u.state == Unit.State.FOLLOW:
			following += 1
		elif u.state == Unit.State.IDLE and (nearest == null or u.global_position.distance_to(_commander.global_position) < nearest.global_position.distance_to(_commander.global_position)):
			nearest = u
	if following < 3 and nearest and nearest.global_position.distance_to(_commander.global_position) > 200.0:
		_fetching = true
		return nearest.global_position
	# Crossing areas: gather a crowd first (idle units not already at the finish), then lead it.
	if front.control_mode == Region.ControlMode.TRANSIT and following < front.required_transit + 4:
		var far: Unit = null
		for u in _swarm.units:
			if u.state == Unit.State.IDLE and not _at_exit(front, u) and (far == null or u.global_position.distance_to(_commander.global_position) < far.global_position.distance_to(_commander.global_position)):
				far = u
		if far:
			_fetching = true
			return far.global_position
	_fetching = false
	if front.control_mode == Region.ControlMode.TRANSIT:
		return front.global_position + front.exit_rect.get_center()
	if front.control_mode == Region.ControlMode.CELLS:
		var best: HostCell = null
		for cell in front.cells:
			if cell.can_be_infected() and (best == null or cell.global_position.distance_to(_commander.global_position) < best.global_position.distance_to(_commander.global_position)):
				best = cell
		if best:
			return best.global_position
	# Colony: a random open spot in the region, away from walls.
	var rect := front.get_rect().grow(-120.0)
	for i in 20:
		var p := Vector2(randf_range(rect.position.x, rect.end.x), randf_range(rect.position.y, rect.end.y))
		if _swarm.can_reach(_commander.global_position, p) or i == 19:
			return p
	return rect.get_center()
