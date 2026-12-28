extends SceneTree
## Botla oynarken belirli saniyelerde ekran goruntusu alir.
## xvfb-run godot --path . -s tools/shots.gd --resolution 540x1170 --fixed-fps 30 -- --bot --out=/klasor --at=5,20,60

var at: Array = []
var out := "."
var scene: Node


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--at="):
			at = Array(a.trim_prefix("--at=").split(",")).map(func(s: String) -> float: return float(s))
	change_scene_to_file("res://scenes/battle.tscn")
	_run()


func _run() -> void:
	for i in 3:
		await process_frame
	scene = current_scene
	var frames := 0
	for t: float in at:
		# Kareleri cizmeden ilerlet: yazilimsal cizimde cok daha hizli.
		RenderingServer.render_loop_enabled = false
		while frames < int(t * 30):
			await process_frame
			frames += 1
		RenderingServer.render_loop_enabled = true
		await process_frame
		await process_frame
		frames += 2
		root.get_texture().get_image().save_png("%s/shot_%03d.png" % [out, int(t)])
		print("t=%d dalga=%s altin=%s dusman=%d kahraman=%s" % [int(t), scene.wave, scene.gold, scene.enemies.alive_count(), scene.hero.position])
	if "--ui" in OS.get_cmdline_user_args():
		scene.bot = null
		scene.hero.move = Vector2.ZERO
		scene.hud._set_pause(true)
		for i in 3:
			await process_frame
		root.get_texture().get_image().save_png(out + "/shot_ui.png")
		scene.hud._set_pause(false)
		scene.hud.show_powers(scene.roll_powers(3))
		for i in 12:
			await process_frame
		root.get_texture().get_image().save_png(out + "/shot_powers.png")
	quit()
