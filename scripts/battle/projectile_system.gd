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
	var done := false

var b: Battle
var list: Array[Shot] = []
var _pools := {}


func _ready() -> void:
	for id: String in ["arrow", "light_bolt"]:
		_pools[id] = InstPool.create(self, GameData.model_mesh(id), 90, false, false, id == "arrow")


func fire(kind: String, from: Vector3, target: EnemySystem.Enemy, dmg: float, speed := 22.0) -> void:
	var s := Shot.new()
	s.kind = kind
	s.p = from
	s.from = from
	s.target = target
	s.dmg = dmg
	s.speed = speed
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
			b.enemies.hurt(s.target, s.dmg, s.from)
			continue
		s.dir = to.normalized()
		s.p += s.dir * step
		if s.kind == "light_bolt":
			b.world.glow(s.p, 0.75)
		# Modelin onu +Z.
		(_pools[s.kind] as InstPool).add(Transform3D(Basis.looking_at(s.dir, Vector3.UP if absf(s.dir.y) < 0.98 else Vector3.RIGHT, true), s.p))
	for id: String in _pools:
		(_pools[id] as InstPool).end()
	list = list.filter(func(s: Shot) -> bool: return not s.done)
