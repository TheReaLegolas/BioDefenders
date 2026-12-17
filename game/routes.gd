class_name Routes
## Every transmission route (design doc 10). `scene` empty = not built yet.

const ALL := [
	{"id": &"droplet", "name": "Droplet (sneeze, cough)", "microbe": "Flu virus", "microbe_type": "virus", "vaccine": true, "scene": "res://maps/droplet/droplet_route.tscn"},
	{"id": &"food", "name": "Food (spoiled food)", "microbe": "Salmonella", "microbe_type": "bacteria", "vaccine": false, "scene": "res://maps/food/food_route.tscn"},
	{"id": &"hands", "name": "Dirty hands", "microbe": "Norovirus", "microbe_type": "virus", "vaccine": false, "scene": "res://maps/hands/hands_route.tscn"},
	{"id": &"wound", "name": "Wound (cut)", "microbe": "Staphylococcus", "microbe_type": "bacteria", "vaccine": false, "scene": "res://maps/wound/wound_route.tscn"},
	{"id": &"mosquito", "name": "Mosquito bite", "microbe": "Malaria parasite", "microbe_type": "parasite", "vaccine": false, "scene": "res://maps/mosquito/mosquito_route.tscn"},
]


## Secret diseases (design doc 13.1), unlocked through Progression.
const SECRET := [
	{"id": &"tuberculosis", "name": "Droplet (cough)", "microbe": "Tuberculosis", "microbe_type": "bacteria", "vaccine": false, "scene": "res://maps/tuberculosis/tuberculosis_route.tscn"},
	{"id": &"rabies", "name": "Animal bite", "microbe": "Rabies virus", "microbe_type": "virus", "vaccine": false, "scene": "res://maps/rabies/rabies_route.tscn"},
	{"id": &"superbug", "name": "Wound (cut)", "microbe": "MRSA superbug", "microbe_type": "bacteria", "vaccine": false, "scene": "res://maps/superbug/superbug_route.tscn"},
]


## Defense mode routes (design doc 14): the same maps, from the immune system's side.
const DEFENSE := [
	{"id": &"defense_droplet", "name": "Stop the flu (virus)", "vaccine": true, "scene": "res://maps/defense/droplet_defense.tscn"},
	{"id": &"defense_food", "name": "Stop salmonella (bacterium)", "vaccine": false, "scene": "res://maps/defense/food_defense.tscn"},
]


static func get_route(id: StringName) -> Dictionary:
	for route in ALL + SECRET:
		if route.id == id:
			return route
	return {}
