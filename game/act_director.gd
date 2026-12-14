class_name ActDirector
extends Node
## A run is three acts of about 10 minutes (getting in, spreading, the body fights back).
## Each area belongs to an act; when the front reaches an area of a later act, the new act
## starts: EventBus.act_started(act). Texts: acts.<route_id>.<act>.title / .news in en.json.

var route: Route
var current_act: int = 1


func _ready() -> void:
	if route == null:
		route = get_tree().get_first_node_in_group(Route.GROUP) as Route
	EventBus.front_changed.connect(_on_front_changed)


## Routes split into more than one act announce them; single-act routes stay quiet.
func has_acts() -> bool:
	if route == null:
		return false
	for region in route.regions:
		if region.act > 1:
			return true
	return false


## Called once at match start.
func announce_first() -> void:
	if has_acts():
		_start(1)


func _on_front_changed(region_id: StringName) -> void:
	if route == null:
		return
	var region := route.region_by_id(region_id)
	if region and region.act > current_act:
		_start(region.act)


func _start(act: int) -> void:
	current_act = act
	EventBus.act_started.emit(act)
	var news := "acts.%s.%d.news" % [route.route_id, act]
	if Texts.has(news):
		EventBus.news.emit(Texts.get_text(news))


static func title(route_id: StringName, act: int) -> String:
	return Texts.get_text("acts.%s.%d.title" % [route_id, act], "")
