class_name Battle
extends Node3D
## Bir bolumun akisi. Alt sistemleri sabit bir sirayla ilerletir.

signal finished(won: bool, stars: int)

const LEVEL_ID := "level_01"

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
var over := false
var wave := 0            # baslamis dalga sayisi
var wave_timer := 0.0
var spawn_queue: Array[Dictionary] = []
var perf := false
var _slow := 0.0
var _cost := {}
var _frames := 0
var _worst := 0.0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	perf = "--perf" in args
	if perf:
		Quality.locked = true   # olcumde cozunurluk sabit kalsin
	for a in args:
		if a.begins_with("--seed="):
			seed(int(a.trim_prefix("--seed=")))
	level = GameData.levels[LEVEL_ID]
	gold = int(level["start_gold"])
	world = World.new()
	world.setup(self)
	add_child(world)
	fx = Fx.new()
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
	hero.id = SaveData.hero
	for a in args:
		if a.begins_with("--hero="):
			hero.id = a.trim_prefix("--hero=")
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
	wave_timer = float(level["waves"][0]["delay"])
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
	_run("world", world.tick, dt)
	_run("hud", hud.tick, dt)
	if perf:
		_perf_report(delta)
	if not over and wave >= wave_count() and spawn_queue.is_empty() and enemies.alive_count() == 0:
		_finish(true)


## Ilk kullanimda takilma olmasin diye modelleri ve golgelendiricileri bastan yukler.
func _prewarm() -> void:
	for l: Dictionary in GameData.towers["arrow_tower"]["levels"]:
		GameData.model(l["model"]).free()
	for id: String in ["up_arrow", "archer", "hammer"]:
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
	print("PERF toplam=%.2fms %s | cizim=%d ucgen=%d kare=%.1fms en_kotu=%.0fms dusman=%d" % [sum, " ".join(parts),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		1000.0 / maxf(Engine.get_frames_per_second(), 1.0), _worst * 1000.0, enemies.alive_count()])
	_cost.clear()
	_frames = 0
	_worst = 0.0


func wave_count() -> int:
	return (level["waves"] as Array).size()


func _tick_waves(dt: float) -> void:
	var clear := spawn_queue.is_empty() and enemies.alive_count() == 0
	if wave < wave_count():
		var w: Dictionary = level["waves"][wave]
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
			enemies.spawn(s["enemy"], s["path"], s["at"])
			s["left"] -= 1
			s["t"] += s["interval"]
	spawn_queue = spawn_queue.filter(func(s: Dictionary) -> bool: return s["left"] > 0)


func _start_wave(w: Dictionary) -> void:
	wave += 1
	for g: Dictionary in w["groups"]:
		spawn_queue.append({
			"enemy": g["enemy"], "path": g["path"], "left": int(g["count"]),
			"interval": float(g["interval"]), "t": float(g.get("wait", 0.0)),
			"at": float(w.get("start_at", 0.0)),
		})
	if wave < wave_count():
		wave_timer = float(level["waves"][wave]["delay"])
	hud.wave_started()


func add_gold(n: int) -> void:
	gold += n
	hud.gold_bump()


func on_wall_destroyed() -> void:
	if not over:
		_slow = 0.5
		_finish(false)


func _finish(won: bool) -> void:
	over = true
	var stars := 0
	if won:
		stars = 1
		var r := wall.hp / wall.max_hp
		if r >= float(level["stars"]["two_wall"]):
			stars = 2
		if r >= float(level["stars"]["three_wall"]) and hero.falls == 0:
			stars = 3
		coins.collect_all()
	if won:
		hero.cheer()
	var ember := SaveData.reward(won, stars, kills)
	SaveData.ember += ember
	SaveData.store()
	finished.emit(won, stars)
	hud.show_result(won, stars, ember)
