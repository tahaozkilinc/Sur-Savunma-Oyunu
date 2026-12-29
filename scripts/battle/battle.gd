class_name Battle
extends Node3D
## Bir bolumun akisi. Alt sistemleri sabit bir sirayla ilerletir.

signal finished(won: bool, stars: int)

var level: Dictionary
var world: World
var hero: Hero
var wall: Wall
var enemies: EnemySystem
var coins: CoinSystem
var shots: ProjectileSystem
var fx: Fx
var hud: Hud
var guide: Guide
var bot: TestBot
var pads: Array[BuildPad] = []
var towers: Array[Tower] = []
var archers: Array[Archer] = []

var gold := 0
var time := 0.0
var kills := 0
var upgrades := 0       # bu savasta yukseltilen kule sayisi
var feeding: BuildPad   # altinin aktigi kule: yakindakilerin en yakini
var over := false
var wave := 0            # baslamis dalga sayisi
var wave_timer := 0.0
var _next: Dictionary     # siradaki dalga
var spawn_queue: Array[Dictionary] = []
var perf := false
var mods: Dictionary      # kahraman + ekipman + yetenek + secilen gucler
var _base: Dictionary
var powers := {}          # {"damage": 2, ...}
var xp := 0
var xp_level := 1
var loot: Array[String] = []
var _pending_picks := 0
var _slow := 0.0
var _revived := false     # surun ikinci sansi kullanildi mi
var _cost := {}
var _frames := 0
var _worst := 0.0
var _ranks := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	perf = "--perf" in args
	if perf:
		Quality.locked = true   # olcumde cozunurluk sabit kalsin
	for a in args:
		if a.begins_with("--seed="):
			seed(int(a.trim_prefix("--seed=")))
		elif a.begins_with("--level="):
			Stage.pick = {"mode": "campaign", "n": int(a.trim_prefix("--level=")), "hard": "--hard" in args}
		elif a.begins_with("--mode="):
			Stage.pick = {"mode": a.trim_prefix("--mode="), "n": 1, "hard": false}
		elif a.begins_with("--as="):
			SaveData.pretend(int(a.trim_prefix("--as=")))
	level = Stage.make(Stage.pick)
	var hid := SaveData.hero
	for a in args:
		if a.begins_with("--hero="):
			hid = a.trim_prefix("--hero=")
	_base = SaveData.stats(hid)
	for r: String in level["rules"]:
		_base = SaveData.apply(_base, [[GameData.modes["mutators"][r], 1]])
	_base = SaveData.settle(_base)
	mods = _base
	gold = int(level["start_gold"]) + int(mods["start_gold"])
	world = World.new()
	world.setup(self)
	add_child(world)
	fx = Fx.new()
	fx.world = world
	add_child(fx)
	wall = Wall.new()
	wall.b = self
	add_child(wall)
	coins = CoinSystem.new()
	coins.b = self
	add_child(coins)
	enemies = EnemySystem.new()
	enemies.b = self
	add_child(enemies)
	shots = ProjectileSystem.new()
	shots.b = self
	add_child(shots)
	hero = Hero.new()
	hero.b = self
	hero.id = hid
	add_child(hero)
	for p: Dictionary in level["pads"]:
		var pad := BuildPad.new()
		pad.b = self
		pad.cfg = p
		add_child(pad)
		pads.append(pad)
	hud = Hud.new()
	hud.b = self
	add_child(hud)
	guide = Guide.new()
	guide.b = self
	add_child(guide)
	world.snap_camera()
	add_child(Quality.new())
	_prewarm()
	_next = Stage.wave(level, 0)
	wave_timer = float(_next["delay"])
	hud.intro()
	pick_music()
	for a in args:
		if a.begins_with("--bot"):
			bot = TestBot.new()
			bot.b = self
			bot.mode = a.trim_prefix("--bot").trim_prefix("=")
			add_child(bot)


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if _slow > 0.0:
		_slow -= dt
		dt *= 0.3
	if not over:
		time += dt
		_tick_waves(dt)
	world.begin_frame()
	_run("hero", hero.tick, dt)
	_run("enemies", enemies.tick, dt)
	_run("towers", _tick_towers, dt)
	_run("shots", shots.tick, dt)
	_run("coins", coins.tick, dt)
	_run("pads", _tick_pads, dt)
	_run("fx", fx.tick, dt)
	guide.tick(dt)
	if _pending_picks > 0 and not over and _slow <= 0.0 and not get_tree().paused:
		_pending_picks -= 1
		_offer()
	_run("world", world.tick, dt)
	_run("hud", hud.tick, dt)
	if perf:
		_perf_report(delta)
	if not over and wave >= wave_count() and spawn_queue.is_empty() and enemies.alive_count() == 0:
		_finish(true)


