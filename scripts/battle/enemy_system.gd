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

const COLS := 7
const ROWS := 4
const GAP := 0.95
const STEP := 0.3

var b: Battle
var list: Array[Enemy] = []
var _slots: Array = []
var _pools := {}
var _paths := {}
var _spawned := 0
var _hero := Vector3.ZERO
var _fight := false
var _tint := false
var _turn_k := 0.0


func _ready() -> void:
	_slots.resize(COLS * ROWS)
	for id: String in GameData.enemies:
		_pools[id] = InstPool.create(self, GameData.model_mesh(GameData.enemies[id]["model"]), 160, false, true)


func alive_count() -> int:
	return list.size()


func spawn(type: String, path: String, at: float, hp_mul := 1.0) -> void:
	var e := Enemy.new()
	e.cfg = GameData.enemies[type]
	e.type = type
	e.path = _path(path)
	e.length = (e.path.size() - 2) * STEP
	e.dist = e.length * at
	_spawned += 1
	e.radius = float(e.cfg["radius"])
	e.speed = float(e.cfg["speed"])
	e.scale = float(e.cfg["scale"])
	e.damage = float(e.cfg["damage"])
	# Ikili sira halinde yuru.
	e.lane = (0.52 if _spawned % 2 else -0.52) + randf_range(-0.1, 0.1)
	if e.radius > 0.7:
		e.lane = 0.0
	e.max_hp = float(e.cfg["hp"]) * hp_mul
	e.hp = e.max_hp
	e.height = float(e.cfg["height"])
	e.phase = randf() * TAU
	e.pos = _path_pos(e)
	list.append(e)


func _path_pos(e: Enemy) -> Vector3:
	var f := clampf(e.dist / STEP, 0.0, e.path.size() - 1.001)
	var i := int(f)
	var p := e.path[i]
	var d := e.path[i + 1] - p
	return p + d * (f - i) + Vector3(-d.z, 0, d.x) * (e.lane / STEP)


## Yol egrisi bir kez orneklenir, her karede egri hesabi yapilmaz.
func _path(id: String) -> PackedVector3Array:
	if not _paths.has(id):
		var c: Curve3D = b.world.curves[id]
		var l := c.get_baked_length()
		var pts := PackedVector3Array()
		for i in int(l / STEP) + 1:
			pts.append(c.sample_baked(i * STEP, true))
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


func hurt(e: Enemy, dmg: float, from: Vector3, crit := false) -> void:
	if e.dead:
		return
	e.hp -= dmg
	e.flash = 1.0
	var c := e.pos + Vector3.UP * e.height * 0.6
	b.fx.text(e.pos + Vector3.UP * (e.height + 0.2), str(int(dmg)), Color("ffb02e") if crit else Color("fff6d8"), 58 if crit else (38 if dmg < 20 else 48))
	b.fx.spark(c + (from - e.pos).normalized() * e.radius * 0.6, 0.9)
	if e.hp <= 0.0:
		_die(e, from)


func _die(e: Enemy, from: Vector3) -> void:
	e.dead = true
	if e.slot >= 0:
		_slots[e.slot] = null
	b.on_kill(e)
	var big := e.radius > 0.7
	b.fx.burst(e.pos + Vector3.UP * 0.4, Color("e0402f"), 22 if big else 7, 1.5 if big else 1.0)
	b.fx.puff(e.pos + Vector3.UP * 0.4, 7 if big else 3, 1.7 if big else 0.9, Color("ffd9c2"))
	b.fx.spark(e.pos + Vector3.UP * 0.7, 2.6 if big else 1.5)
	b.world.shake(float(e.cfg["shake"]))
	b.coins.drop(e.pos, b.bonus_gold(int(e.cfg["gold"])), (e.pos - from).normalized())


func tick(dt: float) -> void:
	for id: String in _pools:
		(_pools[id] as InstPool).begin()
	_hero = b.hero.position
	_tint = float(b.mods["slow"]) > 0.0
	_fight = b.hero.alive and not b.over
	_turn_k = 1.0 - exp(-10.0 * dt)
	for e in list:
		if e.dead:
			continue
		_move(e, dt)
		_draw_enemy(e, dt)
	for id: String in _pools:
		(_pools[id] as InstPool).end()
	list = list.filter(func(e: Enemy) -> bool: return not e.dead)


func _move(e: Enemy, dt: float) -> void:
	e.cd = maxf(e.cd - dt, 0.0)
	if e.stun > 0.0:
		e.stun -= dt
		return
	var speed := e.speed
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
			b.hero.hurt(e.damage, e)
	elif b.wall.broken:
		target = e.pos + Vector3(-e.pos.x * 0.15, 0, -2)
	elif e.dist < e.length - 0.5:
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
				b.wall.hurt(e.damage, e.pos.x)
	if moving:
		var step := target - e.pos
		step.y = 0
		face = step
		e.pos += step.limit_length(speed * 1.35 * dt)
		e.phase += dt * speed * 5.0
	if face.length_squared() > 0.0001:
		e.yaw = lerp_angle(e.yaw, atan2(face.x, face.z), _turn_k)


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
	e.lunge = maxf(e.lunge - dt * 4.0, 0.0)
	b.world.blob(e.pos, e.radius * 1.06)
	var pool: InstPool = _pools[e.type]
	var c := cos(e.yaw) * e.scale
	var s := sin(e.yaw) * e.scale
	var i := pool.add(Transform3D(Vector3(c, 0, -s), Vector3(0, e.scale, 0), Vector3(s, 0, c), e.pos))
	if i >= 0:
		pool.multimesh.set_instance_custom_data(i, Color(e.flash * 0.85, fmod(e.phase, TAU), e.lunge, 1.0))
		if _tint:
			pool.multimesh.set_instance_color(i, Color(0.55, 0.85, 1.6) if e.slow > 0.0 else Color.WHITE)
