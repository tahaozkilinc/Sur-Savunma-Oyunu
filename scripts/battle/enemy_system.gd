class_name EnemySystem
extends Node3D
## Tum dusmanlar tek yerde guncellenir, tur basina tek cizim cagrisi.

class Enemy:
	extends RefCounted
	var cfg: Dictionary
	var type: String
	var path: PackedVector3Array
	var length := 0.0
	var dist := 0.0
	var lane := 0.0
	var pos := Vector3.ZERO
	var yaw := 0.0
	var hp := 1.0
	var max_hp := 1.0
	var cd := 0.0
	var lunge := 0.0
	var flash := 0.0
	var stun := 0.0
	var slot := -1
	var phase := 0.0
	var dead := false
	var height := 1.0
	var radius := 0.5
	var speed := 1.0
	var scale := 1.0
	var damage := 1.0
	var slow := 0.0
	var lane_now := 0.0
	var armor := 0.0
	var ranged := 0.0
	var acts: Array[Dictionary] = []   # patron yetenekleri: {cfg, t}
	var rush := 0.0
	var tell := 0.0          # yer sarsintisi oncesi uyari suresi
	var tell_cfg: Dictionary
	var mul := 1.0
	var road := "main"
	var tough := 0.0         # sersemlemeye bagisik kaldigi sure
	var small := true
	var gold := 0
	var elite := false

const CAP := 230
const COLS := 7
const ROWS := 4
const GAP := 0.95
const STEP := 0.3
const GILD := Color(1.75, 1.5, 0.5)

var b: Battle
var list: Array[Enemy] = []
var _slots: Array = []
var _pools := {}
var _paths := {}
var _spawned := 0
var _hero := Vector3.ZERO
var _fight := false
var _tint := false
var _gilded := false
var _turn_k := 0.0
var _big: Array[Enemy] = []   # kucukler bunlarin cevresinden dolasir
var boss: Enemy
var _near := {}
var _far := {}
var _crowded := false


func _ready() -> void:
	_slots.resize(COLS * ROWS)


func big() -> Array[Enemy]:
	return _big


func prewarm(kinds: Array[String]) -> void:
	for id in kinds:
		_pool(id)


func _pool(id: String) -> InstPool:
	if not _pools.has(id):
		var one: bool = GameData.enemies[id].get("boss", false)
		_pools[id] = InstPool.create(self, GameData.soft_mesh(GameData.crowd_mesh(GameData.enemies[id]["model"], not one), 0.12), 6 if one else CAP, false, true)
		if not one:
			_near[id] = (_pools[id] as InstPool).multimesh.mesh
			_far[id] = GameData.soft_mesh(GameData.crowd_mesh(GameData.enemies[id]["model"], true, "crowd"), 0.12)
	return _pools[id]


## Saha kalabaliklasinca askerler daha az ucgenle cizilir.
func _detail() -> void:
	var want := list.size() > (45 if _crowded else 60)
	if want == _crowded:
		return
	_crowded = want
	for id: String in _near:
		(_pools[id] as InstPool).multimesh.mesh = _far[id] if want else _near[id]


func alive_count() -> int:
	return list.size()


