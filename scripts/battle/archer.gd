class_name Archer
extends Node3D
## Surun arkasinda bekleyen koylu okcu.

var b: Battle
var goal := Vector3.ZERO
var _cd := 0.0
var _seek := 0.0
var _target: EnemySystem.Enemy
var _phase := 0.0
var _swing := 0.0
var _model: Node3D


func _ready() -> void:
	_model = GameData.model("archer")
	add_child(_model)
	_model.scale = Vector3.ONE * 0.92
	_cd = randf()


func tick(dt: float) -> void:
	var cfg: Dictionary = GameData.towers["archer"]
	_cd = maxf(_cd - dt, 0.0)
	_swing = maxf(_swing - dt * 5.0, 0.0)
	b.world.blob(position, 0.42)
	var to := goal - position
	if to.length() > 0.1:
		position += to.limit_length(4.0 * dt)
		_phase += dt * 12.0
		_model.position.y = absf(sin(_phase)) * 0.12
		_model.rotation.y = atan2(to.x, to.z)
		return
	_model.position.y = 0.0
	_model.rotation.x = -sin(_swing * PI) * 0.18
	_seek -= dt
	if _seek <= 0.0 or (_target and _target.dead):
		_seek = 0.15
		_target = b.enemies.nearest(position, float(cfg["range"]))
	var t := _target
	if t == null or b.over:
		return
	_model.rotation.y = lerp_angle(_model.rotation.y, atan2(t.pos.x - position.x, t.pos.z - position.z), 1.0 - exp(-10.0 * dt))
	if _cd <= 0.0:
		_cd = float(cfg["interval"]) / float(b.mods["tower_speed"]) * randf_range(0.92, 1.08)
		_swing = 1.0
		Sfx.play("arrow", -7.0, 1.2)
		b.shots.fire(cfg["projectile"], position + Vector3.UP * 1.3, t, float(cfg["damage"]) * float(b.mods["tower_damage"]), 21.0)
