extends Node
## Kalici ilerleme. Cihaza kaydedilir; bozulursa yedekten doner.

const PATH := "user://save.json"
const BACKUP := "user://save.bak"
const VERSION := 3
const HEAT_MIN := -0.15
const HEAT_MAX := 0.6

var ember := 0
var hero := "warrior"
var upgrades := {}      # {"warrior": {"hp": 2, ...}, ...}
var items := {}         # {"emberblade:0": adet, ...}  tur:kademe
var equip := {}         # {"weapon": "emberblade:0", ...}
var talents := {}       # {"t_damage": 2, ...}
var account_xp := 0     # toplam; seviye buradan hesaplanir
var stars := {}         # {"level_01": 3}
var best := {}          # {"endless": dalga}
var days := {}          # {"gift": "2026-01-31", ...} gunluk oduller
var chests := {}        # {"green_valley:0": 1}
var last := 1           # haritada secili bolum
var owned := {}         # {"no_ads": 1} tek seferlik satin almalar
var ads := {}           # {"day": "2026-01-31", "ember": 2} bugun izlenen reklamlar
var sound := 0.8         # efekt seviyesi, 0-1; 0 = kapali
var music := 0.8         # muzik seviyesi
var numbers := true     # savasta hasar sayilari
var shake := true       # telefon titresimi
var heat := 0.0         # kendini ayarlayan zorluk: kolay kazanana dusman sertlesir
var enabled := true     # test botu kayda dokunmaz


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bot"):
			enabled = false
	if enabled and not _read(PATH):
		_read(BACKUP)


func _read(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not d is Dictionary or not d.has("version"):
		return false
	ember = maxi(int(d.get("ember", 0)), 0)
	hero = str(d.get("hero", "warrior"))
	if not hero in GameData.heroes["order"]:
		hero = "warrior"
	numbers = bool(d.get("numbers", true))
	shake = bool(d.get("shake", true))
	var he: Variant = d.get("heat", 0.0)
	heat = clampf(he, HEAT_MIN, HEAT_MAX) if he is float or he is int else 0.0
	sound = _level(d.get("sound"))
	music = _level(d.get("music"))
	owned = {}
	for k: String in _dict(d, "owned"):
		owned[k] = 1
	ads = _dict(d, "ads")
	account_xp = maxi(int(d.get("account_xp", 0)), 0)
	upgrades = {}
	var up := _dict(d, "upgrades")
	for h: String in up:
		upgrades[h] = {}
		for k: String in up[h]:
			upgrades[h][k] = clampi(int(up[h][k]), 0, int(GameData.heroes["upgrades"]["max"]))
	items = {}
	var it := _dict(d, "items")
	for k: String in it:
		if _valid(k) and int(it[k]) > 0:
			items[k] = int(it[k])
	equip = {}
	var eq := _dict(d, "equip")
	for s: String in eq:
		if items.has(eq[s]) and slot_of(eq[s]) == s:
			equip[s] = str(eq[s])
	talents = {}
	var ta := _dict(d, "talents")
	for br: Dictionary in GameData.talents["branches"]:
		for n: Dictionary in br["nodes"]:
			if ta.has(n["id"]):
				talents[n["id"]] = clampi(int(ta[n["id"]]), 0, int(n["max"]))
	stars = {}
	var st := _dict(d, "stars")
	for k: String in st:
		stars[k] = clampi(int(st[k]), 0, 3)
	if not d.has("heat"):
		# Eski kayit: rahat kazandigi bolum sayisina gore basla.
		heat = minf(0.02 * stars.values().count(3), 0.15)
	best = {}
	for k: String in _dict(d, "best"):
		best[k] = maxi(int(d["best"][k]), 0)
	days = {}
	for k: String in _dict(d, "days"):
		days[k] = str(d["days"][k])
	chests = {}
	for k: String in _dict(d, "chests"):
		chests[k] = 1
	last = clampi(int(d.get("last", unlocked())), 1, unlocked())
	return true


## Eski kayitlarda ses yalnizca acik/kapaliydi.
func _level(v: Variant) -> float:
	if v is bool:
		return 0.8 if v else 0.0
	return clampf(v, 0.0, 1.0) if v is float or v is int else 0.8


func _dict(d: Dictionary, key: String) -> Dictionary:
	var v: Variant = d.get(key, {})
	return v if v is Dictionary else {}


func store() -> void:
	if not enabled:
		return
	# Once eskisini yedekle: yazma yarida kesilirse ilerleme kaybolmaz.
	if FileAccess.file_exists(PATH):
		DirAccess.copy_absolute(PATH, BACKUP)
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Kayit yazilamadi: %s" % FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify({"version": VERSION, "ember": ember, "hero": hero, "upgrades": upgrades, "items": items,
		"equip": equip, "talents": talents, "account_xp": account_xp, "stars": stars, "best": best, "days": days, "chests": chests, "last": last, "numbers": numbers, "shake": shake, "heat": heat,
		"sound": sound, "music": music, "owned": owned, "ads": ads}))
	f.close()