func spawn(type: String, path: String, at: float, hp_mul := 1.0) -> Enemy:
	var e := Enemy.new()
	e.cfg = GameData.enemies[type]
	e.type = type
	e.path = _path(path)
	e.gold = int(e.cfg["gold"])
	e.road = path
	e.length = (e.path.size() - 2) * STEP
	e.dist = e.length * at
	_spawned += 1
	e.radius = float(e.cfg["radius"])
	e.small = e.radius <= 0.7
	e.speed = float(e.cfg["speed"]) * float(b.level["speed"])
	e.scale = float(e.cfg["scale"]) * float(b.level["scale"])
	e.damage = float(e.cfg["damage"]) * float(b.level["damage"])
	e.armor = float(e.cfg.get("armor", 0.0))
	e.ranged = float(e.cfg.get("ranged", 0.0))
	e.mul = hp_mul
	for a: Dictionary in e.cfg.get("abilities", []):
		e.acts.append({"cfg": a, "t": float(a["every"]) * randf_range(0.5, 0.8)})
	if e.cfg.has("heal"):
		e.acts.append({"cfg": {"do": "heal", "every": e.cfg["heal_every"]}, "t": 1.5})
	# Dort sira halinde, kalabalik yuru.
	e.lane = [-0.95, 0.35, -0.35, 0.95][_spawned % 4] + randf_range(-0.12, 0.12)
	if float(e.cfg["speed"]) > 2.0:
		e.lane = signf(e.lane) * 1.2   # hizlilar yolun kenarindan gecer
	if e.radius > 0.7 or e.cfg.has("heal"):
		e.lane = 0.0
	e.lane_now = e.lane
	e.max_hp = float(e.cfg["hp"]) * hp_mul
	e.hp = e.max_hp
	e.height = float(e.cfg["height"])
	e.phase = randf() * TAU
	e.pos = _path_pos(e)
	list.append(e)
	if e.radius > 0.7:
		_big.append(e)
	if e.cfg.get("boss", false):
		boss = e
	return e


## Seckin asker: iri, altin renkli, cok dayanikli; kirilinca bol altin verir.
func promote(e: Enemy) -> void:
	var c: Dictionary = b.level["elite"]
	e.elite = true
	e.max_hp *= float(c["hp"])
	e.hp = e.max_hp
	e.damage *= float(c["damage"])
	e.scale *= float(c["scale"])
	e.height *= float(c["scale"])
	e.gold *= int(c["gold"])


func _path_pos(e: Enemy) -> Vector3:
	var f := clampf(e.dist / STEP, 0.0, e.path.size() - 1.001)
	var i := int(f)
	var p := e.path[i]
	var d := e.path[i + 1] - p
	return p + d * (f - i) + Vector3(-d.z, 0, d.x) * (e.lane_now / STEP)


## Yol egrisi bir kez orneklenir, her karede egri hesabi yapilmaz.
func _path(id: String) -> PackedVector3Array:
	if not _paths.has(id):
		var c: Curve3D = b.world.curves[id]
		var l := c.get_baked_length()
		var pts := PackedVector3Array()
		for i in int(l / STEP) + 1:
			var q := c.sample_baked(i * STEP, true)
			q.y = b.world.height(q.x, q.z)
			pts.append(q)
		_paths[id] = pts
	return _paths[id]


func slot_pos(i: int) -> Vector3:
	var c := i % COLS
	var off := float((c + 1) / 2) * (1.0 if c % 2 else -1.0)
	return Vector3(off * GAP, 0, 1.05 + (i / COLS) * GAP)


## Menzildeki en yakin dusman. sur_first ise sura en yakin olan secilir.
func nearest(from: Vector3, radius: float, wall_first := false) -> Enemy:
	var best: Enemy = null
	var bd := INF
	var r2 := radius * radius
	for e in list:
		var dx := e.pos.x - from.x
		var dz := e.pos.z - from.z
		var d := dx * dx + dz * dz
		if d > r2 or e.dead:
			continue
		var score := e.pos.z if wall_first else d
		if score < bd:
			bd = score
			best = e
	return best


func within(from: Vector3, radius: float) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for e in list:
		var dx := e.pos.x - from.x
		var dz := e.pos.z - from.z
		var r := radius + e.radius * 0.5
		if not e.dead and dx * dx + dz * dz < r * r:
			out.append(e)
	return out


func nearest_many(from: Vector3, radius: float, count: int) -> Array[Enemy]:
	if count == 1:
		var single: Array[Enemy] = []
		var one := nearest(from, radius)
		if one:
			single.append(one)
		return single
	var out := within(from, radius)
	out.sort_custom(func(x: Enemy, y: Enemy) -> bool: return x.pos.distance_squared_to(from) < y.pos.distance_squared_to(from))
	if out.size() > count:
		out.resize(count)
	return out


