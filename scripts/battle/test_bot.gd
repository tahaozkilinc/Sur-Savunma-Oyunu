class_name TestBot
extends Node
## Oyunu kendi oynayan test. Kullanim: README icindeki "Otomatik test" bolumu.
## mode: "" = normal oyuncu, "lazy" = ilk kuleyi kurup birakan oyuncu, "stress" = 140 dusman.

var b: Battle
var mode := ""
var _log := 0.0
var _peak := 0
var _wait := 0.0


func _ready() -> void:
	process_priority = -10
	b.finished.connect(_done)


func _done(won: bool, stars: int) -> void:
	print("BOT mode=%s won=%s stars=%d wave=%d time=%.0f kills=%d wall=%.0f%% lv=%d falls=%d gold_left=%d towers=%s archers=%d peak=%d" % [
		mode if mode else "play", won, stars, b.wave, b.time, b.kills, b.wall.hp / b.wall.max_hp * 100, b.xp_level, b.hero.falls, b.gold,
		b.towers.map(func(t: Tower) -> int: return t.level), b.archers.size(), _peak])
	if DisplayServer.get_name() == "headless":
		get_tree().quit()


func _process(dt: float) -> void:
	_wait -= dt
	_peak = maxi(_peak, b.enemies.alive_count())
	if mode == "stress":
		b.wall.hp = b.wall.max_hp
		while b.enemies.alive_count() < 140:
			b.enemies.spawn("clay_soldier", "main", randf() * 0.95)
	if b.time > (1500 if b.level["mode"] == "endless" else 600):
		print("BOT zaman asimi")
		get_tree().quit(1)
	var h := b.hero
	if mode != "lazy" and h.charge_ratio() >= 1.0 and b.enemies.within(h.position, 4.0 if h.id == "warrior" else 7.0).size() >= 4:
		h.use_special()
	if mode == "lazy" and not b.towers.is_empty():
		h.move = Vector2.ZERO
		return
	var goal := Vector3(0, 0, -2)
	var near := b.enemies.nearest(h.position, 2.6)
	if _wait <= 0.0:
		_wait = 0.8   # insan da duser dusmez basmaz
		_grow()
	var pad := _pad()
	var coin := b.coins.nearest_ground(h.position)
	var foe := b.enemies.nearest(h.position, 60.0)
	var melee: bool = h.cfg["attack"] == "melee"
	if melee and h.position.z > 0.3 and h.hp < h.max_hp * 0.35:
		goal = Vector3(h.position.x * 0.8, 0, -3)
	elif near and h.position.z > 0.3 and not melee:
		goal = h.position + (h.position - near.pos).normalized() * 3.0
		if h.hp < h.max_hp * 0.5:
			goal = Vector3(h.position.x * 0.8, 0, -3)
	elif pad and not (melee and near):
		goal = pad.center()
	elif coin and h.hp > h.max_hp * 0.4 and _safe_at(coin.p):
		goal = coin.p
	elif foe:
		goal = foe.pos + Vector3(0, 0, -1.7 if melee else -5.0)
		goal.z = maxf(goal.z, -2.2)
	var d := goal - h.position
	d.y = 0
	var l := d.rotated(Vector3.UP, -World.YAW)
	h.move = Vector2(l.x, l.z).limit_length(1.0) if d.length() > 0.25 else Vector2.ZERO


func _safe_at(p: Vector3) -> bool:
	return p.z < 0 or b.hero.cfg["attack"] == "melee" or b.enemies.nearest(p, 2.2) == null


## En ucuz yukseltme; once kurulacak kule varsa onun parasina dokunmaz.
func _grow() -> void:
	var build := _pad()
	var best: BuildPad = null
	for p in b.pads:
		if p.can_grow() and (best == null or p.cost() < best.cost()):
			best = p
	if best and b.gold >= best.cost() + (build.remaining() if build else 0):
		best.grow()


func _pad() -> BuildPad:
	var best: BuildPad = null
	for p in b.pads:
		if not p.active or p.can_grow() or b.gold < p.remaining():
			continue
		if p.type == "repair":
			if b.wall.hp < b.wall.max_hp * 0.6:
				return p
			continue
		if best == null or p.remaining() < best.remaining():
			best = p
	return best
