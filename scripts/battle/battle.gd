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
var _slow := 0.0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--seed="):
			seed(int(a.trim_prefix("--seed=")))
	if OS.has_feature("web"):
		# Telefon tarayicisinda 3D cozunurlugu sinirla, arayuz tam netlikte kalir.
		var w := float(DisplayServer.window_get_size().x)
		get_viewport().scaling_3d_scale = clampf(900.0 / maxf(w, 1.0), 0.5, 1.0)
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
	hero.tick(dt)
	enemies.tick(dt)
	for t in towers:
		t.tick(dt)
	for a in archers:
		a.tick(dt)
	shots.tick(dt)
	coins.tick(dt)
	for p in pads:
		p.tick(dt)
	wall.tick(dt)
	fx.tick(dt)
	guide.tick(dt)
	world.tick(dt)
	hud.tick(dt)
	if not over and wave >= wave_count() and spawn_queue.is_empty() and enemies.alive_count() == 0:
		_finish(true)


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
	finished.emit(won, stars)
	hud.show_result(won, stars)