# ------------------------------------------------------------- kahraman gelistirme
func level_of(h: String, stat: String) -> int:
	return int((upgrades.get(h, {}) as Dictionary).get(stat, 0))


## Kahraman seviyesi = 1 + alinmis gelistirme sayisi.
func hero_level(h: String) -> int:
	var n := 1
	for k: String in GameData.heroes["upgrades"]["order"]:
		n += level_of(h, k)
	return n


func cost(h: String, stat: String) -> int:
	var u: Dictionary = GameData.heroes["upgrades"]
	var l := level_of(h, stat)
	if l >= int(u["max"]):
		return -1
	return int(round(float(u["cost_base"]) * pow(float(u["cost_growth"]), l)))


func buy(h: String, stat: String) -> bool:
	var c := cost(h, stat)
	if c < 0 or ember < c:
		return false
	ember -= c
	if not upgrades.has(h):
		upgrades[h] = {}
	upgrades[h][stat] = level_of(h, stat) + 1
	store()
	return true


# ------------------------------------------------------------- degerler
## Degistirici listesi: [[{"add": {..}, "mul": {..}}, kat], ...]. Ekler once, carpanlar sonra.
func apply(base: Dictionary, list: Array) -> Dictionary:
	var s := base.duplicate()
	var mul := {}
	for m: Array in list:
		var add: Dictionary = m[0].get("add", {})
		for k: String in add:
			s[k] = float(s.get(k, 0.0)) + float(add[k]) * float(m[1])
		var mu: Dictionary = m[0].get("mul", {})
		for k: String in mu:
			mul[k] = float(mul.get(k, 0.0)) + float(mu[k]) * float(m[1])
	for k: String in mul:
		s[k] = float(s.get(k, 0.0)) * maxf(1.0 + float(mul[k]), 0.2)
	return s


## Sinira dayanan degerin fazlasi bosa gitmez: kritik sansi kritik gucune, zirh cana doner.
func settle(s: Dictionary) -> Dictionary:
	var over := float(s.get("crit", 0.0)) - 1.0
	if over > 0.0:
		s["crit"] = 1.0
		s["crit_power"] = float(s["crit_power"]) + over * 2.0
	over = float(s.get("armor", 0.0)) - 0.8
	if over > 0.0:
		s["armor"] = 0.8
		s["hp"] = float(s["hp"]) * (1.0 + over)
	return s


## Taban + gelistirme + ustalik + ekipman + yetenek agaci.
func stats(h: String) -> Dictionary:
	var cfg: Dictionary = GameData.heroes[h]
	var s: Dictionary = (GameData.heroes["shared"] as Dictionary).duplicate()
	s.merge(cfg["stats"], true)
	var per: Dictionary = GameData.heroes["upgrades"]["per_level"]
	for k: String in per:
		s[k] = float(s[k]) * (1.0 + float(per[k]) * level_of(h, k))
	var list: Array = []
	for m: Dictionary in cfg["mastery"]:
		if hero_level(h) >= int(m["level"]):
			list.append([m, 1])
	for slot: String in equip:
		list.append([item_cfg(equip[slot]), item_scale(equip[slot])])
	for br: Dictionary in GameData.talents["branches"]:
		for n: Dictionary in br["nodes"]:
			if int(talents.get(n["id"], 0)) > 0:
				list.append([n, talents[n["id"]]])
	if GameData.talents.has("per_level"):
		list.append([GameData.talents["per_level"], int(account()["level"]) - 1])
	if mastered():
		list.append([GameData.talents["surplus"], points()])
	return settle(apply(s, list))


# ------------------------------------------------------------- ekipman
func _valid(key: String) -> bool:
	return GameData.items["list"].has(key.get_slice(":", 0)) and int(key.get_slice(":", 1)) in range((GameData.items["scale"] as Array).size())