func hurt(e: Enemy, dmg: float, from: Vector3, crit := false, pierce := false) -> void:
	if e.dead:
		return
	if e.armor > 0.0 and not pierce:
		dmg *= 1.0 - e.armor
	e.hp -= dmg
	e.flash = 1.0
	Sfx.play("crit" if crit else "hit")
	var c := e.pos + Vector3.UP * e.height * 0.6
	if SaveData.numbers:
		b.fx.text(e.pos + Vector3.UP * (e.height + 0.2), str(int(dmg)), Color("ffb02e") if crit else Color("fff6d8"), 58 if crit else (38 if dmg < 20 else 48))
	b.fx.spark(c + (from - e.pos).normalized() * e.radius * 0.6, 0.9)
	if e.hp <= 0.0:
		_die(e, from)


func _die(e: Enemy, from: Vector3) -> void:
	e.dead = true
	if e.slot >= 0:
		_slots[e.slot] = null
	_big.erase(e)
	if boss == e:
		boss = null
	b.on_kill(e)
	var big := e.radius > 0.7
	Sfx.play("break", 2.0 if big else 0.0, 0.7 if big else 1.0)
	b.fx.burst(e.pos + Vector3.UP * 0.4, Color("e0402f"), 22 if big else 7, 1.5 if big else 1.0)
	b.fx.puff(e.pos + Vector3.UP * 0.4, 7 if big else 3, 1.7 if big else 0.9, Color("ffd9c2"))
	b.fx.spark(e.pos + Vector3.UP * 0.7, 2.6 if big else 1.5)
	b.world.shake(float(e.cfg["shake"]))
	if e.cfg.has("explode") and e.cd < 50.0:
		_explode(e, false)
	if e.cfg.has("split"):
		for i in int(e.cfg["split"][1]):
			var c := spawn(e.cfg["split"][0], e.road, 0.0, e.mul)
			c.dist = clampf(e.dist - 0.9 + i * 0.6, 0.0, e.length)
			c.lane = -0.9 + i * 0.6
			c.lane_now = c.lane
			c.pos = e.pos + Vector3(c.lane, 0, 0.4 * (i % 2))
	b.coins.drop(e.pos, b.bonus_gold(e.gold), (e.pos - from).normalized())


func tick(dt: float) -> void:
	for id: String in _pools:
		(_pools[id] as InstPool).begin()
	_hero = b.hero.position
	_gilded = not (b.level["elite"] as Dictionary).is_empty()
	_tint = float(b.mods["slow"]) > 0.0
	_fight = b.hero.alive and not b.over
	_turn_k = 1.0 - exp(-10.0 * dt)
	for e in list:
		if e.dead:
			continue
		if not e.acts.is_empty() and not b.over:
			_abilities(e, dt)
			if e.dead:
				continue
		_move(e, dt)
		if e.dead:
			continue
		_draw_enemy(e, dt)
	_separate(dt)
	_detail()
	for id: String in _pools:
		(_pools[id] as InstPool).end()
	list = list.filter(func(e: Enemy) -> bool: return not e.dead)


