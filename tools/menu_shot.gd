extends SceneTree
## Secim ekranini her sinif icin kaydeder: -s tools/menu_shot.gd -- --bot --out=/klasor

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
	save.upgrades = {"mage": {"hp": 3, "damage": 4}}
	TranslationServer.set_locale("tr")
	change_scene_to_file("res://scenes/menu.tscn")
	for i in 3:
		await process_frame
	for k in 3:
		current_scene._select(k, true)
		for i in 12:
			await process_frame
		root.get_texture().get_image().save_png("%s/menu_%d.png" % [out, k])
	quit()