func item_cfg(key: String) -> Dictionary:
	return GameData.items["list"][key.get_slice(":", 0)]


func rarity(key: String) -> int:
	return int(key.get_slice(":", 1))


func item_scale(key: String) -> float:
	return float(GameData.items["scale"][rarity(key)])


func slot_of(key: String) -> String:
	return item_cfg(key)["slot"]


func roll_item() -> String:
	var w: Array = GameData.items["drop_weights"]
	var r := randf() * float(w.reduce(func(a: float, c: float) -> float: return a + c, 0.0))
	var tier := 0
	for i in w.size():
		r -= float(w[i])
		if r <= 0.0:
			tier = i
			break
	return "%s:%d" % [(GameData.items["list"] as Dictionary).keys().pick_random(), tier]


func add_item(key: String, n := 1) -> void:
	items[key] = int(items.get(key, 0)) + n
	if int(items[key]) <= 0:
		items.erase(key)


func wear(key: String) -> void:
	equip[slot_of(key)] = key
	store()


func unwear(slot: String) -> void:
	equip.erase(slot)
	store()


## Tek sayida guc: her gelistirme, esya ve yetenek bunu artirir. eq verilirse o esyalarla hesaplanir.
func power(h: String, eq: Variant = null) -> int:
	var keep := equip
	if eq != null:
		equip = eq
	var s := stats(h)
	equip = keep
	var shots0 := float((GameData.heroes[h]["stats"] as Dictionary).get("shots", 1))
	var hit := float(s["damage"]) * float(s["attack_speed"]) / float(s["attack_interval"])
	hit *= (1.0 + float(s["crit"]) * (float(s["crit_power"]) - 1.0)) * (1.0 + 0.4 * (float(s["shots"]) - shots0))
	var p := hit * 2.0 + float(s["hp"]) * 0.35 / (1.0 - float(s["armor"]) * 0.6)
	p += float(s["speed"]) * 5.0 + float(s["pickup_radius"]) * 4.0 + float(s["range"]) * 3.0 + float(s["splash"]) * 10.0 + float(s["arc"]) * 0.1
	p += float(s["thorns"]) * 25.0 + float(s["heal_kill"]) * 8.0 + float(s["gold_bonus"]) * 80.0 + float(s["stun"]) * 20.0
	p += float(s["special_power"]) * 10.0 + (40.0 - float(s["special_need"])) * 1.2
	p += (float(s["tower_damage"]) - 1.0) * 60.0 + (float(s["tower_speed"]) - 1.0) * 60.0 + (float(s["wall_hp"]) - 1.0) * 50.0
	p += (float(s["repair"]) - 1.0) * 12.0 + float(s["wall_regen"]) * 5000.0 + float(s["start_gold"])
	return roundi(p)


## Bu esya takilsa guc ne kadar degisir?
func power_gain(h: String, key: String) -> int:
	var eq := equip.duplicate()
	eq[slot_of(key)] = key
	return power(h, eq) - power(h)


## Birlestirmeye girebilecek parcalar: ayni yuva, ayni kademe.
func merge_pool(key: String) -> int:
	var n := 0
	for k: String in items:
		if slot_of(k) == slot_of(key) and rarity(k) == rarity(key):
			n += int(items[k])
	return n


func can_merge(key: String) -> bool:
	return rarity(key) < (GameData.items["scale"] as Array).size() - 1 and merge_pool(key) >= int(GameData.items["merge_count"])


## Secilen tur bir ust kademeye cikar. Takili olmayan parcalar once harcanir.
func merge(key: String) -> String:
	if not can_merge(key):
		return ""
	var slot := slot_of(key)
	var worn: String = equip.get(slot, "")
	var out := "%s:%d" % [key.get_slice(":", 0), rarity(key) + 1]
	add_item(key, -1)
	var left := int(GameData.items["merge_count"]) - 1
	var keys: Array = items.keys().filter(func(k: String) -> bool: return slot_of(k) == slot and rarity(k) == rarity(key))
	# Sira: baska turler, ayni tur, en son takili olan.
	keys.sort_custom(func(a: String, c: String) -> bool: return int(a == worn) * 2 + int(a == key) < int(c == worn) * 2 + int(c == key))
	for k: String in keys:
		var take := mini(left, int(items[k]))
		add_item(k, -take)
		left -= take
	add_item(out)
	if worn != "" and not items.has(worn):
		equip[slot] = out
	store()
	return out


