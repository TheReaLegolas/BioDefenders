extends CanvasLayer
## Step-1 HUD: per-form unit counts (swarm / field / total), selected form, FPS.

@export var swarm: SwarmManager

@onready var forms_label: Label = $Forms
@onready var fps_label: Label = $Fps


func _ready() -> void:
	swarm.counts_changed.connect(_refresh)
	swarm.selected_slot_changed.connect(func(_slot: int) -> void: _refresh())
	_refresh()


func _process(_delta: float) -> void:
	fps_label.text = "%d FPS  ·  %d units" % [Engine.get_frames_per_second(), swarm.units.size()]


func _refresh() -> void:
	var lines: PackedStringArray = []
	var counts := swarm.get_counts()
	for i in counts.size():
		var entry := counts[i]
		var marker := ">" if i == swarm.selected_slot else " "
		lines.append("%s [%d] %-13s swarm %3d   field %3d   total %3d" % [
			marker, i + 1, (entry.stats as UnitStats).display_name, entry.swarm, entry.field, entry.total])
	forms_label.text = "\n".join(lines)