func _move(e: Enemy, dt: float) -> void:
	e.cd = maxf(e.cd - dt, 0.0)
	e.tough -= dt
	if e.stun > 0.0:
		e.stun -= dt
		return
	var speed := e.speed
	if e.tell > 0.0:
		return
	if e.rush > 0.0:
		e.rush -= dt
		speed = e.speed * 4.5
	if e.slow > 0.0:
		e.slow -= dt
		speed *= 0.5
	var target := e.pos
	var face := Vector3.ZERO
	var moving := true
	var hx := _hero.x - e.pos.x
	var hz := _hero.z - e.pos.z
	var reach := e.radius + 0.75
	var to_hero := Vector3(hx, 0, hz)
	var fight := _fight and hx * hx + hz * hz < reach * reach
	if fight:
		moving = false
		face = to_hero
		if e.cd <= 0.0:
			_strike(e)
			if e.cfg.has("explode"):
				_explode(e, true)
				return
			b.hero.hurt(e.damage, e)
			if e.cfg.has("chill"):
				b.hero.chill = float(e.cfg["chill"])
			if e.dead:
				return
	elif b.wall.broken:
		target = e.pos + Vector3(-e.pos.x * 0.15, 0, -2)
	elif e.ranged > 0.0 and e.dist >= e.length - e.ranged and e.slot < 0:
		moving = false
		face = Vector3(-e.pos.x * 0.3, 0, -e.pos.z)
		if e.cd <= 0.0 and not b.over:
			_strike(e)
			var x := clampf(e.pos.x * 0.6, -4.0, 4.0)
			var d := e.damage
			b.shots.lob("rock_shot", e.pos + Vector3.UP * 1.2, Vector3(x, 0.9, 0.3), func() -> void: b.wall.hurt(d, x))
	elif e.dist < e.length - 0.5:
		_steer(e, dt)
		e.dist += speed * dt
		target = _path_pos(e)
	else:
		if e.slot < 0 or e.slot >= COLS:
			_seek_slot(e)
		if e.slot >= 0:
			target = slot_pos(e.slot)
			if e.radius > 0.7:
				target.z += 0.35
		if e.pos.distance_to(target) < 0.12:
			moving = false
			face = Vector3(0, 0, -1)
			if e.slot >= 0 and e.slot < COLS and e.cd <= 0.0 and not b.over:
				_strike(e)
				if e.cfg.has("explode"):
					_explode(e, true)
					return
				b.wall.hurt(e.damage, e.pos.x)
	if moving:
		# Yokus: yukseklik yolun kendisinden gelir, ayrica hesap gerekmez.
		e.pos.y = lerpf(e.pos.y, target.y, _turn_k)
		var step := target - e.pos
		step.y = 0
		face = step
		e.pos += step.limit_length(speed * 1.35 * dt)
		e.phase += dt * speed * 5.0
	else:
		# Durunca adim yarida kalmaz, ayaklar yere basar.
		e.phase = move_toward(e.phase, roundf(e.phase / PI) * PI, dt * 9.0)
	if face.length_squared() > 0.0001:
		e.yaw = lerp_angle(e.yaw, atan2(face.x, face.z), _turn_k)


## Sersemletme tek yerden gecer: iri dusman ve patron surekli kilitlenemez.
func stun(e: Enemy, t: float) -> void:
	if t <= 0.0 or e.dead:
		return
	if e.small:
		e.stun = maxf(e.stun, t)
	elif e.tough <= 0.0:
		e.stun = t * 0.6
		e.tough = e.stun + (4.0 if e.cfg.get("boss", false) else 2.0)


## Askerler ve kahraman ic ice gecmez. Iki karede bir, ucte biri denetlenir.
var _turn := 0
var _grid := {}