## Ilk kullanimda takilma olmasin diye modelleri ve golgelendiricileri bastan yukler.
func _prewarm() -> void:
	for p: Dictionary in level["pads"]:
		if (p["type"] as String).ends_with("_tower"):
			for l: Dictionary in GameData.towers[p["type"]]["levels"]:
				GameData.model(l["model"]).free()
	enemies.prewarm(Stage.kinds(level))
	for id: String in ["archer", "hammer"]:
		GameData.model(id).free()
	hud.prewarm()
	fx.prewarm(hero.position)


func _run(id: String, f: Callable, dt: float) -> void:
	if not perf:
		f.call(dt)
		return
	var t := Time.get_ticks_usec()
	f.call(dt)
	_cost[id] = int(_cost.get(id, 0)) + Time.get_ticks_usec() - t


func _tick_towers(dt: float) -> void:
	for t in towers:
		t.tick(dt)
	for a in archers:
		a.tick(dt)


func _tick_pads(dt: float) -> void:
	feeding = null
	var near := INF
	for p in pads:
		if p.active and p.built == 0 and p._hero_on():
			feeding = null   # yeni kule ya da tamir yerinde duruyor
			break
		if p.can_grow() and p.hero_near():
			var d := hero.position.distance_squared_to(p.position)
			if d < near:
				near = d
				feeding = p
	for p in pads:
		p.tick(dt)
	wall.tick(dt)


## --perf ile acilir: 120 karede bir ortalama maliyetleri yazar.
func _perf_report(delta: float) -> void:
	_frames += 1
	_worst = maxf(_worst, delta)
	if _frames < 120:
		return
	var parts := PackedStringArray()
	var sum := 0.0
	for id: String in _cost:
		var ms := float(_cost[id]) / _frames / 1000.0
		sum += ms
		parts.append("%s=%.2f" % [id, ms])
	var vp := get_viewport().get_viewport_rid()
	var info := func(kind: int, what: int) -> int: return RenderingServer.viewport_get_render_info(vp, kind, what)
	print("PERF 3b_cizim=%d 2b_cizim=%d islem=%.2fms" % [info.call(0, 2), info.call(2, 2), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0])
	print("PERF toplam=%.2fms %s | cizim=%d ucgen=%d kare=%.1fms en_kotu=%.0fms dusman=%d" % [sum, " ".join(parts),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		1000.0 / maxf(Engine.get_frames_per_second(), 1.0), _worst * 1000.0, enemies.alive_count()])
	_cost.clear()
	_frames = 0
	_worst = 0.0


func wave_count() -> int:
	return int(level["total"]) if not level.has("waves") else (level["waves"] as Array).size()


func _tick_waves(dt: float) -> void:
	var clear := spawn_queue.is_empty() and enemies.alive_count() == 0
	if wave < wave_count():
		var w := _next
		var ready := true
		if w.get("wait_for", "") == "first_build":
			# Ogretici: ilk kule kurulana kadar bekle.
			ready = clear and not towers.is_empty()
		if ready:
			wave_timer -= dt
			# Saha bosaldiysa oyuncuyu bekletme.
			if clear and wave > 0:
				wave_timer = minf(wave_timer, 2.0)
			if wave_timer <= 0.0:
				_start_wave(w)
	for s in spawn_queue:
		s["t"] -= dt
		if s["t"] <= 0.0:
			if enemies.alive_count() >= EnemySystem.CAP - 12:
				s["t"] = 0.3   # saha dolu: yer acilinca devam
				continue
			var e := enemies.spawn(s["enemy"], s["path"], s["at"], s["hp"])
			if e.small:
				_ranks += 1
				var el: Dictionary = level["elite"]
				if not el.is_empty() and wave > 1 and _ranks % int(el["every"]) == 0:
					enemies.promote(e)
			s["left"] -= 1
			s["t"] += s["interval"]
	spawn_queue = spawn_queue.filter(func(s: Dictionary) -> bool: return s["left"] > 0)


func _start_wave(w: Dictionary) -> void:
	wave += 1
	for g: Dictionary in w["groups"]:
		spawn_queue.append({
			"enemy": g["enemy"], "path": g["path"], "left": int(g["count"]),
			"interval": float(g["interval"]), "t": float(g.get("wait", 0.0)),
			"at": float(w.get("start_at", 0.0)), "hp": float(w.get("hp", 1.0)),
		})
	if wave < wave_count():
		_next = Stage.wave(level, wave)
		wave_timer = float(_next["delay"])
	hud.wave_started()


func bonus_gold(n: int) -> int:
	var extra := n * float(mods["gold_bonus"])
	return n + int(extra) + int(randf() < fmod(extra, 1.0))


func add_gold(n: int) -> void:
	gold += n
	hud.gold_bump()


## Patron sahadayken muzik degisir.
func pick_music() -> void:
	Sfx.music(song())


func song() -> String:
	return "" if over else ("boss" if enemies.boss else str(level["region"]))


