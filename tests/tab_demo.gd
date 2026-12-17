extends Node
## Opens the Tab body map on a route: --route=<id>.

func _ready() -> void:
	var id := "droplet"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--route="):
			id = arg.trim_prefix("--route=")
	var entry := Routes.get_route(StringName(id))
	GameState.route_id = StringName(id)
	var scene: Node = load(entry.scene).instantiate()
	add_child(scene)
	await get_tree().create_timer(0.5).timeout
	var hud: GameHUD = scene.get_node("HUD")
	hud._tab_overlay.visible = true
	hud._refresh_tab()
