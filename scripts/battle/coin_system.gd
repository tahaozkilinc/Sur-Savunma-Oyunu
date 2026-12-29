class_name CoinSystem
extends Node3D
## Altinlar: sacilma, yerde bekleme, kahramana cekilme. Insa alanina akan altinlar da burada.

class Coin:
	extends RefCounted
	var p := Vector3.ZERO
	var v := Vector3.ZERO
	var r := Vector3.ZERO
	var state := 0   # 0 havada, 1 yerde, 2 kahramana ucuyor, 3 hedefe odeme
	var value := 1
	var t := 0.0
	var from := Vector3.ZERO
	var to := Vector3.ZERO

const MAX := 420
const BIG := 1.45      # altin uzaktan da belli olsun

var b: Battle
var list: Array[Coin] = []
var _pool: InstPool
var _rest: InstPool      # yerde duranlar: yalnizca degisince guncellenir
var _rest_blob: InstPool
var _dirty := false
var _turn := 0


func _ready() -> void:
	_pool = InstPool.create(self, GameData.model_mesh("coin"), MAX + 60)
	_rest = InstPool.create(self, GameData.model_mesh("coin"), MAX + 60)
	_rest_blob = InstPool.create(self, b.world._quad("blob"), MAX + 60)


func drop(pos: Vector3, amount: int, dir: Vector3) -> void:
	for i in amount:
		if list.size() >= MAX:
			# Sinir asilirsa deger var olan altina eklenir, altin kaybolmaz.
			list[randi() % list.size()].value += 1
			continue
		var c := Coin.new()
		c.p = pos + Vector3.UP * 0.6
		var a := randf() * TAU
		c.v = Vector3(cos(a), 0, sin(a)) * randf_range(0.1, 0.7) + dir * 0.15 + Vector3.UP * randf_range(3.6, 5.0)
		# Kahramanin gidemedigi yerde olen dusmanin altini sahaya dogru sicrar.
		var area := Hero.BOUNDS.grow(-0.5)
		var land := Vector2(c.p.x + c.v.x * 0.9, c.p.z + c.v.z * 0.9)
		var ok := land.clamp(area.position, area.end)
		c.v += Vector3(ok.x - land.x, 0, ok.y - land.y) / 0.9
		c.r = Vector3(randf() * TAU, randf() * TAU, 0)
		list.append(c)


func pay(from: Vector3, to: Vector3) -> void:
	var c := Coin.new()
	c.state = 3
	c.from = from
	c.to = to
	c.value = 0
	c.r = Vector3(randf() * TAU, 0, randf() * TAU)
	list.append(c)


func collect_all() -> void:
	for c in list:
		if c.state != 3:
			c.state = 2
			c.t = 0.0
	_dirty = true


func nearest_ground(from: Vector3) -> Coin:
	var best: Coin = null
	var bd := INF
	for c in list:
		if c.state > 1:
			continue
		var d := c.p.distance_squared_to(from)
		if d < bd:
			bd = d
			best = c
	return best


func tick(dt: float) -> void:
	var h := b.hero.position + Vector3.UP * 0.8
	var pr := float(b.mods["pickup_radius"])
	var got := 0
	var removed := false
	_turn += 1
	var check := b.hero.alive and _turn % 3 == 0
	_pool.begin()
	for c in list:
		match c.state:
			0:
				c.v.y -= 15.0 * dt
				c.p += c.v * dt
				c.r += Vector3(9, 7, 0) * dt
				var g := b.world.height(c.p.x, c.p.z) + 0.1
				if c.p.y < g:
					c.p.y = g
					if absf(c.v.y) < 2.0:
						c.state = 1
						_dirty = true
						c.r = Vector3(randf_range(-0.35, 0.35), c.r.y, randf_range(-0.35, 0.35))
					else:
						c.v = Vector3(c.v.x * 0.3, -c.v.y * 0.35, c.v.z * 0.3)
				c.t += dt
				if c.t > 0.35 and b.hero.alive and _near(c.p, h, pr):
					c.state = 2
					c.t = 0.0
			1:
				if check and _near(c.p, h, pr):
					c.state = 2
					c.t = 0.0
					_dirty = true
				continue
			2:
				c.t += dt
				c.p = c.p.move_toward(h, (9.0 + c.t * 55.0) * dt)
				c.r += Vector3(12, 0, 8) * dt
				if c.p.distance_squared_to(h) < 0.16:
					got += c.value
					c.state = 9
					removed = true
			3:
				c.t += dt * 3.2
				c.p = c.from.lerp(c.to, c.t) + Vector3.UP * sin(c.t * PI) * 1.4
				c.r += Vector3(12, 0, 8) * dt
				if c.t >= 1.0:
					c.state = 9
					removed = true
		if c.state != 9:
			_pool.add(Transform3D(Basis.from_euler(c.r).scaled(Vector3.ONE * BIG), c.p))
	_pool.end()
	if _dirty:
		_dirty = false
		_rest.begin()
		_rest_blob.begin()
		for c in list:
			if c.state == 1:
				_rest.add(Transform3D(Basis.from_euler(c.r).scaled(Vector3.ONE * BIG), c.p + Vector3.UP * 0.05))
				_rest_blob.add(Transform3D(Basis.from_scale(Vector3(0.52, 1, 0.44)), Vector3(c.p.x - 0.09, 0.05, c.p.z - 0.05)))
		_rest.end()
		_rest_blob.end()
	if removed:
		list = list.filter(func(c: Coin) -> bool: return c.state != 9)
	if got > 0:
		b.add_gold(got)
		Sfx.play("coin")
		b.fx.text(h + Vector3.UP * 1.0, "+%d" % got, Color("ffd23e"), 44)


func _near(a: Vector3, c: Vector3, r: float) -> bool:
	var dx := a.x - c.x
	var dz := a.z - c.z
	return dx * dx + dz * dz < r * r