## Sur can bitince bir kez reklamla devam hakki. true: yikilma beklesin.
func offer_revive() -> bool:
	if _revived or over or bot or level.get("tutorial", false) or Shop.ads_left("revive") <= 0:
		return false
	_revived = true
	hud.show_revive(func(ok: bool) -> void:
		if not ok:
			wall.fall()
			return
		wall.repair(float(Shop.cfg["revive_wall"]))
		Sfx.play("starfall")
		world.shake(0.6)
		for r: float in [5.0, 9.0, 13.0]:
			fx.wave(Vector3(0, 0, 1), r, Color("ffd23e"))
		for e: EnemySystem.Enemy in enemies.list.duplicate():
			if e.dead or e.pos.z > 11.0:
				continue
			var strong: bool = e.cfg.get("boss", false)
			enemies.hurt(e, e.max_hp * 0.12 if strong else e.max_hp * 2.0, Vector3.ZERO, false, true))
	return true


func on_wall_destroyed() -> void:
	if not over:
		_slow = 0.5
		_finish(false)


func _finish(won: bool) -> void:
	over = true
	pick_music()
	Sfx.play("win" if won or level["mode"] == "endless" and wave > 5 else "lose")
	var stars := 0
	if level["mode"] == "endless":
		won = wave > 5
	if won and not wall.broken:
		stars = 1
		var r := wall.hp / wall.max_hp
		if r >= float(level["stars"]["two_wall"]):
			stars = 2
		if r >= float(level["stars"]["three_wall"]) and hero.falls == 0:
			stars = 3
		coins.collect_all()
		hero.cheer()
	if won:
		loot.append(SaveData.roll_item())
	var gain := SaveData.finish_battle(Stage.pick, won, stars, kills, maxi(wave - 1, 0), loot)
	finished.emit(won, stars)
	hud.show_result(won, stars, gain)


# ------------------------------------------------------------- savas ici seviye
func xp_need() -> int:
	return int(GameData.powers["xp_base"]) + int(GameData.powers["xp_step"]) * (xp_level - 1)


func on_kill(e: EnemySystem.Enemy) -> void:
	kills += 1
	hud.killed()
	hero.on_kill()
	if e.cfg.get("boss", false):
		var it := SaveData.roll_item()
		loot.append(it)
		fx.spark(e.pos + Vector3.UP * 1.5, 7.0)
		fx.wave(e.pos, 6.0, Color("ffd23e"))
		var ld := LootDrop.new()
		ld.b = self
		ld.key = it
		ld.position = e.pos
		add_child(ld)
		Sfx.buzz(120)
		_slow = 0.35
		Sfx.play("boom", 3.0, 0.7)
		pick_music.call_deferred()
	xp += int(e.cfg["xp"])
	while xp >= xp_need():
		xp -= xp_need()
		xp_level += 1
		fx.text(hero.position + Vector3.UP * 3.0, "%s %d!" % [tr("LEVEL"), xp_level], Color("d9c2ff"), 72)
		Sfx.buzz(40)
		_pending_picks += 1


## Agirlikli rastgele, birbirinden farkli guc secenekleri.
func roll_powers(n: int) -> Array[String]:
	var all: Dictionary = GameData.powers["list"]
	var pool: Array[String] = []
	for id: String in all:
		var p: Dictionary = all[id]
		if p.has("extra") or p.get("hero", hero.id) != hero.id or int(powers.get(id, 0)) >= int(p["max"]):
			continue
		if p.has("wall_heal") and wall.hp > wall.max_hp * 0.75:
			continue
		pool.append(id)
	if pool.size() < n:
		# Gucler en ust seviyeye geldi: seviye bosa gitmesin, sinirsiz oduller girer.
		for id: String in all:
			if all[id].has("extra") and pool.size() < n:
				pool.append(id)
	var out: Array[String] = []
	while out.size() < n and not pool.is_empty():
		var sum := 0.0
		for id in pool:
			sum += float(all[id]["weight"])
		var r := randf() * sum
		for id in pool:
			r -= float(all[id]["weight"])
			if r <= 0.0 or id == pool.back():
				out.append(id)
				pool.erase(id)
				break
	return out


func _offer() -> void:
	var list := roll_powers(int(GameData.powers["choices"]))
	if list.is_empty():
		return
	fx.spark(hero.position + Vector3.UP * 1.5, 5.0)
	fx.wave(hero.position, 4.0, Color("ffd23e"))
	if bot:
		take_power(TestBot.choose(list))
	else:
		hud.show_powers(list)


func take_power(id: String) -> void:
	# Dolu guc secilirse hak yanmaz: yerine sinirsiz guc verilir.
	if int(powers.get(id, 0)) >= int(GameData.powers["list"][id]["max"]):
		id = "x_might"
	powers[id] = int(powers.get(id, 0)) + 1
	var p: Dictionary = GameData.powers["list"][id]
	var list: Array = []
	for k: String in powers:
		list.append([GameData.powers["list"][k], powers[k]])
	mods = SaveData.settle(SaveData.apply(_base, list))
	hero.refresh(mods, float(p.get("heal", 0.0)))
	if p.has("wall_heal"):
		wall.repair(float(p["wall_heal"]))
	if p.has("gold"):
		add_gold(int(p["gold"]) + wave * 3)
		Sfx.play("coin")
