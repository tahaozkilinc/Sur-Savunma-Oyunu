class_name ProjectileSystem
extends Node3D
## Hedefini takip eden oklar ve isik toplari.

class Shot:
	extends RefCounted
	var kind: String
	var p := Vector3.ZERO
	var dir := Vector3.FORWARD
	var target: EnemySystem.Enemy
	var last := Vector3.ZERO
	var dmg := 1.0
	var speed := 20.0
	var from := Vector3.ZERO
	var splash := 0.0
	var crit := false
	var main := false   # kahramanin normal vurusu: ozel gucu doldurur
	var done := false
	var land: Callable       # hedefsiz atis: varinca calisir
	var total := 0.0         # kavisli ucus icin toplam yol
	var slow := 0.0

var b: Battle
var list: Array[Shot] = []
var _pools := {}


func _ready() -> void:
	for id: String in ["arrow", "magic_orb", "light_arrow", "bomb", "rock_shot", "ice_shard"]:
		_pools[id] = InstPool.create(self, GameData.model_mesh(id), 90, false, false, false)


func fire(kind: String, from: Vector3, target: EnemySystem.Enemy, dmg: float, speed := 22.0, splash := 0.0, crit := false, main := false, slow := 0.0) -> void:
	var s := Shot.new()
	s.kind = kind
	s.p = from
	s.from = from
	s.target = target
	s.dmg = dmg
	s.speed = speed
	s.splash = splash
	s.crit = crit
	s.main = main
	s.last = target.pos + Vector3.UP * target.height * 0.55
	s.dir = (s.last - from).normalized()
	s.slow = slow
	if kind == "bomb":
		s.total = s.last.distance_to(from)
	list.append(s)


## Bir noktaya kavisle atilan tas.
func lob(kind: String, from: Vector3, to: Vector3, land: Callable) -> void:
	var s := Shot.new()
	s.kind = kind
	s.p = from
	s.last = to
	s.speed = 11.0
	s.total = to.distance_to(from)
	s.land = land
	list.append(s)


func tick(dt: float) -> void:
	for id: String in _pools:
		(_pools[id] as InstPool).begin()
	for s in list:
		if s.target and not s.target.dead:
			s.last = s.target.pos + Vector3.UP * s.target.height * 0.55
		elif s.target and s.splash <= 0.0:
			# Hedef yolda oldu: ok yakindaki baska dusmana doner.
			var other := b.enemies.nearest(s.last, 3.0)
			if other:
				s.target = other
				s.last = other.pos + Vector3.UP * other.height * 0.55
		var to := s.last - s.p
		var step := s.speed * dt
		if to.length() <= step + 0.2:
			s.done = true
			if s.target == null:
				if not b.over:
					s.land.call()
				continue
			if s.splash > 0.0:
				b.fx.wave(s.last, s.splash + 0.5, Color(1.0, 0.6, 0.25) if s.kind == "bomb" else Color(0.55, 0.75, 1.0))
				if s.kind == "bomb":
					b.fx.puff(s.last, 4, 1.2, Color("8a7a80"))
				b.fx.spark(s.last, 1.8)
				b.world.shake(0.04)
				if s.kind == "bomb" or s.kind == "magic_orb":
					Sfx.play("boom", -4.0 if s.kind == "bomb" else -9.0, 1.0 if s.kind == "bomb" else 1.5)
				var hit := b.enemies.within(s.last, s.splash)
				for e in hit:
					b.enemies.hurt(e, s.dmg, s.from, s.crit, s.kind == "bomb")
					if s.slow > 0.0:
						e.slow = maxf(e.slow, s.slow)
				if s.main:
					b.hero.on_hit(hit, s.dmg)
			elif not s.target.dead:
				b.enemies.hurt(s.target, s.dmg, s.from, s.crit)
				if s.main:
					b.hero.on_hit([s.target], s.dmg)
			continue
		s.dir = to.normalized()
		s.p += s.dir * step
		if s.kind == "magic_orb":
			b.world.glow(s.p, 0.9, Color(0.4, 0.6, 1.0))
		elif s.kind == "light_arrow":
			b.world.glow(s.p, 0.45)
		# Modelin onu +Z.
		var at := s.p
		if s.total > 0.0:
			at.y += sin(PI * clampf(s.last.distance_to(s.p) / s.total, 0.0, 1.0)) * s.total * 0.22
		(_pools[s.kind] as InstPool).add(Transform3D(Basis.looking_at(s.dir, Vector3.UP if absf(s.dir.y) < 0.98 else Vector3.RIGHT, true), at))
	for id: String in _pools:
		(_pools[id] as InstPool).end()
	list = list.filter(func(s: Shot) -> bool: return not s.done)
