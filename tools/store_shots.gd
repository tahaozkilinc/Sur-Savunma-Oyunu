extends SceneTree
## Magaza ekran goruntuleri icin ham kareler. tools/store_shots.sh kullanir.
## -- --bot=... --loc=tr --out=/klasor --at=40 | menude: --menu

func _initialize() -> void:
	_run()


func _run() -> void:
	var arg := {}
	for a in OS.get_cmdline_user_args():
		if "=" in a:
			arg[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	await process_frame
	TranslationServer.set_locale(arg["loc"])
	if arg.has("menu"):
		var save := root.get_node("SaveData")
		save.enabled = false
		save.pretend(16)
		save.hero = "warrior"
		save.equip = {}
		save.upgrades["warrior"] = {"hp": 4, "damage": 4, "speed": 4, "pickup_radius": 4}
		save.last = 14
		change_scene_to_file("res://scenes/menu.tscn")
		for i in 6:
			await process_frame
		current_scene.open(arg["menu"])
		await _skip(50)
	else:
		change_scene_to_file("res://scenes/battle.tscn")
		await _skip(int(float(arg["at"]) * 30))
	for i in 4:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [arg["out"], arg["loc"], arg["name"]])
	quit()


func _skip(n: int) -> void:
	RenderingServer.render_loop_enabled = false
	for i in n:
		await process_frame
	RenderingServer.render_loop_enabled = true
