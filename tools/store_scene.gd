extends SceneTree
## Magaza resimleri icin oyunun icinde kurulan savas anlari: gercek harita, kahraman, kule ve dusmanlar,
## yakin kamera. tools/store_shots.sh kullanir.
## -- --scene=spin --out=/klasor --level=1 --as=16 --hero=warrior [--frames=6]

# at: kahramanin yeri. yaw: kamera yonu (0 = ordunun geldigi taraf, PI = kahramanin arkasi).
# aim: bakis noktasi [saga, yukari, ileri]. ring: cevresini saran, rows x cols: karsisina dizilen ordu.
const SCENES := {
	"spin": {"at": [0.0, 9.0], "yaw": 0.45, "pitch": 0.5, "dist": 12.5, "aim": [0.0, 1.9, 0.6], "ring": 46, "special": true},
	"boss": {"at": [0.0, 7.0], "yaw": 3.0, "pitch": 0.4, "dist": 11.5, "aim": [0.5, 2.6, 3.0], "rows": 10, "cols": 11, "gap": 6.6, "boss": [0.6, 4.4], "special": false, "towers": 0},
	"fire": {"at": [0.0, 6.0], "yaw": 2.9, "pitch": 0.52, "dist": 13.0, "aim": [0.3, 2.4, 3.6], "rows": 12, "cols": 11, "gap": 4.0, "special": true, "towers": 1, "frail": 0.6},
	"volley": {"at": [0.0, 6.0], "yaw": 2.7, "pitch": 0.5, "dist": 12.0, "aim": [0.4, 2.2, 3.4], "rows": 11, "cols": 11, "gap": 4.2, "special": true, "towers": 0, "frail": 0.6},
}


class Eye extends Node:
	var b: Node
	var s: Dictionary
	func _process(_dt: float) -> void:
		var back := Vector3(0, 0, 1).rotated(Vector3.UP, s["yaw"])
		var side := Vector3.UP.cross(back)
		var a: Array = s["aim"]
		var at: Vector3 = b.hero.position + side * float(a[0]) + Vector3.UP * float(a[1]) - back * float(a[2])
		var cam: Camera3D = b.world.cam
		cam.near = 0.5
		cam.fov = 44.0
		cam.position = at + (back * cos(s["pitch"]) + Vector3.UP * sin(s["pitch"])) * float(s["dist"])
		cam.look_at(at)


func _initialize() -> void:
	_run()


func _run() -> void:
	var arg := {}
	for a in OS.get_cmdline_user_args():
		if "=" in a:
			arg[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	await process_frame
	var s: Dictionary = SCENES[arg["scene"]].duplicate()
	for k in ["yaw", "pitch", "dist", "gap"]:
		if arg.has(k):
			s[k] = float(arg[k])
	if arg.has("at"):
		s["at"] = [float(arg["at"].get_slice(",", 0)), float(arg["at"].get_slice(",", 1))]
	change_scene_to_file("res://scenes/battle.tscn")
	for i in 5:
		await process_frame
	var b := current_scene
	RenderingServer.render_loop_enabled = false
	seed(int(arg.get("seed", "4")))
	b.wave_timer = 1e9
	b.wave = 5
	b.xp_level = 8
	b.powers = {"damage": 3, "haste": 2, "crit": 1, "aura": 0, "vigor": 2}
	b.hero._wear()
	# Kuleler: hepsi kurulu ve yuksek kademede.
	var n := 0
	for p in b.pads:
		if p.is_tower() and n < int(s.get("towers", 99)):
			while p.built < 4 - (n % 2):
				p._complete()
			n += 1
	for p in b.pads:
		if p.built == 0:
			b.remove_child(p)
	b.pads = b.pads.filter(func(p: Node) -> bool: return p.built > 0)
	for i in 40:
		await process_frame
	var road: String = b.level["paths"].keys()[0]
	var ground := func(p: Vector3) -> Vector3: return Vector3(p.x, b.world.height(p.x, p.z), p.z)
	# Kahraman yolun ustunde, verilen derinlikte durur.
	var stand := Vector3(0, 0, 999)
	for q: Vector3 in b.enemies._path(road):
		if absf(q.z - float(s["at"][1])) < absf(stand.z - float(s["at"][1])):
			stand = q
	stand = ground.call(stand + Vector3(s["at"][0], 0, 0))
	b.hero.position = stand
	var fwd := -Vector3(0, 0, 1).rotated(Vector3.UP, s["yaw"])
	var side := -Vector3.UP.cross(fwd)
	var kinds: Array = arg.get("kinds", "clay_soldier,clay_soldier,clay_shield,clay_runner,clay_soldier,clay_thrower,clay_soldier").split(",")
	var hold := 80.0
	for i in int(s.get("ring", 0)):
		var e: Object = b.enemies.spawn(kinds[i % kinds.size()], road, 0.9, 1.0 if i < 22 else hold)
		var a := i * 2.4
		var r := 2.3 + 3.6 * sqrt(i / float(s["ring"]))
		e.pos = ground.call(stand + Vector3(cos(a) * r, 0, sin(a) * r))
	for row in int(s.get("rows", 0)):
		for c in int(s["cols"]):
			var e: Object = b.enemies.spawn(kinds[(row * 3 + c) % kinds.size()], road, 0.8, hold if row > 1 and randf() > float(s.get("frail", 0.0)) else 1.0)
			var x := (c - (int(s["cols"]) - 1) / 2.0) * 1.15 + randf_range(-0.25, 0.25)
			e.pos = ground.call(stand + fwd * (float(s["gap"]) + row * 1.2 + randf_range(-0.25, 0.25) + 0.05 * x * x * -1.0) + side * x)
	if s.has("boss"):
		var e: Object = b.enemies.spawn(arg.get("boss", "boss_king"), road, 0.85, hold)
		e.pos = ground.call(stand + fwd * float(s["boss"][1]) + side * float(s["boss"][0]))
	for e: Object in b.enemies.list:
		var d: Vector3 = stand - e.pos
		e.yaw = atan2(d.x, d.z)
	var face := atan2(fwd.x, fwd.z) if not s.has("ring") else float(s["yaw"])
	b.hero._yaw = face
	b.hero._model.rotation.y = face
	b.hero.hp = b.hero.max_hp
	b.hud.visible = arg.has("hud")
	b.guide.visible = false
	b.hero._ring.visible = false
	var eye := Eye.new()
	eye.b = b
	eye.s = s
	eye.process_priority = 1000
	root.add_child(eye)
	for i in int(float(arg.get("warm", "0.3")) * 30):
		b.hero.hp = b.hero.max_hp
		b.hero.position = stand
		await process_frame
	if s["special"]:
		b.hero._busy = 0.0
		b.hero._special()
	var step := int(arg.get("step", "4"))
	var only := int(arg.get("only", "-1"))   # yalniz bu kare kaydedilir
	for k in (only + 1 if only >= 0 else int(arg.get("frames", "6"))):
		for i in step:
			b.hero.hp = b.hero.max_hp
			b.hero.position = stand
			RenderingServer.render_loop_enabled = i == step - 1 and (only < 0 or k >= only - 1)
			for e: Object in b.enemies.big():
				var d: Vector3 = stand - e.pos
				e.yaw = atan2(d.x, d.z)
			await process_frame
		if only < 0:
			root.get_texture().get_image().save_png("%s/%s_%d.png" % [arg["out"], arg["scene"], k])
		elif k == only:
			root.get_texture().get_image().save_png("%s/%s.png" % [arg["out"], arg["scene"]])
	quit()