## Fazla parca Kor'a cevrilir. Takili olan son parca eritilemez.
func can_melt(key: String) -> bool:
	return int(items.get(key, 0)) > (1 if equip.get(slot_of(key), "") == key else 0)


func melt(key: String) -> int:
	if not can_melt(key):
		return 0
	add_item(key, -1)
	var gain := int(GameData.items["melt"][rarity(key)])
	ember += gain
	store()
	return gain


# ------------------------------------------------------------- hesap seviyesi ve yetenek agaci
func account() -> Dictionary:
	var lv := 1
	var left := account_xp
	var need := int(GameData.talents["xp_base"])
	while left >= need:
		left -= need
		lv += 1
		need += int(GameData.talents["xp_step"])
	return {"level": lv, "xp": left, "need": need}


func points() -> int:
	var used := 0
	for k: String in talents:
		used += int(talents[k])
	return int(account()["level"]) - 1 - used


func can_learn(branch: int, tier: int) -> bool:
	var nodes: Array = GameData.talents["branches"][branch]["nodes"]
	var id: String = nodes[tier]["id"]
	return points() > 0 and int(talents.get(id, 0)) < int(nodes[tier]["max"]) and is_open(branch, tier)


func is_open(branch: int, tier: int) -> bool:
	return tier == 0 or int(talents.get(GameData.talents["branches"][branch]["nodes"][tier - 1]["id"], 0)) > 0


func learn(branch: int, tier: int) -> bool:
	if not can_learn(branch, tier):
		return false
	var id: String = GameData.talents["branches"][branch]["nodes"][tier]["id"]
	talents[id] = int(talents.get(id, 0)) + 1
	store()
	return true


## Agactaki her yetenek en ust seviyede mi? Oyleyse kalan puanlar "Ustalik" olur.
func mastered() -> bool:
	for br: Dictionary in GameData.talents["branches"]:
		for n: Dictionary in br["nodes"]:
			if int(talents.get(n["id"], 0)) < int(n["max"]):
				return false
	return true


func reset_talents() -> void:
	talents.clear()
	store()


# ------------------------------------------------------------- bolumler
## Acik olan en ileri bolum.
func unlocked() -> int:
	var n := 1
	while n < Stage.count() and int(stars.get("level_%02d" % n, 0)) > 0:
		n += 1
	return n


func beaten(n: int) -> bool:
	return int(stars.get("level_%02d" % n, 0)) > 0


func region_stars(id: String) -> int:
	var sum := 0
	for n in range(1, Stage.count() + 1):
		if Stage.region_of(n) == id:
			sum += int(stars.get("level_%02d" % n, 0))
	return sum


func mode_open(mode: String) -> bool:
	return beaten(int(GameData.modes[mode]["unlock"]))


func first_today(what: String) -> bool:
	return days.get(what, "") != Stage.today()


## Sandik durumu: 0 = kapali, 1 = alinabilir, 2 = alindi.
func chest_state(region: String, i: int) -> int:
	if chests.has("%s:%d" % [region, i]):
		return 2
	return int(region_stars(region) >= int(GameData.modes["chests"]["stars"][i]))


func open_chest(region: String, i: int) -> Dictionary:
	if chest_state(region, i) != 1:
		return {}
	var c: Dictionary = GameData.modes["chests"]
	chests["%s:%d" % [region, i]] = 1
	return _give(int(c["ember"][i]), [_item_of(int(c["rarity"][i]))])


func take_gift() -> Dictionary:
	if not first_today("gift"):
		return {}
	days["gift"] = Stage.today()
	var g: Dictionary = GameData.modes["gift"]
	var list: Array[String] = []
	for i in int(g["items"]):
		list.append(roll_item())
	return _give(int(g["ember"]), list)


func _item_of(tier: int) -> String:
	return "%s:%d" % [(GameData.items["list"] as Dictionary).keys().pick_random(), tier]


func _give(gain: int, list: Array) -> Dictionary:
	ember += gain
	for k: String in list:
		_receive(k)
	store()
	return {"ember": gain, "loot": list, "points": 0}


## Yuvanin ilk esyasi kendiliginden takilir. Oyuncu yuvayi bilerek bosalttiysa dokunulmaz.
func _receive(k: String) -> void:
	var first := true
	for o: String in items:
		first = first and slot_of(o) != slot_of(k)
	add_item(k)
	if first:
		equip[slot_of(k)] = k


