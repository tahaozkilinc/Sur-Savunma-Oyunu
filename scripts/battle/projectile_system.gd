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

var b: Battle
var list: Array[Shot] = []
var _pools := {}


func _ready() -> void:
	for id: String in ["arrow", "magic_orb", "light_arrow"]:
		_pools[id] = InstPool.create(self, GameData.model_mesh(id), 90, false, false, id == "arrow")


func fire(kind: String, from: Vector3, target: EnemySystem.Enemy, dmg: float, speed := 22.0, splash := 0.0, crit := false, main := false) -> void:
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
	list.append(s)


func tick(dt: float) -> void:
	for id: String in _pools:
		(_pools[id] as InstPool).begin()
	for s in list:
		if not s.target.dead:
			s.last = s.target.pos + Vector3.UP * s.target.height * 0.55
		var to := s.last - s.p
		var step := s.speed * dt
		if to.length() <= step + 0.2:
			s.done = true
			if s.splash > 0.0:
				b.fx.wave(s.last, s.splash + 0.5, Color(0.55, 0.75, 1.0))
				b.fx.spark(s.last, 1.8)
				b.world.shake(0.04)
				var hit := b.enemies.within(s.last, s.splash)
				for e in hit:
					b.enemies.hurt(e, s.dmg, s.from, s.crit)
				if s.main:
					b.hero.on_hit(hit, s.dmg)
			else:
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
		(_pools[s.kind] as InstPool).add(Transform3D(Basis.looking_at(s.dir, Vector3.UP if absf(s.dir.y) < 0.98 else Vector3.RIGHT, true), s.p))
	for id: String in _pools:
		(_pools[id] as InstPool).end()
	list = list.filter(func(s: Shot) -> bool: return not s.done)
