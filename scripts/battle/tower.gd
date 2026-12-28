class_name Tower
extends Node3D
## Ok kulesi. Seviye degerleri towers.json icinden gelir.

var b: Battle
var type := "arrow_tower"
var level := 0
var cfg: Dictionary
var _cd := 0.0
var _seek := 0.0
var _target: EnemySystem.Enemy
var _kick := 0.0
var _pop := 0.0
var _model: Node3D
var _shadow: Node3D
var _head: Node3D
var _head_z := 0.0


func set_level(lv: int) -> void:
	level = lv
	cfg = GameData.towers[type]["levels"][lv - 1]
	if _model:
		_model.queue_free()
	_model = GameData.model(cfg["model"])
	add_child(_model)
	_head = _model.get_node_or_null("Head")
	_pop = 1.0
	if _shadow:
		_shadow.queue_free()
	_shadow = b.world.add_shadow(_model)


func tick(dt: float) -> void:
	_cd = maxf(_cd - dt, 0.0)
	_kick = maxf(_kick - dt * 5.0, 0.0)
	if _pop > 0.0:
		_pop = maxf(_pop - dt * 2.4, 0.0)
		var s := 1.0 + sin(_pop * PI * 3.0) * _pop * 0.3
		_model.scale = Vector3(s, 2.0 - s, s)
	_seek -= dt
	if _seek <= 0.0 or (_target and _target.dead):
		_seek = 0.15
		_target = b.enemies.nearest(position, float(cfg["range"]), true)
	var t := _target
	if level == 4:
		b.world.glow(position + Vector3.UP * 4.3, 1.5 + sin(b.time * 3.0) * 0.15, Color(0.35, 0.75, 1.0))
		if _head:
			_head.rotation.y += dt * 1.5
			_head.position.y = 3.75 + sin(b.time * 2.0) * 0.12
	if t == null or b.over:
		return
	var muzzle := position + Vector3.UP * 2.6
	var a := atan2(t.pos.x - position.x, t.pos.z - position.z)
	if level == 4:
		muzzle = position + Vector3.UP * 4.3
	elif _head:
		_head.rotation.y = lerp_angle(_head.rotation.y, a, 1.0 - exp(-12.0 * dt))
		var f := Vector3(sin(_head.rotation.y), 0, cos(_head.rotation.y))
		var base := _head.position
		base.x = -f.x * _kick * 0.25
		base.z = -f.z * _kick * 0.25
		_head.position = base
		muzzle = _head.global_position + Vector3.UP * 0.5 + f * 0.7
	if _cd <= 0.0:
		_cd = float(cfg["interval"]) / float(b.mods["tower_speed"])
		_kick = 1.0
		var n := int(cfg["shots"])
		var list := b.enemies.nearest_many(t.pos, 3.0, n)
		if list.is_empty():
			list.append(t)
		for i in n:
			b.shots.fire(cfg["projectile"], muzzle, list[i % list.size()], float(cfg["damage"]) * float(b.mods["tower_damage"]), 26.0 - i * 3.0, float(cfg["splash"]))
