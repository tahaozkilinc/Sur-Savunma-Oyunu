extends SceneTree
## Menu sekmelerini kaydeder: -s tools/menu_shot.gd -- --bot --out=/klasor

func _initialize() -> void:
	_run()


func _run() -> void:
	var out := "."
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	await process_frame
	var save := root.get_node("SaveData")
	save.ember = 134
	save.account_xp = 700
	save.stars = {}
	for i in 13:
		save.stars["level_%02d" % (i + 1)] = 2 + i % 2
	save.last = 14
	save.upgrades = {"mage": {"hp": 3, "damage": 4}}
	save.items = {"emberblade:1": 1, "emberblade:0": 2, "stormcore:0": 1, "stoneplate:2": 1, "goldring:0": 1, "fangring:3": 1, "echoring:4": 1}
	save.equip = {"weapon": "emberblade:1", "armor": "stoneplate:2", "ring": "fangring:3"}
	save.talents = {"t_damage": 2, "t_wall": 1}
	save.hero = "mage"
	TranslationServer.set_locale("tr")
	change_scene_to_file("res://scenes/menu.tscn")
	for i in 3:
		await process_frame
	for t: String in ["home", "hero", "items", "talents", "modes", "map"]:
		current_scene.open(t)
		RenderingServer.render_loop_enabled = false   # --fixed-fps ile calisir
		for i in 40:
			await process_frame
		RenderingServer.render_loop_enabled = true
		for i in 4:
			await process_frame
		root.get_texture().get_image().save_png("%s/menu_%s.png" % [out, t])
	quit()
