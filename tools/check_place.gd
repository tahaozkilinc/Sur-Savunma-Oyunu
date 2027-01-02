extends SceneTree
## Yerlesim denetimi: 30 bolumde yolda, suda, surda, yamacta ya da ic ice duran cisim ve gidilemeyen alan arar.
## godot --headless --path . -s tools/check_place.gd -- --part=0   (0-3: bolumler dorde bolunur)


## Kendi kapisindan cikan patika evin kendisine deger: bu hata degildir; ana yol ve sokak sayilir.
## Ana yol kulenin kapisina varir; kule de sayilmaz.
func _home(w, sv: int, s: Vector3) -> bool:
	if Vector2(s.x, s.y).distance_to(w.VILLAGES[sv]["tower"]) < 0.01: return true
	for q: Array in w.VILLAGES[sv]["put"]:
		if Vector2(q[1], q[2]).distance_to(Vector2(s.x, s.y)) < 0.01 and q[0] in ["cottage_1", "cottage_2", "windmill"]:
			var p := Vector3(s.x, 0, s.y)
			var at: int = 2
			for o: Array in w.VILLAGES[sv]["put"]:
				if o == q: break
				if o[0] in ["cottage_1", "cottage_2", "windmill"]: at += 1
			for i in w.lanes.size():
				if i != at and w.lanes[i][0].get_closest_point(p).distance_to(p) - w.lanes[i][1] < s.z * 0.9 - 0.1: return false
			return true
	return false


func _initialize() -> void: _run()
func _run() -> void:
	await process_frame
	root.get_node("SaveData").enabled = false
	var part := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="): part = int(a.trim_prefix("--part="))
	var St = load("res://scripts/core/stage.gd")
	for n in range(1 + part, 31, 4):
		St.pick = {"mode": "campaign", "n": n, "hard": false}
		change_scene_to_file("res://scenes/battle.tscn")
		for i in 3: await process_frame
		var b = current_scene; b.set_process(false)
		var w = b.world
		var sv: int = b.level["scene"]["village"]
		var out := []
		for s: Vector3 in w.solids:
			var p := Vector3(s.x, 0, s.y)
			for d in b.level["pads"]:
				var q := Vector2(s.x - float(d["x"]), s.y - float(d["z"])).length()
				if q < s.z + 1.7: out.append("alan-cisim %s %.1f,%.1f r%.1f pay %.2f" % [d["type"], s.x, s.y, s.z, q - s.z])
			if s.y > 0 and w._road_dist(p) < s.z + 1.5: out.append("yolda cisim %s %.2f" % [s, w._road_dist(p)])
			if s.y < 6 and w._lane_gap(p) < s.z * 0.9 - 0.1 and not _home(w, sv, s): out.append("koy yolunda %s bosluk %.2f" % [s, w._lane_gap(p)])
			if w.water_dist(p) < -1.3: out.append("suda %s %.2f" % [s, w.water_dist(p)])
			if absf(s.y) < s.z + 0.5: out.append("surda %s" % s)
			var lo := INF; var hi := -INF
			for k in 8:
				var v := Vector2.from_angle(k * PI / 4) * s.z
				var h: float = w.height(s.x + v.x, s.y + v.y); lo = minf(lo, h); hi = maxf(hi, h)
			if hi - lo > 0.95 and s.z > 1.15 and s.y > 0: out.append("egimde %s %.2f" % [s, hi - lo])
			for t: Vector3 in w.solids:
				if t != s and t.x < s.x and Vector2(s.x - t.x, s.y - t.y).length() < (s.z + t.z) * 0.9: out.append("ic ice %s %s" % [s, t])
		for d in b.level["pads"]:
			var p := Vector3(float(d["x"]), 0, float(d["z"]))
			if p.z > 0 and w._road_dist(p) < 3.0: out.append("alan yolda %s %.2f" % [d["type"], w._road_dist(p)])
			if w.water_dist(p) < 1.7: out.append("alan suda %s %.2f" % [d["type"], w.water_dist(p)])
			if w.has_method("height"):
				var m := 0.0
				for k in 8:
					var v := Vector2.from_angle(k * PI / 4) * 1.6
					m = maxf(m, absf(w.height(p.x + v.x, p.z + v.y) - w.height(p.x, p.z)))
				if m > 0.45: out.append("alan egri %s %.2f" % [d["type"], m])
		# ulasilabilirlik: 0.5 m izgara, kahraman yaricapi 0.35, kule kurulu
		var R: Rect2 = Rect2(-20.5, -18.5, 41, 55)
		var W := int(R.size.x * 2) + 1; var H := int(R.size.y * 2) + 1
		var blok := PackedByteArray(); blok.resize(W * H)
		var all: Array = w.solids.duplicate()
		for s: Vector3 in all:
			for iz in range(maxi(int((s.y - s.z - 1 - R.position.y) * 2), 0), mini(int((s.y + s.z + 1 - R.position.y) * 2) + 2, H)):
				for ix in range(maxi(int((s.x - s.z - 1 - R.position.x) * 2), 0), mini(int((s.x + s.z + 1 - R.position.x) * 2) + 2, W)):
					if Vector2(R.position.x + ix * 0.5 - s.x, R.position.y + iz * 0.5 - s.y).length() < s.z + 0.35: blok[iz * W + ix] = 1
		var q := [Vector2i(int((b.hero.HOME.x - R.position.x) * 2), int((b.hero.HOME.z - R.position.y) * 2))]
		var seen := {q[0]: true}
		while q.size():
			var c: Vector2i = q.pop_back()
			for e: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var f := c + e
				if f.x < 0 or f.y < 0 or f.x >= W or f.y >= H or seen.has(f) or blok[f.y * W + f.x]: continue
				seen[f] = true; q.append(f)
		var free := 0
		for x in blok: free += int(x == 0)
		if free - seen.size() > 6: out.append("ulasilamaz %d hucre / %d" % [free - seen.size(), free])
		for d in b.level["pads"]:
			if not seen.has(Vector2i(int((float(d["x"]) - R.position.x) * 2), int((float(d["z"]) - R.position.y) * 2))): out.append("ALANA GIDILEMEZ %s" % d["type"])
		print("== %d %s koy%d %s" % [n, b.level["map"], sv, "ok" if out.is_empty() else ""])
		for o in out: print("   ", o)
	quit()
