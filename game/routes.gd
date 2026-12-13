class_name Routes
## Every transmission route (design doc 10). `scene` empty = not built yet.

const ALL := [
	{"id": &"droplet", "name": "Droplet (sneeze, cough)", "microbe": "Flu virus", "scene": "res://maps/droplet/droplet_route.tscn"},
	{"id": &"food", "name": "Food (spoiled food)", "microbe": "Salmonella", "scene": ""},
	{"id": &"hands", "name": "Dirty hands", "microbe": "Norovirus", "scene": ""},
	{"id": &"wound", "name": "Wound (cut)", "microbe": "Staphylococcus", "scene": ""},
	{"id": &"mosquito", "name": "Mosquito bite", "microbe": "Malaria parasite", "scene": ""},
]


static func get_route(id: StringName) -> Dictionary:
	for route in ALL:
		if route.id == id:
			return route
	return {}
