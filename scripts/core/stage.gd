class_name Stage
extends RefCounted
## Bolum verisini data/levels.json ve data/modes.json icinden kurar.
## Secim: {"mode": "campaign"|"endless"|"daily"|"bosses", "n": bolum, "hard": bool}

static var pick := {"mode": "campaign", "n": 1, "hard": false}


static func count() -> int:
	return (GameData.levels["campaign"] as Array).size()


static func key(p: Dictionary) -> String:
	return "level_%02d%s" % [p["n"], "h" if p.get("hard", false) else ""]


static func region_of(n: int) -> String:
	var ids: Array = (GameData.levels["regions"] as Dictionary).keys()
	return ids[clampi((n - 1) / int(GameData.levels["region_size"]), 0, ids.size() - 1)]


static func today() -> String:
	return Time.get_date_string_from_system()


## Gunun savasi: tarih ayni kaldikca harita ve kurallar ayni kalir.
static func daily() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("fener" + today())
	var maps: Array = (GameData.levels["maps"] as Dictionary).keys()
	var regions: Array = (GameData.levels["regions"] as Dictionary).keys()
	var pool: Array = (GameData.modes["mutators"] as Dictionary).keys()
	var rules := []
	for i in 2:
		var k := rng.randi() % pool.size()
		rules.append(pool[k])
		pool.remove_at(k)
	return {"map": maps[rng.randi() % maps.size()], "region": regions[rng.randi() % regions.size()], "rules": rules, "flip": rng.randf() < 0.5}


static func make(p: Dictionary) -> Dictionary:
	var data := GameData.levels
	var mode: String = p["mode"]
	var n := int(p["n"])
	if mode != "campaign":
		n = clampi(SaveData.unlocked(), 3, count())
	var src: Dictionary = data["campaign"][n - 1]
	var w: Dictionary = data["waves"]
	var lv := {
		"mode": mode, "n": n, "region": region_of(n), "map": src["map"], "look": src["look"], "flip": bool(src.get("flip", false)), "stars": data["stars"], "enemies": src["enemies"],
		"hp": float(src["hp"]), "damage": 1.0 + float(data["damage_step"]) * (n - 1), "count": float(src.get("count", 1.0)),
		"speed": float(data["pace"]), "scale": 1.0, "wall_hp": float(data["wall_hp"]) + float(data["wall_step"]) * (n - 1),
		"start_gold": int(data["start_gold"]), "total": int(src["waves"]), "boss": src["boss"], "rules": [],
		"base": w,
	}
	# Zorluk ilk bolumlerde yumusak baslar, "full" bolumunde tam gucune ulasir.
	var tg: Dictionary = data["tough"]
	var ramp := clampf(float(n - int(tg["from"])) / float(int(tg["full"]) - int(tg["from"])), 0.0, 1.0)
	lv["hp"] *= lerpf(1.0, float(tg["hp"]), ramp)
	lv["damage"] *= lerpf(float(tg["damage_start"]), float(tg["damage"]), ramp)
	# Kendini ayarlayan zorluk (SaveData.heat): 1. bolumde yok, sonra oyuncunun basarisina gore.
	if n > 1:
		lv["hp"] *= 1.0 + SaveData.heat
		lv["damage"] *= 1.0 + SaveData.heat * 0.6
	lv["elite"] = data["elite"] if n >= int(data["elite"]["from"]) else {}
	if mode == "campaign":
		if n == 1 and not p.get("hard", false):
			lv.merge(data["first"], true)
		if p.get("hard", false):
			lv["hp"] *= float(data["hard"]["hp"])
			lv["damage"] *= float(data["hard"]["damage"])
	else:
		var m: Dictionary = GameData.modes[mode]
		lv["hp"] *= float(m["hp"])
		match mode:
			"endless":
				lv["total"] = 9999
			"bosses":
				lv["total"] = (m["list"] as Array).size()
				lv["map"] = "b"
			"daily":
				var d := daily()
				lv["map"] = d["map"]
				lv["region"] = d["region"]
				lv["look"] = d["region"]
				lv["flip"] = d["flip"]
				lv["rules"] = d["rules"]
				lv["total"] = int(m["waves"])
				for r: String in d["rules"]:
					var e: Dictionary = GameData.modes["mutators"][r].get("enemy", {})
					for k: String in e:
						lv[k] = float(lv[k]) * float(e[k])
	# Ayni yol ikinci gelisinde aynalanir, baska bolgede ve baska yapilarla gorunur.
	var side := -1.0 if lv["flip"] else 1.0
	lv["paths"] = {}
	for id: String in data["maps"][lv["map"]]:
		lv["paths"][id] = _mirror(data["maps"][lv["map"]][id], side)
	lv["scene"] = (data["scenes"][lv["map"]] as Dictionary).duplicate()
	for k: String in ["river", "lakes"]:
		if (lv["scene"] as Dictionary).has(k):
			lv["scene"][k] = _mirror(lv["scene"][k], side)
	lv["pads"] = []
	for pad: Dictionary in data["pads"]:
		if n < int(pad.get("from", 1)):
			continue
		var c := pad.duplicate()
		if pad.has("road"):
			# Yol kenari: yeri haritaya gore degisir (tools/place_pads.py secer).
			var spots: Array = data["roadside"][lv["map"]]
			if int(pad["road"]) >= spots.size():
				continue
			var spot: Array = spots[int(pad["road"])]
			c.merge({"x": float(spot[0]) * side, "z": spot[1]})
		if pad.has("becomes") and n >= int(pad["becomes"][1]):
			c["type"] = pad["becomes"][0]
		if mode == "bosses" and c.has("after_wave"):
			c["after_wave"] = 0
		lv["pads"].append(c)
	return lv


