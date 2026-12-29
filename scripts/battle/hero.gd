class_name Hero
extends Node3D
## Oyuncunun parmagiyla gezdirdigi Bekci. Saldiri otomatiktir; ozel guc vurdukca
## dolar ve oyuncu dugmeye basinca kullanilir.
## Sinif farklari data/heroes.json icindeki "attack" ve "special" alanlarindan gelir.

const BOUNDS := Rect2(-20.5, -18.5, 41, 55)   # tum harita gezilir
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
var charge := 0.0
var chill := 0.0             # buz vurusu: yavaslar
var _aura := 0.0
var _idle := 0.0
var _cd := 0.0
var _safe := 0.0
var _flash := 0.0
var _flash_set := -1.0
var _dust := 0.0
var _floor := 0.0
var _busy := 0.0             # ozel guc animasyonu surerken
var _pending: Array[Dictionary] = []   # {t, f}: animasyonun vurus anina ertelenen isler
var _vel := Vector3.ZERO
var _yaw := 0.0
var _model: HeroModel
var _ring: MeshInstance3D
var _orbs: Array[Color] = []
var _gems: InstPool        # secilen gucler: cevrede donen parlak taslar


func _ready() -> void:
	cfg = GameData.heroes[id]
	stats = b.mods
	color = Color(cfg["color"])
	max_hp = float(stats["hp"])
	hp = max_hp
	position = HOME
	_model = HeroModel.create(cfg["model"], true)
	_model.scale = Vector3.ONE * 0.92
	add_child(_model)
	var gem := MeshKit.new()
	gem.lathe(Transform3D.IDENTITY, [Vector2(0, -0.17), Vector2(0.115, 0.02), Vector2(0, 0.15)], 5, Color(1, 1, 1, 0.5), false)
	_gems = InstPool.create(self, gem.build(0.0), 14, true, false, false)
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.vertex_color_use_as_albedo = true
	gm.vertex_color_is_srgb = true
	_gems.material_override = gm
	_wear()
	_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	var r := float(stats["range"])
	tm.inner_radius = 1.0 - 0.05 / r
	tm.outer_radius = 1.0 + 0.05 / r
	tm.rings = 56
	tm.ring_segments = 4
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = Color(color.lightened(0.55), 0.4)
	tm.material = sm
	_ring.mesh = tm
	_size_ring()
	_ring.position.y = 0.08
	add_child(_ring)


## Kalici gelistirmeler ve savasta secilen hasar gucleri silahta gorunur.
func _wear() -> void:
	var up: Dictionary = (SaveData.upgrades.get(id, {}) as Dictionary).duplicate()
	up["damage"] = int(up.get("damage", 0)) + 2 * int(b.powers.get("damage", 0))
	up["speed"] = int(up.get("speed", 0)) + 3 * int(b.powers.get("swift", 0))
	up["hp"] = int(up.get("hp", 0)) + 2 * int(b.powers.get("vigor", 0))
	up["pickup_radius"] = int(up.get("pickup_radius", 0)) + 3 * int(b.powers.get("fortune", 0))
	# Savas ici her seviye kahramani biraz irilestirir, her guc cevresinde donen bir kivilcim olur.
	_model.scale = Vector3.ONE * (0.92 + 0.014 * mini(b.xp_level - 1, 12))
	_orbs.clear()
	for p: String in b.powers:
		if not p in ["x_gold", "x_feast"]:
			for i in int(b.powers[p]):
				_orbs.append(Color.from_hsv(fmod(absi(hash(p)) * 0.00137, 1.0), 0.72, 1.0))
	if _orbs.size() > 14:
		_orbs = _orbs.slice(_orbs.size() - 14)
	_model.dress(SaveData.equip, SaveData.hero_level(id), up)


## Yeni guc secilince degerler tazelenir.
func refresh(s: Dictionary, heal: float) -> void:
	var grow := float(s["hp"]) - max_hp
	stats = s
	max_hp = float(s["hp"])
	_wear()
	if alive:
		hp = minf(hp + maxf(grow, 0.0) + max_hp * heal, max_hp)
	_size_ring()


func _size_ring() -> void:
	_ring.scale = Vector3(float(stats["range"]), 0.8, float(stats["range"]))