# ------------------------------------------------------------- reklam ve magaza
func ads_seen(place: String) -> int:
	return int(ads.get(place, 0)) if ads.get("day", "") == Stage.today() else 0


func count_ad(place: String) -> void:
	if ads.get("day", "") != Stage.today():
		ads = {"day": Stage.today()}
	ads[place] = int(ads.get(place, 0)) + 1
	store()


## Magazadaki "izle kazan" odulu.
func ad_reward(place: String) -> Dictionary:
	var c: Dictionary = Shop.cfg["ads"][place]
	var list: Array[String] = []
	for i in int(c.get("items", 0)):
		list.append(roll_item())
	return _give(int(c.get("ember", 0)), list)


func receive_product(p: Dictionary) -> Dictionary:
	if p.get("once", false):
		owned[p["id"]] = 1
	return _give(int(p.get("ember", 0)), [_item_of(int(p["rarity"]))] if p.has("rarity") else [])


func add_ember(n: int) -> void:
	ember += n
	store()


# ------------------------------------------------------------- savas sonu
func finish_battle(pick: Dictionary, won: bool, n_stars: int, kills: int, waves: int, loot: Array[String]) -> Dictionary:
	var mode: String = pick["mode"]
	var n := int(pick["n"]) if mode == "campaign" else unlocked()
	var r: Dictionary = GameData.heroes["rewards"]
	var x: Dictionary = GameData.talents["xp_reward"]
	var k := 1.0 + float(r["per_stage"]) * (n - 1)
	if pick.get("hard", false):
		k *= float(GameData.levels["hard"]["reward"])
	var bonus := func(c: Dictionary) -> float: return kills * float(c["per_kill"]) + (int(c["win"]) + n_stars * int(c["per_star"]) if won else 0)
	var gain := int(bonus.call(r) * k)
	var before := int(account()["level"])
	var record := false
	if mode == "campaign":
		var id := Stage.key(pick)
		stars[id] = maxi(int(stars.get(id, 0)), n_stars)
	elif waves > int(best.get(mode, 0)):
		best[mode] = waves
		record = mode == "endless"
	if won and GameData.modes.has(mode) and (GameData.modes[mode] as Dictionary).has("bonus") and first_today(mode):
		days[mode] = Stage.today()
		var bo: Dictionary = GameData.modes[mode]["bonus"]
		gain += int(bo["ember"])
		for i in int(bo["items"]):
			loot.append(roll_item())
	ember += gain
	if mode == "campaign":
		# Zorlanmadan kazananin bir sonraki savasi sertlesir, kaybedeninki yumusar.
		var hc: Dictionary = GameData.levels["heat"]
		heat = clampf(heat + (float(hc["win"][n_stars - 1]) if won else float(hc["lose"])), HEAT_MIN, HEAT_MAX)
	account_xp += int(bonus.call(x))
	for i in loot:
		_receive(i)
	store()
	return {"ember": gain, "loot": loot, "points": int(account()["level"]) - before, "record": record}


## Denge testi: n. bolume gelmis ortalama bir oyuncunun gucunu kurar (kayda yazilmaz).
func pretend(n: int) -> void:
	enabled = false
	var h := hero
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--hero="):
			h = a.trim_prefix("--hero=")
	ember = 0
	account_xp = 0
	upgrades = {}
	items = {}
	equip = {}
	talents = {}
	stars = {}
	heat = 0.0
	for i in range(1, n):
		var loot: Array[String] = [roll_item(), roll_item()]
		finish_battle({"mode": "campaign", "n": i}, true, 2, 170, 6, loot)
	heat = 0.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--heat="):
			heat = float(a.trim_prefix("--heat="))
	while true:
		var pickd := ""
		for k: String in ["damage", "hp", "speed", "pickup_radius"]:
			var c := cost(h, k)
			if c >= 0 and c <= ember and (pickd == "" or c < cost(h, pickd)):
				pickd = k
		if pickd == "":
			break
		buy(h, pickd)
	var again := true
	while again:
		again = false
		for k: String in items.keys():
			if items.has(k) and can_merge(k):
				merge(k)
				again = true
	for k: String in items:
		if not equip.has(slot_of(k)) or rarity(k) > rarity(equip[slot_of(k)]):
			equip[slot_of(k)] = k
	for t in 4:
		for br in 3:
			while can_learn(br, t):
				learn(br, t)