static func _mirror(pts: Array, side: float) -> Array:
	return pts.map(func(p: Array) -> Array: return [float(p[0]) * side] + p.slice(1))


## i. dalga (0'dan baslar).
static func wave(lv: Dictionary, i: int) -> Dictionary:
	if lv.has("waves"):
		return lv["waves"][i]
	var b: Dictionary = lv["base"]
	var total := int(lv["total"])
	var mode: String = lv["mode"]
	var hp := float(lv["hp"])
	var paths: Array = (lv["paths"] as Dictionary).keys()
	var groups: Array[Dictionary] = []
	if mode == "bosses":
		var boss: String = GameData.modes["bosses"]["list"][i]
		hp *= 1.0 + 0.3 * i
		groups.append({"enemy": boss, "path": "main", "count": 1, "interval": 1.0, "wait": 1.0})
		groups.append({"enemy": _any(lv), "path": "main", "count": 34 + i * 12, "interval": 0.22, "wait": 3.0})
		return {"delay": 34.0 if i else 6.0, "hp": hp, "groups": groups}
	var budget := float(b["base"]) * float(lv["count"])
	if mode == "endless":
		budget *= minf(0.4 + i * 0.1, 1.0 + i * float(b["endless_count"]) * 0.4)
		hp *= pow(1.0 + float(b["endless_growth"]), i)
	else:
		budget *= lerpf(float(b["first"]), 1.0, float(i) / maxf(total - 1, 1))
		hp *= 1.0 + float(b["hp_step"]) * i * 5.0 / maxf(total - 1, 1)
	# Bolumun yeni dusmani en gec ucuncu dalgada gorunsun; agirlar ilk dalgada gelmesin.
	var kinds: Dictionary = lv["enemies"]
	var use := {}
	var sum := 0.0
	for id: String in kinds:
		var heavy := float(GameData.enemies[id]["cost"]) > 2.5
		if (i == 0 and use.size() > 0) or (heavy and i < 2):
			continue
		use[id] = float(kinds[id])
		sum += float(kinds[id])
	var k := 0
	for id: String in use:
		var c := maxi(roundi(budget * float(use[id]) / sum / maxf(float(GameData.enemies[id]["cost"]), 0.5)), 1)
		var stream := float(b["stream"]) * (0.75 + 0.25 * minf(budget / float(b["base"]), 1.4))
		var lanes := paths.size() if c >= paths.size() * 2 else 1
		for j in lanes:
			var part := c / lanes + int(j < c % lanes)
			groups.append({"enemy": id, "path": paths[(j + (i + k if lanes == 1 else 0)) % paths.size()], "count": part,
				"interval": clampf(stream / maxf(part, 1), 0.12, 6.0), "wait": 0.4 * j + 1.5 * k})
		k += 1
	var last := i == total - 1
	if last or (mode == "endless" and i % 5 == 4):
		var boss2: String = lv["boss"]
		if mode == "endless":
			boss2 = ["clay_captain", "boss_king", "boss_bull", "boss_ice"][(i / 5) % 4]
		groups.append({"enemy": boss2, "path": "main", "count": 1, "interval": 1.0, "wait": 8.0})
	return {"delay": float(b["delay"]) if i else float(b["start_delay"]), "hp": hp, "groups": groups, "start_at": 0.25 if i == 0 else 0.0}


static func _any(lv: Dictionary) -> String:
	return (lv["enemies"] as Dictionary).keys()[0]


## Prewarm icin bolumde gorulebilecek dusman turleri.
static func kinds(lv: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var add := func(id: String) -> void:
		if not id in out:
			out.append(id)
	for id: String in lv["enemies"]:
		add.call(id)
	if lv.has("waves"):
		for w: Dictionary in lv["waves"]:
			for g: Dictionary in w["groups"]:
				add.call(g["enemy"])
	add.call(lv["boss"])
	if lv["mode"] == "endless":
		for id: String in ["clay_captain", "boss_king", "boss_bull", "boss_ice"]:
			add.call(id)
	if lv["mode"] == "bosses":
		for id: String in GameData.modes["bosses"]["list"]:
			add.call(id)
	for id in out.duplicate():
		var c: Dictionary = GameData.enemies[id]
		if c.has("split"):
			add.call(c["split"][0])
		for a: Dictionary in c.get("abilities", []):
			if a.has("type"):
				add.call(a["type"])
	return out
