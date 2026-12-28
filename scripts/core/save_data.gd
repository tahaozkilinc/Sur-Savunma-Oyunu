extends Node
## Kalici ilerleme. Cihaza kaydedilir; bozulursa yedekten doner.

const PATH := "user://save.json"
const BACKUP := "user://save.bak"
const VERSION := 1

var ember := 0
var hero := "warrior"
var upgrades := {}      # {"warrior": {"hp": 2, ...}, ...}
var locale := ""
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
	upgrades = {}
	var up: Variant = d.get("upgrades", {})
	if up is Dictionary:
		for h: String in up:
			upgrades[h] = {}
			for k: String in up[h]:
				upgrades[h][k] = clampi(int(up[h][k]), 0, int(GameData.heroes["upgrades"]["max"]))
	return true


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
	f.store_string(JSON.stringify({"version": VERSION, "ember": ember, "hero": hero, "upgrades": upgrades, "locale": locale}))
	f.close()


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


## Taban deger + gelistirmeler + ustaliklar.
func stats(h: String) -> Dictionary:
	var cfg: Dictionary = GameData.heroes[h]
	var s: Dictionary = (GameData.heroes["shared"] as Dictionary).duplicate()
	s.merge(cfg["stats"], true)
	var per: Dictionary = GameData.heroes["upgrades"]["per_level"]
	for k: String in per:
		s[k] = float(s[k]) * (1.0 + float(per[k]) * level_of(h, k))
	for m: Dictionary in cfg["mastery"]:
		if hero_level(h) >= int(m["level"]):
			for k: String in m["add"]:
				s[k] = float(s.get(k, 0.0)) + float(m["add"][k])
	return s


func reward(won: bool, stars: int, kills: int) -> int:
	var r: Dictionary = GameData.heroes["rewards"]
	return int(kills * float(r["per_kill"])) + (int(r["win"]) + stars * int(r["per_star"]) if won else 0)
