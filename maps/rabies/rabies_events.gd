extends Node2D
## Rabies route: after the bite, the doctor gives rabies shots (post-exposure vaccine).
## Antibodies then guard the bite wound, but they can't follow the virus into the nerves:
## the shots only work if they come before the virus gets there.

@export var vaccine_day: int = 2
var _given := false


func _ready() -> void:
	EventBus.day_changed.connect(func(day: int) -> void:
		if not _given and day >= vaccine_day:
			_given = true
			EventBus.news.emit(Texts.get_text("news.rabies_vaccine"))
			EventBus.card_requested.emit(&"rabies_vaccine"))