func charge_ratio() -> float:
	return clampf(charge / maxf(float(stats["special_need"]), 5.0), 0.0, 1.0)


## Normal vurus isabet edince: ozel guc dolar, sans etkileri calisir.
func on_hit(list: Array, dmg: float) -> void:
	charge += minf(list.size(), 3.0)
	for e: EnemySystem.Enemy in list:
		if randf() < float(stats["slow"]):
			e.slow = 1.8
	if not list.is_empty() and randf() < float(stats["chain"]):
		var from: EnemySystem.Enemy = list[0]
		var skip := [from]
		for i in 3:
			var next: EnemySystem.Enemy = null
			for c in b.enemies.nearest_many(from.pos, 4.0, 6):
				if not c in skip:
					next = c
					break
			if next == null:
				break
			b.fx.beam(from.pos + Vector3.UP * 0.8, next.pos + Vector3.UP * 0.8)
			b.enemies.hurt(next, dmg * 0.7, from.pos)
			skip.append(next)
			from = next


func on_kill() -> void:
	if alive:
		hp = minf(hp + float(stats["heal_kill"]), max_hp)


func _burn(dt: float) -> void:
	if float(stats["aura"]) <= 0.0 or b.over:
		return
	_aura -= dt
	if _aura <= 0.0:
		_aura = 0.7
		b.fx.wave(position, 3.0, Color(1.0, 0.45, 0.15))
		for e in b.enemies.within(position, 2.8):
			b.enemies.hurt(e, float(stats["damage"]) * float(stats["aura"]), position)


## Oyuncu dugmeye basti. Yakinda dusman yoksa guc harcanmaz.
func use_special() -> bool:
	if not alive or b.over or _busy > 0.0 or charge_ratio() < 1.0:
		return false
	return _special()


func hurt(dmg: float, by: EnemySystem.Enemy = null) -> void:
	if not alive:
		return
	if by and float(stats["thorns"]) > 0.0:
		b.enemies.hurt(by, float(stats["damage"]) * float(stats["thorns"]), position)
	dmg *= 1.0 - clampf(float(stats["armor"]), 0.0, 0.8)
	hp -= dmg
	_safe = 0.0
	_flash = 1.0
	b.world.shake(0.1)
	b.hud.hurt_flash()
	Sfx.play("hurt")
	b.fx.text(position + Vector3.UP * 2.1, "-%d" % maxi(int(dmg), 1), Color("ff6a5a"), 46)
	if hp <= 0.0:
		hp = 0.0
		alive = false
		falls += 1
		Sfx.play("fall")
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
	if _flash != _flash_set:
		_flash_set = _flash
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
	_burn(dt)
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
		chill = maxf(chill - dt, 0.0)
		want = b.world.screen_dir(move) * float(stats["speed"]) * (0.6 if chill > 0.0 else 1.0)
		if move != Vector2.ZERO:
			_idle = 0.0
		else:
			_idle += dt
			want = _assist()
	# Yon degistirirken eski hiz hemen silinir: kahraman kaymaz.
	_vel = _vel.lerp(want, 1.0 - exp(-(34.0 if _vel.dot(want) < 0.0 else 24.0) * dt))
	traveled += _vel.length() * dt
	position.x = clampf(position.x + _vel.x * dt, BOUNDS.position.x, BOUNDS.end.x)
	position.z = clampf(position.z + _vel.z * dt, BOUNDS.position.y, BOUNDS.end.y)
	_collide()
	# Itilme kahramani saha disina tasimasin.
	position.x = clampf(position.x, BOUNDS.position.x, BOUNDS.end.x)
	position.z = clampf(position.z, BOUNDS.position.y, BOUNDS.end.y)
	# Surun ustunden otomatik ziplama: oyuncu kapi aramak zorunda kalmaz.
	var near := clampf(1.0 - absf(position.z) / 1.5, 0.0, 1.0)
	_floor = b.world.height(position.x, position.z)
	position.y = _floor if b.wall.broken else maxf(_floor, smoothstep(0.0, 1.0, near) * 2.0)
	if not b.over:
		_fight()
	_animate(dt)


