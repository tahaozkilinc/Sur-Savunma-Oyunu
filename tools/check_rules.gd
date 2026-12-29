extends SceneTree
## Hata avcisi: bot oynarken her karede fizik ve mantik kurallarini denetler.
## godot --headless --path . -s tools/check_rules.gd --fixed-fps 30 -- --bot --level=7 --as=7

var bad := {}
var b: Node


func _initialize() -> void:
	change_scene_to_file("res://scenes/battle.tscn")
	_run()


func fail(k: String, info: Variant) -> void:
	if not bad.has(k):
		bad[k] = [0, info]
	bad[k][0] += 1


func _run() -> void:
	for i in 3:
		await process_frame
	b = current_scene
	var W: Array = b.world.solids
	for p in b.pads:
		for s: Vector3 in W:
			if Vector2(p.position.x - s.x, p.position.z - s.y).length() < s.z + 0.4:
				fail("alan bir cismin icinde", [p.position, s])
	for k: String in b.level["paths"]:
		for s: Vector3 in W:
			for i in 60:
				var q: Vector3 = b.world.curves[k].sample_baked(b.world.curves[k].get_baked_length() * i / 59.0)
				if Vector2(q.x - s.x, q.z - s.y).length() < s.z + 0.5:
					fail("yolun ustunde cisim", [k, q, s])
	var deep := 0
	var last_gold := 0
	var idle := 0
	var n := 0
	while is_instance_valid(b) and not b.over and n < 30 * 420:
		await process_frame
		n += 1
		if not is_instance_valid(b):
			break
		var h: Vector3 = b.hero.position
		if not h.is_finite():
			fail("kahraman konumu bozuk", h)
		if not Hero.BOUNDS.grow(0.1).has_point(Vector2(h.x, h.z)):
			fail("kahraman saha disinda", h)
		var inside := false
		for s: Vector3 in b.world.solids:
			if Vector2(h.x - s.x, h.z - s.y).length() < s.z + 0.05:
				inside = true
		deep = deep + 1 if inside else 0
		if deep > 12:
			fail("kahraman cismin icinde", [h, n])
		if b.gold < 0:
			fail("eksi altin", b.gold)
		idle = idle + 1 if b.enemies.alive_count() == 0 and b.wave >= b.wave_count() else 0
		if idle > 240:
			fail("dusman bitti ama savas bitmedi", n)
		if b.wall.hp < 0.0 or b.wall.hp > b.wall.max_hp + 0.01:
			fail("sur cani sinir disi", b.wall.hp)
		for e in b.enemies.list:
			if not e.pos.is_finite():
				fail("dusman konumu bozuk", e.type)
			elif e.pos.z < 0.2 and not e.dead:
				fail("dusman surun icinde", [e.type, e.pos])
			if e.hp <= 0.0 and not e.dead:
				fail("olu dusman yasiyor", e.type)
			if e.dist > e.length + 0.01:
				fail("dusman yolun disinda", [e.type, e.dist])
	if n >= 30 * 420:
		fail("savas bitmiyor", [b.wave, b.enemies.alive_count(), b.time])
	quit()


func _finalize() -> void:
	print("KURAL ", "tamam" if bad.is_empty() else str(bad))
