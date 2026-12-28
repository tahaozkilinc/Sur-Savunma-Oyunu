class_name Hero
extends Node3D
## Oyuncunun parmagiyla gezdirdigi Bekci. Saldiri ve ozel guc otomatiktir.
## Sinif farklari data/heroes.json icindeki "attack" ve "special" alanlarindan gelir.

const BOUNDS := Rect2(-10.5, -9.5, 21, 26)
const HOME := Vector3(0, 0, -3.6)

var b: Battle
var id := "warrior"
var cfg: Dictionary
var stats: Dictionary
var color := Color.WHITE
var move := Vector2.ZERO     # -1..1, ekran yonu
var hp := 100.0
var max_hp := 100.0
var alive := true
var falls := 0
var respawn := 0.0
var traveled := 0.0
var special_cd := 0.0
var _cd := 0.0
var _safe := 0.0
var _flash := 0.0
var _dust := 0.0
var _busy := 0.0             # ozel guc animasyonu surerken
var _pending: Array[Dictionary] = []   # {t, f}: animasyonun vurus anina ertelenen isler
var _vel := Vector3.ZERO
var _yaw := 0.0
var _model: HeroModel
var _ring: MeshInstance3D


func _ready() -> void:
	cfg = GameData.heroes[id]
	stats = SaveData.stats(id)
	color = Color(cfg["color"])
	max_hp = float(stats["hp"])
	hp = max_hp
	special_cd = float(stats["special_cooldown"]) * 0.6
	position = HOME
	_model = HeroModel.create(cfg["model"])
	_model.scale = Vector3.ONE * 1.25
	add_child(_model)
	_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	var r := float(stats["range"])
	tm.inner_radius = r - 0.05
	tm.outer_radius = r + 0.05
	tm.rings = 56
	tm.ring_segments = 4
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = Color(color.lightened(0.55), 0.4)
	tm.material = sm
	_ring.mesh = tm
	_ring.scale.y = 0.2
	_ring.position.y = 0.08
	add_child(_ring)


func hurt(dmg: float) -> void:
	if not alive:
		return
	dmg *= 1.0 - clampf(float(stats["armor"]), 0.0, 0.8)
	hp -= dmg
	_safe = 0.0
	_flash = 1.0
	b.world.shake(0.1)
	b.hud.hurt_flash()
	b.fx.text(position + Vector3.UP * 2.6, "-%d" % maxi(int(dmg), 1), Color("ff6a5a"), 46)
	if hp <= 0.0:
		hp = 0.0
		alive = false
		falls += 1
		_pending.clear()
		respawn = float(stats["respawn_time"])
		b.fx.burst(position + Vector3.UP * 0.6, color, 16, 1.2)
		b.fx.puff(position + Vector3.UP * 0.5, 6, 1.3)
		b.world.shake(0.4)
		visible = false


func cheer() -> void:
	_model.cheer()


func tick(dt: float) -> void:
	_cd = maxf(_cd - dt, 0.0)
	_busy = maxf(_busy - dt, 0.0)
	_flash = maxf(_flash - dt * 6.0, 0.0)
	_model.mat.set_shader_parameter("flash", _flash * 0.7)
	if not alive:
		respawn -= dt
		if respawn <= 0.0 and not b.over:
			alive = true
			visible = true
			hp = max_hp
			position = HOME
			_vel = Vector3.ZERO
			b.fx.spark(HOME + Vector3.UP, 3.0)
			b.fx.wave(HOME, 3.0, color)
		return
	special_cd = maxf(special_cd - dt, 0.0)
	_safe += dt
	if _safe > float(stats["regen_delay"]):
		hp = minf(hp + float(stats["regen_per_sec"]) * dt, max_hp)
	for p in _pending:
		p["t"] -= dt
		if p["t"] <= 0.0 and not b.over:
			(p["f"] as Callable).call()
	_pending = _pending.filter(func(p: Dictionary) -> bool: return p["t"] > 0.0)
	var want := Vector3.ZERO
	if not b.over:
		want = b.world.screen_dir(move) * float(stats["speed"])
	_vel = _vel.lerp(want, 1.0 - exp(-16.0 * dt))
	traveled += _vel.length() * dt
	position.x = clampf(position.x + _vel.x * dt, BOUNDS.position.x, BOUNDS.end.x)
	position.z = clampf(position.z + _vel.z * dt, BOUNDS.position.y, BOUNDS.end.y)
	# Surun ustunden otomatik ziplama: oyuncu kapi aramak zorunda kalmaz.
	var near := clampf(1.0 - absf(position.z) / 1.5, 0.0, 1.0)
	position.y = 0.0 if b.wall.broken else smoothstep(0.0, 1.0, near) * 2.0
	if not b.over:
		_fight()
	_animate(dt)


func _later(t: float, f: Callable) -> void:
	_pending.append({"t": t, "f": f})