func _separate(dt: float) -> void:
	_turn += 1
	if _turn % 2:
		return
	_grid.clear()
	for e in list:
		if e.small and not e.dead:
			var k := (int(e.pos.x + 64.0) << 8) + int(e.pos.z + 64.0)
			if _grid.has(k):
				(_grid[k] as Array).append(e)
			else:
				_grid[k] = [e]
	var lim := minf(18.0 * dt, 0.4)
	for i in range(_turn / 2 % 3, list.size(), 3):
		var e := list[i]
		if e.dead or not e.small or e.slot >= 0:
			continue
		var walking := e.dist < e.length - 0.5 and not (e.ranged > 0.0 and e.dist >= e.length - e.ranged)
		var px := 0.0
		var pz := 0.0
		var cx := int(e.pos.x + 64.0)
		var cz := int(e.pos.z + 64.0)
		for gx in range(cx - 1, cx + 2):
			for gz in range(cz - 1, cz + 2):
				var cell: Variant = _grid.get((gx << 8) + gz)
				if cell == null:
					continue
				for o: Enemy in cell:
					if o == e:
						continue
					var dx := e.pos.x - o.pos.x
					var dz := e.pos.z - o.pos.z
					var d2 := dx * dx + dz * dz
					var r := (e.radius + o.radius) * 0.82
					if d2 >= r * r:
						continue
					if d2 < 0.0004:
						dx = cos(e.phase)
						dz = sin(e.phase)
						d2 = 1.0
					var d := sqrt(d2)
					px += dx / d * (r - minf(d, r))
					pz += dz / d * (r - minf(d, r))
		if _fight:
			var hx := e.pos.x - _hero.x
			var hz := e.pos.z - _hero.z
			var h2 := hx * hx + hz * hz
			var hr := e.radius + 0.32
			if h2 < hr * hr and h2 > 0.0004:
				var h := sqrt(h2)
				e.pos.x += hx / h * minf(hr - h, lim)
				e.pos.z += hz / h * minf(hr - h, lim)
		if px == 0.0 and pz == 0.0:
			continue
		if walking:
			# Yururken yalnizca yana acilir: yol ustunde kalir.
			var f := clampi(int(e.dist / STEP), 0, e.path.size() - 2)
			var dir := e.path[f + 1] - e.path[f]
			var side := (px * -dir.z + pz * dir.x) / STEP
			e.lane_now = clampf(e.lane_now + clampf(side * 0.5, -lim, lim), -1.35, 1.35)
			# Arkadaki biraz bekler, sira acilir.
			var along := (px * dir.x + pz * dir.z) / STEP
			if along < 0.0:
				e.dist = maxf(e.dist + maxf(along * 0.5, -lim * 0.5), 0.0)
		else:
			e.pos.x = clampf(e.pos.x + clampf(px * 0.5, -lim, lim), -9.5, 9.5)
			e.pos.z = maxf(e.pos.z + clampf(pz * 0.5, -lim, lim), 1.0)


func _strike(e: Enemy) -> void:
	e.cd = float(e.cfg["attack_interval"]) * randf_range(0.9, 1.1)
	e.lunge = 1.0


func _seek_slot(e: Enemy) -> void:
	var limit: int = _slots.size() if e.slot < 0 else e.slot
	for i in limit:
		if _slots[i] == null:
			if e.slot >= 0:
				if i / COLS >= e.slot / COLS:
					return
				_slots[e.slot] = null
			_slots[i] = e
			e.slot = i
			return


func _draw_enemy(e: Enemy, dt: float) -> void:
	e.flash = maxf(e.flash - dt * 7.0, 0.0)
	e.lunge = maxf(e.lunge - dt * 3.2, 0.0)
	b.world.blob(e.pos, e.radius * 1.06)
	if e.tell > 0.0:
		# Yer sarsintisi uyarisi: buyuyen kizil halka.
		e.tell -= dt
		var r := float(e.tell_cfg["radius"])
		b.world.warn(e.pos, r * (1.0 - clampf(e.tell, 0.0, 1.0) * 0.55))
		if e.tell <= 0.0:
			_stomp(e, r)
	var pool := _pool(e.type)
	var c := cos(e.yaw) * e.scale
	var s := sin(e.yaw) * e.scale
	var i := pool.add(Transform3D(Vector3(c, 0, -s), Vector3(0, e.scale, 0), Vector3(s, 0, c), e.pos))
	if i >= 0:
		pool.multimesh.set_instance_custom_data(i, Color(e.flash * 0.85, fmod(e.phase, TAU), e.lunge, 1.0))
		if _tint or _gilded:
			pool.multimesh.set_instance_color(i, Color(0.55, 0.85, 1.6) if e.slow > 0.0 else (GILD if e.elite else Color.WHITE))


## Kucuk askerler onlerindeki devin icinden gecmez, yanindan dolasir.
func _steer(e: Enemy, dt: float) -> void:
	var want := e.lane
	if e.radius <= 0.7:
		for g in _big:
			if g.road == e.road and absf(g.dist - e.dist) < g.radius + 1.4:
				want = (g.radius + 0.55) * (1.0 if e.lane >= 0.0 else -1.0)
				break
	if e.lane_now != want:
		e.lane_now = move_toward(e.lane_now, want, dt * 1.6)


