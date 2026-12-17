extends Node2D
## Dirty-hands route events (design doc 10.2), acting on the Hand region:
##   Face touch - every so often Ali touches his face: the way into the mouth is open for a
##                few seconds. Viruses waiting at the exit get through only then.
##   Hand wash  - now and then Ali washes his hands with soap and water: most microbes on the
##                hand are washed away. A short warning comes first.

@export var region_index: int = 0
@export var touch_interval_min: float = 16.0
@export var touch_interval_max: float = 26.0
@export var touch_duration: float = 7.0
@export var first_wash_delay: float = 40.0
@export var wash_interval_min: float = 45.0
@export var wash_interval_max: float = 65.0
@export var wash_warning: float = 4.0
@export var wash_duration: float = 2.0
## Share of the pathogens on the hand that one wash removes.
@export_range(0.0, 1.0) var wash_share: float = 0.7

var region: Region
var _touch_timer := 0.0
var _touch_left := 0.0
var _wash_timer := 0.0
var _warned := false
var _wash_left := 0.0
var _washed: Dictionary = {}


func _ready() -> void:
	z_index = 30
	_setup.call_deferred()


## Deferred: this node is ready before its parent Route has collected its regions.
func _setup() -> void:
	var route := get_tree().get_first_node_in_group(Route.GROUP) as Route
	region = route.regions[region_index]
	region.exit_open = false
	_touch_timer = randf_range(touch_interval_min, touch_interval_max) * 0.6
	_wash_timer = first_wash_delay


func _physics_process(delta: float) -> void:
	if region == null:
		return
	if not GameState.in_match:
		return
	if region.state == Region.State.CAPTURED:
		# Through to the mouth: the face-touch window no longer matters. Ali still washes
		# his hands, though, and anything left on them is washed off.
		if not region.exit_open:
			region.exit_open = true
			region.redraw_floor()
	else:
		_update_touch(delta)
	_update_wash(delta)
	queue_redraw()


func _update_touch(delta: float) -> void:
	if _touch_left > 0.0:
		_touch_left -= delta
		if _touch_left <= 0.0:
			region.exit_open = false
			region.redraw_floor()
		return
	_touch_timer -= delta
	if _touch_timer <= 0.0:
		touch_face()


func touch_face() -> void:
	_touch_timer = randf_range(touch_interval_min, touch_interval_max)
	_touch_left = touch_duration
	region.exit_open = true
	region.redraw_floor()
	EventBus.news.emit(Texts.get_text("news.face_touch"))
	EventBus.radio.emit(Texts.get_text("radio.face_touch"))
	EventBus.card_requested.emit(&"face_touch")


func _update_wash(delta: float) -> void:
	if _wash_left > 0.0:
		_wash_left -= delta
		_wash_step()
		return
	_wash_timer -= delta
	if not _warned and _wash_timer <= wash_warning:
		_warned = true
		EventBus.news.emit(Texts.get_text("news.wash_warning"))
		EventBus.radio.emit(Texts.get_text("radio.wash_warning"))
	if _wash_timer <= 0.0:
		wash()


func wash() -> void:
	_wash_timer = randf_range(wash_interval_min, wash_interval_max)
	_warned = false
	_wash_left = wash_duration
	_washed.clear()
	EventBus.news.emit(Texts.get_text("news.wash"))
	Sfx.play(&"wash")
	EventBus.card_requested.emit(&"hand_washing")
	EventBus.screen_shake.emit(3.0)


## The water front sweeps across the hand; each pathogen it reaches is washed off
## with probability wash_share (some survive in skin creases).
func _wash_step() -> void:
	var swarm := get_tree().get_first_node_in_group(SwarmManager.GROUP) as SwarmManager
	var front := _water_front()
	for unit in swarm.units.duplicate():
		if _washed.has(unit) or not region.contains(unit.global_position) or unit.global_position.x > front:
			continue
		_washed[unit] = true
		if randf() < wash_share:
			Damage.apply(unit, DamageInfo.create(9999.0, DamageType.WASH))


func _water_front() -> float:
	var t := 1.0 - _wash_left / wash_duration
	return region.global_position.x + region.size.x * clampf(t, 0.0, 1.0)


func _draw() -> void:
	if region == null:
		return
	if _wash_left > 0.0:
		var left := region.global_position.x
		var rect := Rect2(Vector2(left, region.global_position.y), Vector2(_water_front() - left, region.size.y))
		draw_rect(rect, Color(0.45, 0.7, 1.0, 0.35))
		var y := rect.position.y
		while y < rect.end.y:
			draw_circle(Vector2(rect.end.x - 6.0 * sin(y * 0.05), y), 5.0, Color(0.9, 0.95, 1.0, 0.7))
			y += 14.0
	elif _warned:
		# Water is coming: drops at the top edge of the hand.
		for i in 6:
			var x := region.global_position.x + region.size.x * (i + 0.5) / 6.0
			draw_circle(Vector2(x, region.global_position.y + 20.0 + fmod(Time.get_ticks_msec() * 0.05 + i * 13.0, 30.0)), 3.0, Color(0.5, 0.75, 1.0, 0.8))