## Parmak kalkinca Savasci yakinindaki dusmana kendisi yurur.
func _assist() -> Vector3:
	if cfg["attack"] != "melee" or _idle < 0.12 or b.bot or position.z < 0.6 or hp < max_hp * 0.3:
		return Vector3.ZERO
	var e := b.enemies.nearest(position, 5.5)
	if e == null:
		return Vector3.ZERO
	var d := e.pos - position
	d.y = 0
	var gap := d.length() - e.radius - 1.3
	return d.normalized() * float(stats["speed"]) * clampf(gap * 2.0, 0.0, 0.85)


## Kule, ev, kaya gibi kati cisimlerin icine girmez; kenarindan kayar.
func _collide() -> void:
	for g in b.enemies.big():
		# Dev ve patronlarin govdesinden iceri girme.
		var dg := position - g.pos
		dg.y = 0.0
		var rg := g.radius * 0.8 + 0.35
		if dg.length_squared() < rg * rg:
			var lg := dg.length()
			position += (dg / lg if lg > 0.001 else Vector3(0, 0, 1)) * minf(rg - lg, 0.12)
	for s: Vector3 in b.world.solids:
		var dx := position.x - s.x
		var dz := position.z - s.y
		var r := s.z + 0.35
		var d2 := dx * dx + dz * dz
		if d2 >= r * r:
			continue
		var d := sqrt(d2)
		var n := Vector3(dx / d, 0, dz / d) if d > 0.001 else Vector3(0, 0, 1)
		var push := minf(r - d, 0.3)
		position += n * push
		# Tam karsidan carpinca takilip kalmasin: yana dogru kaydir.
		var into := -_vel.dot(n)
		if into > 0.5:
			var side := Vector3(-n.z, 0, n.x)
			position += side * (1.0 if _vel.dot(side) >= 0.0 else -1.0) * into * 0.012


func _later(t: float, f: Callable) -> void:
	_pending.append({"t": t, "f": f})


func _fight() -> void:
	if _busy > 0.0:
		return
	var reach := float(stats["range"])
	var t := b.enemies.nearest(position, reach + (0.5 if cfg["attack"] == "melee" else 0.0))
	if t == null:
		return
	if _vel.length() < 1.0:
		_yaw = atan2(t.pos.x - position.x, t.pos.z - position.z)
	if _cd > 0.0:
		return
	var rate := float(stats["attack_speed"])
	_cd = float(stats["attack_interval"]) / rate
	var dmg := float(stats["damage"])
	Sfx.play({"melee": "swing", "orb": "magic", "arrow": "arrow"}[cfg["attack"]])
	match cfg["attack"]:
		"melee":
			_model.attack(1.3 * rate)
			# Kosarken bile kilic hedefe savrulur.
			var dir := atan2(t.pos.x - position.x, t.pos.z - position.z)
			_later(0.13 / rate, func() -> void: _slash(dir, dmg))
		"orb":
			_model.attack(1.25 * rate)
			_later(0.2 / rate, func() -> void:
				_volley("magic_orb", _model.tip("propR", 1.0), reach + 1.0, dmg, 17.0, float(stats["splash"])))
		"arrow":
			_model.attack(1.3 * rate)
			_later(0.14 / rate, func() -> void:
				_volley("light_arrow", _model.tip("propL", 0.0), reach + 1.0, dmg, 27.0, 0.0))


## Hedef sayisi atis sayisindan azsa artan atislar bosa gitmez: ayni hedefe zayif vurur.
func _volley(kind: String, from: Vector3, reach: float, dmg: float, speed: float, splash: float) -> void:
	var c := b.enemies.nearest_many(position, reach, int(stats["shots"]))
	for i in (int(stats["shots"]) if not c.is_empty() else 0):
		var k := 1.0 if i < c.size() else 0.35
		b.shots.fire(kind, from, c[i % c.size()], dmg * k * _crit_mul(), speed - 2.5 * (i / c.size()), splash, _was_crit, i < c.size())