func _fight() -> void:
	if _busy > 0.0:
		return
	var reach := float(stats["range"])
	var t := b.enemies.nearest(position, reach + (0.5 if cfg["attack"] == "melee" else 0.0))
	if t == null:
		return
	if special_cd <= 0.0 and _special():
		return
	if _vel.length() < 1.0:
		_yaw = atan2(t.pos.x - position.x, t.pos.z - position.z)
	if _cd > 0.0:
		return
	_cd = float(stats["attack_interval"])
	var dmg := float(stats["damage"])
	match cfg["attack"]:
		"melee":
			_model.attack(1.3)
			# Kosarken bile kilic hedefe savrulur.
			var dir := atan2(t.pos.x - position.x, t.pos.z - position.z)
			_later(0.13, func() -> void: _slash(dir, dmg))
		"orb":
			_model.attack(1.25)
			_later(0.2, func() -> void:
				for e in b.enemies.nearest_many(position, reach + 1.0, int(stats["shots"])):
					b.shots.fire("magic_orb", _model.tip("propR", 1.0), e, dmg, 17.0, float(stats["splash"])))
		"arrow":
			_model.attack(1.3)
			_later(0.14, func() -> void:
				for e in b.enemies.nearest_many(position, reach + 1.0, int(stats["shots"])):
					var crit := randf() < float(stats["crit"])
					b.shots.fire("light_arrow", _model.tip("propL", 0.0), e, dmg * (2.2 if crit else 1.0), 27.0, 0.0, crit))


func _slash(dir: float, dmg: float) -> void:
	var r := float(stats["range"])
	var arc := deg_to_rad(float(stats["arc"]))
	b.fx.slash(position + Vector3.UP * 0.9, dir, r + 0.35, arc, Color("ffe9a8"))
	for e in b.enemies.within(position, r + 0.35):
		if absf(angle_difference(dir, atan2(e.pos.x - position.x, e.pos.z - position.z))) <= arc * 0.5:
			b.enemies.hurt(e, dmg, position)
			e.stun = maxf(e.stun, float(stats["stun"]))


func _special() -> bool:
	var dmg := float(stats["damage"]) * float(stats["special_power"])
	match cfg["special"]:
		"whirl":
			var r := float(stats["special_radius"])
			if b.enemies.within(position, r).size() < 3:
				return false
			_busy = 0.75
			for i in 3:
				_later(0.18 + i * 0.18, func() -> void:
					b.fx.slash(position + Vector3.UP * 0.8, 0.0, r, 7.0, Color("9fd0ff"))
					b.world.shake(0.15)
					for e in b.enemies.within(position, r):
						b.enemies.hurt(e, dmg / 2.0, position)
						e.stun = maxf(e.stun, 0.5))
			_later(0.6, func() -> void: b.fx.wave(position, r + 0.8, Color("ffe9a8")))
		"starfall":
			var list := b.enemies.nearest_many(position, 11.0, 200)
			if list.size() < 4:
				return false
			_busy = 0.9
			var rad := float(stats["special_radius"])
			for i in int(stats["special_count"]):
				_later(0.45 + i * 0.11, func() -> void:
					var c := b.enemies.nearest_many(position, 12.0, 200)
					if not c.is_empty():
						var e: EnemySystem.Enemy = c.pick_random()
						b.shots.fire("magic_orb", e.pos + Vector3(2.5, 11, -1), e, dmg, 26.0, rad))
		"volley":
			if b.enemies.within(position, float(stats["range"]) + 2.0).size() < 4:
				return false
			_busy = 0.7
			var n := int(stats["special_count"])
			_later(0.36, func() -> void:
				var c := b.enemies.nearest_many(position, 11.0, n)
				for i in n:
					if c.is_empty():
						break
					b.shots.fire("light_arrow", _model.tip("propL", 0.2), c[i % c.size()], dmg, 24.0, 0.0, true)
				b.world.shake(0.2))
	special_cd = float(stats["special_cooldown"])
	_model.special()
	b.fx.wave(position, 2.4, color)
	return true


func _animate(dt: float) -> void:
	var sp := _vel.length()
	if sp > 1.0:
		_yaw = atan2(_vel.x, _vel.z)
	_model.rotation.y = lerp_angle(_model.rotation.y, _yaw, 1.0 - exp(-14.0 * dt))
	_model.set_run(sp / 4.0, dt)
	b.world.blob(position, 0.72)
	match id:
		"mage": b.world.glow(_model.tip("propR", 1.0), 0.85, Color(0.35, 0.8, 1.0))
		"warrior": b.world.glow(_model.tip("propR", 0.2), 0.6)
		"ranger": b.world.glow(_model.tip("propL", 0.0), 0.55)
	if position.y < 0.05:
		_dust += dt * sp * 1.1
	if _dust > 1.0:
		_dust = 0.0
		b.fx.puff(position + Vector3.UP * 0.1, 1, 0.5, Color("f0dfc0"))
