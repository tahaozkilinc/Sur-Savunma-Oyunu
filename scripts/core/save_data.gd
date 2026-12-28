extends Node
## Kalici ilerleme. Cihaza kaydedilir; bozulursa yedekten doner.

const PATH := "user://save.json"
const BACKUP := "user://save.bak"
const VERSION := 2

var ember := 0
var hero := "warrior"
var upgrades := {}      # {"warrior": {"hp": 2, ...}, ...}
var items := {}         # {"emberblade:0": adet, ...}  tur:kademe
var equip := {}         # {"weapon": "emberblade:0", ...}
var talents := {}       # {"t_damage": 2, ...}
var account_xp := 0     # toplam; seviye buradan hesaplanir
var stars := {}         # {"level_01": 3}
var locale := ""
var fast := false       # sabit dusuk grafik kalitesi
var enabled := true     # test botu kayda dokunmaz


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bot"):
			enabled = false
	if enabled and not _read(PATH):
		_read(BACKUP)
	if locale != "":
		TranslationServer.set_locale(locale)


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
	locale = str(d.get("locale", ""))
	fast = bool(d.get("fast", false))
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
	return true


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
		"equip": equip, "talents": talents, "account_xp": account_xp, "stars": stars, "locale": locale, "fast": fast}))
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
	return apply(s, list)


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


func reset_talents() -> void:
	talents.clear()
	store()


# ------------------------------------------------------------- savas sonu
func finish_battle(level: String, won: bool, n_stars: int, kills: int, loot: Array[String]) -> Dictionary:
	var r: Dictionary = GameData.heroes["rewards"]
	var x: Dictionary = GameData.talents["xp_reward"]
	var bonus := func(c: Dictionary) -> int: return int(kills * float(c["per_kill"])) + (int(c["win"]) + n_stars * int(c["per_star"]) if won else 0)
	var gain: int = bonus.call(r)
	var before := int(account()["level"])
	ember += gain
	account_xp += int(bonus.call(x))
	stars[level] = maxi(int(stars.get(level, 0)), n_stars)
	for k in loot:
		add_item(k)
		if not equip.has(slot_of(k)):
			equip[slot_of(k)] = k
	store()
	return {"ember": gain, "loot": loot, "points": int(account()["level"]) - before}