func _explode(e: Enemy, at_target: bool) -> void:
	e.cd = 99.0   # ikinci kez patlamasin
	var r := float(e.cfg["explode"])
	b.fx.wave(e.pos, r + 0.4, Color(1.0, 0.55, 0.2))
	b.fx.puff(e.pos + Vector3.UP * 0.5, 6, 1.6, Color("6b5a66"))
	b.world.shake(0.25)
	if at_target:
		if e.pos.z < 3.4:
			b.wall.hurt(e.damage, e.pos.x)
		if b.hero.alive and b.hero.position.distance_to(e.pos) < r:
			b.hero.hurt(e.damage * 0.7)
		e.hp = 0.0
		_die(e, e.pos + Vector3.BACK)
	else:
		for o in within(e.pos, r):
			if o != e:
				hurt(o, minf(e.max_hp * 1.2, o.max_hp * 0.6), e.pos, false, true)


func _abilities(e: Enemy, dt: float) -> void:
	if e.stun > 0.0 or e.tell > 0.0:
		return
	for a in e.acts:
		a["t"] -= dt
		if a["t"] > 0.0:
			continue
		var c: Dictionary = a["cfg"]
		a["t"] = float(c["every"])
		match c["do"]:
			"heal":
				var any := false
				for o in within(e.pos, float(e.cfg["heal_radius"])):
					if o != e and o.hp < o.max_hp and not o.cfg.get("boss", false):
						o.hp = minf(o.hp + o.max_hp * float(e.cfg["heal"]), o.max_hp)
						b.fx.spark(o.pos + Vector3.UP * o.height, 0.8)
						any = true
				if any:
					Sfx.play("heal")
					b.fx.wave(e.pos, float(e.cfg["heal_radius"]), Color(0.45, 1.0, 0.55))
			"summon":
				if list.size() > CAP - 20:
					continue
				b.fx.wave(e.pos, 3.0, Color("b06aff"))
				Sfx.play("magic", 4.0, 0.6)
				for i in int(c["count"]):
					var s := spawn(c["type"], e.road, 0.0, e.mul)
					s.dist = clampf(e.dist + 1.2 + (i / 2) * 0.8, 0.0, e.length)
					s.pos = _path_pos(s)
					b.fx.puff(s.pos + Vector3.UP * 0.4, 2, 1.0, Color("c9a6ff"))
			"stomp":
				if b.hero.alive and b.hero.position.distance_to(e.pos) < float(c["radius"]) + 1.0:
					e.tell = 1.0
					Sfx.play("warn")
					e.tell_cfg = c
					return
				a["t"] = 0.5
			"charge":
				if e.dist < e.length - 4.0:
					e.rush = float(c["time"])
					Sfx.play("boss")
					b.fx.text(e.pos + Vector3.UP * e.height, tr("BOSS_CHARGE"), Color("ffb02e"), 60)
					b.world.shake(0.3)
			"freeze":
				if not b.towers.is_empty():
					Sfx.play("freeze")
				for t in b.towers:
					t.frozen = float(c["time"])
					b.fx.text(t.position + Vector3.UP * 3.6, tr("FROZEN"), Color("9fe6ff"), 46)
				if b.towers.is_empty():
					a["t"] = 2.0


func _stomp(e: Enemy, r: float) -> void:
	b.world.shake(0.55)
	Sfx.play("boom", 3.0, 0.8)
	b.fx.wave(e.pos, r + 0.3, Color(1.0, 0.4, 0.25))
	b.fx.puff(e.pos + Vector3.UP * 0.2, 9, 1.8, Color("e8d3b0"))
	e.lunge = 1.0
	if b.hero.alive and b.hero.position.distance_to(e.pos) < r:
		b.hero.hurt(float(e.tell_cfg["damage"]) * float(b.level["damage"]))
		if e.tell_cfg.has("chill"):
			b.hero.chill = float(e.tell_cfg["chill"])