func _slash(dir: float, dmg: float) -> void:
	var r := float(stats["range"])
	var arc := deg_to_rad(float(stats["arc"]))
	b.fx.slash(position + Vector3.UP * 0.9, dir, r + 0.35, arc, Color("fff1d0"))
	var hit: Array[EnemySystem.Enemy] = []
	for e in b.enemies.within(position, r + 0.35):
		if absf(angle_difference(dir, atan2(e.pos.x - position.x, e.pos.z - position.z))) <= arc * 0.5:
			b.enemies.hurt(e, dmg * _crit_mul(), position, _was_crit)
			b.enemies.stun(e, float(stats["stun"]))
			hit.append(e)
	on_hit(hit, dmg)


var _was_crit := false


func _crit_mul() -> float:
	_was_crit = randf() < float(stats["crit"])
	return float(stats["crit_power"]) if _was_crit else 1.0


## Hedefler ozel guc inmeden oldu: harcanan dolum geri gelir.
func _refund(part: float) -> void:
	charge = minf(charge + part * float(stats["special_need"]), float(stats["special_need"]))


func _special() -> bool:
	var dmg := float(stats["damage"]) * float(stats["special_power"])
	match cfg["special"]:
		"whirl":
			var r := float(stats["special_radius"])
			if b.enemies.within(position, r).is_empty():
				return false
			_busy = 0.75
			for i in 3:
				_later(0.18 + i * 0.18, func() -> void:
					b.fx.slash(position + Vector3.UP * 0.8, 0.0, r, 7.0, Color("fff1d0"))
					b.world.shake(0.15)
					for e in b.enemies.within(position, r):
						b.enemies.hurt(e, dmg / 2.0, position, false, true)
						b.enemies.stun(e, 0.5))
			_later(0.6, func() -> void: b.fx.wave(position, r + 0.8, Color("ffe9a8")))
		"starfall":
			var list := b.enemies.nearest_many(position, 11.0, 200)
			if list.is_empty():
				return false
			_busy = 0.9
			var rad := float(stats["special_radius"])
			for i in int(stats["special_count"]):
				_later(0.45 + i * 0.11, func() -> void:
					var c := b.enemies.nearest_many(position, 12.0, 200)
					if c.is_empty():
						_refund(1.0 / float(stats["special_count"]))
					else:
						var e: EnemySystem.Enemy = c.pick_random()
						b.shots.fire("magic_orb", e.pos + Vector3(2.5, 11, -1), e, dmg, 26.0, rad))
		"volley":
			if b.enemies.within(position, float(stats["range"]) + 2.0).is_empty():
				return false
			_busy = 0.7
			var n := int(stats["special_count"])
			_later(0.36, func() -> void:
				var c := b.enemies.nearest_many(position, 11.0, n)
				if c.is_empty():
					_refund(1.0)
				for i in n:
					if c.is_empty():
						break
					b.shots.fire("light_arrow", _model.tip("propL", 0.2), c[i % c.size()], dmg, 24.0, 0.0, true)
				b.world.shake(0.2))
	charge = 0.0
	Sfx.play(cfg["special"])
	_model.special()
	b.fx.wave(position, 2.4, color)
	return true


func _animate(dt: float) -> void:
	var sp := _vel.length()
	if sp > 1.0:
		_yaw = atan2(_vel.x, _vel.z)
	_model.rotation.y = lerp_angle(_model.rotation.y, _yaw, 1.0 - exp(-14.0 * dt))
	_model.set_run(sp / 4.0, dt)
	b.world.blob(position, 0.54)
	var spin := Time.get_ticks_msec() * 0.0022
	_gems.begin()
	for i in _orbs.size():
		var ang := spin * (1.0 if i % 2 else -1.0) + TAU * i / _orbs.size()
		var at := Vector3(cos(ang) * 0.95, 0.85 + 0.35 * sin(spin * 1.7 + i * 1.3), sin(ang) * 0.95)
		_gems.add(Transform3D(Basis(Vector3.UP, spin * 2.0 + i), at))
		_gems.multimesh.set_instance_color(i, _orbs[i])
		b.world.glow(position + at, 0.4, _orbs[i])
	_gems.end()
	if position.y < _floor + 0.05:
		_dust += dt * sp * 1.1
	if _dust > 1.0:
		_dust = 0.0
		b.fx.puff(position + Vector3.UP * 0.1, 1, 0.5, Color("f0dfc0"))
