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
var _fed := 0.0           # altin geldikce hafifce ziplar
var frozen := 0.0        # patron dondurmasi (sn)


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


func feed() -> void:
	if _fed <= 0.0:
		_fed = 1.0


func tick(dt: float) -> void:
	if _fed > 0.0 and _pop <= 0.0:
		_fed = maxf(_fed - dt * 7.0, 0.0)
		var q := 1.0 + 0.07 * sin(_fed * PI)
		_model.scale = Vector3(q, 2.0 - q, q)
	if frozen > 0.0:
		frozen -= dt
		b.world.glow(position + Vector3.UP * 2.6, 2.4, Color(0.4, 0.8, 1.0))
		return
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
	if type == "frost_tower":
		b.world.glow(_head.global_position + Vector3.UP * 0.9, 1.3 + sin(b.time * 3.0) * 0.12, Color(0.35, 0.75, 1.0))
		_head.rotation.y += dt * 0.7
	elif level == 4:
		b.world.glow(_head.global_position + Vector3.UP * 0.4, 1.4, Color(1.0, 0.7, 0.3))
	if t == null or b.over:
		return
	var muzzle := _head.global_position + Vector3.UP * 1.1
	var side := Vector3.ZERO
	if type != "frost_tower":
		_head.rotation.y = lerp_angle(_head.rotation.y, atan2(t.pos.x - position.x, t.pos.z - position.z), 1.0 - exp(-12.0 * dt))
		var f := Vector3(sin(_head.rotation.y), 0, cos(_head.rotation.y))
		side = Vector3(f.z, 0, -f.x)
		_head.position.x = -f.x * _kick * 0.2
		_head.position.z = -f.z * _kick * 0.2
		muzzle = _head.global_position + Vector3.UP * (0.6 if type == "arrow_tower" else 1.0) + f * 0.75
	if _cd <= 0.0:
		_cd = float(cfg["interval"]) / float(b.mods["tower_speed"])
		_kick = 1.0
		Sfx.play({"arrow_tower": "arrow", "bomb_tower": "cannon", "frost_tower": "frost"}[type], -4.0)
		var n := int(cfg["shots"])
		var list := b.enemies.nearest_many(t.pos, 3.0, n)
		if list.is_empty():
			list.append(t)
		var dmg := float(cfg["damage"]) * float(b.mods["tower_damage"])
		for i in n:
			var from := muzzle + side * (0.4 * (i * 2 - 1) if n > 1 else 0.0)
			b.shots.fire(cfg_kind(), from, list[i % list.size()], dmg, 13.0 if type == "bomb_tower" else 25.0 - i * 2.0, float(cfg.get("splash", 0.0)), false, false, float(cfg.get("slow", 0.0)))
		if type == "bomb_tower":
			b.fx.puff(muzzle, 2, 0.8)


func cfg_kind() -> String:
	return "light_arrow" if type == "arrow_tower" and level == 4 else GameData.towers[type]["projectile"]
