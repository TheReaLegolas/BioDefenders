class_name Route
extends Node2D
## A transmission route's chain of regions (e.g. Nose -> Throat -> Lungs) and the front line.
## Children it uses:
##   Regions - Region nodes, in order (index 0 = entry region)
##   Gates   - Gate nodes; gate N opens when region N is captured
##
## Front line rules (design doc 7):
##   - The front region is the first one not captured. Gates beyond it stay closed.
##   - Front region reaches 100% control  -> captured, next gate opens.
##   - Front region had a foothold and falls back to 0% -> lost: retreat to the previous region.
##   - A captured region falls below lose_threshold -> lost: retreat to the region before it,
##     and every region after it is cleared by the body.
##   - A retreat with nowhere to go (the entry region was lost) -> the infection is over.
## The Route only decides; MatchController moves the army and ends the match.

const GROUP := &"route"

signal front_lost(lost_index: int, retreat_index: int)
signal pushed_out(lost_index: int)
signal all_captured

@export var route_id: StringName = &"droplet"
@export var display_name: String = "Droplet route"

var regions: Array[Region] = []
var gates: Array[Gate] = []
var front_index: int = 0
var active: bool = true

var _timer := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	var i := 0
	for child in $Regions.get_children():
		if child is Region:
			child.index = i
			regions.append(child)
			i += 1
	var gates_node := get_node_or_null("Gates")
	if gates_node:
		for child in gates_node.get_children():
			if child is Gate:
				gates.append(child)
	_refresh_gates()


func front_region() -> Region:
	return regions[mini(front_index, regions.size() - 1)]


func region_at(point: Vector2) -> Region:
	for region in regions:
		if region.contains(point):
			return region
	return null


func region_by_id(id: StringName) -> Region:
	for region in regions:
		if region.region_id == id:
			return region
	return null


func captured_count() -> int:
	var n := 0
	for region in regions:
		if region.state == Region.State.CAPTURED:
			n += 1
	return n


func _physics_process(delta: float) -> void:
	if not active or regions.is_empty():
		return
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = regions[0].rules.update_interval
	evaluate()


## Re-measures every region and applies the front-line rules once.
func evaluate() -> void:
	for region in regions:
		region.update_control()

	# 1) Captured regions behind the front can be lost.
	for i in front_index:
		var region := regions[i]
		if region.control_mode == Region.ControlMode.TRANSIT or region.keep_when_captured:
			continue # a region you crossed (or a stage left behind) can't be lost
		if region.control < region.rules.lose_threshold:
			_lose_captured(i)
			return

	# 2) The front region.
	if front_index >= regions.size():
		return
	var front := regions[front_index]
	if front.control >= 100.0:
		front.set_state(Region.State.CAPTURED)
		front.had_foothold = false
		EventBus.region_captured.emit(front.region_id)
		front_index += 1
		_refresh_gates()
		if front_index >= regions.size():
			active = false
			all_captured.emit()
		else:
			EventBus.front_changed.emit(regions[front_index].region_id)
		return
	if front.control_mode == Region.ControlMode.TRANSIT:
		if front.control > 0.0:
			front.set_state(Region.State.CONTESTED)
		return
	if front.control >= front.rules.foothold_control:
		front.had_foothold = true
		front.set_state(Region.State.CONTESTED)
	elif front.had_foothold and front.control <= 0.0:
		front.had_foothold = false
		front.set_state(Region.State.ENEMY)
		EventBus.region_lost.emit(front.region_id)
		if front_index == 0:
			active = false
			pushed_out.emit(0)
		else:
			front_lost.emit(front_index, front_index - 1)


func _lose_captured(index: int) -> void:
	var region := regions[index]
	region.set_state(Region.State.CONTESTED)
	region.had_foothold = true
	EventBus.region_lost.emit(region.region_id)
	# Everything beyond the lost region is cut off and cleared by the body.
	for j in range(index + 1, regions.size()):
		regions[j].heal_all_cells()
		regions[j].clear_colonies()
		regions[j].had_foothold = false
		regions[j].set_state(Region.State.ENEMY)
	front_index = index
	_refresh_gates()
	EventBus.front_changed.emit(region.region_id)
	if index == 0:
		active = false
		pushed_out.emit(0)
	else:
		front_lost.emit(index, index - 1)


func _refresh_gates() -> void:
	for gate in gates:
		var open := gate.from_index < regions.size() and regions[gate.from_index].state == Region.State.CAPTURED
		if open != gate.is_open:
			gate.set_open(open)
