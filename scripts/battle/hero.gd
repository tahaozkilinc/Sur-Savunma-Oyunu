class_name Hero
extends Node3D
## Oyuncunun parmagiyla gezdirdigi Fener Bekcisi. Saldiri otomatiktir.

const BOUNDS := Rect2(-10.5, -9.5, 21, 26)
const HOME := Vector3(0, 0, -3.6)

var b: Battle
var cfg: Dictionary
var move := Vector2.ZERO     # -1..1, ekran yonu
var hp := 100.0
var max_hp := 100.0
var alive := true
var falls := 0
var respawn := 0.0
var traveled := 0.0
var _cd := 0.0
var _safe := 0.0
var _phase := 0.0
var _swing := 0.0
var _flash := 0.0
var _vel := Vector3.ZERO
var _yaw := 0.0
var _dust := 0.0
var _model: Node3D
var _staff: Node3D
var _legs: Array[Node3D] = []
var _mat: ShaderMaterial
var _ring: MeshInstance3D


func _ready() -> void:
	cfg = GameData.hero
	max_hp = float(cfg["hp"])
	hp = max_hp
	position = HOME
	_model = GameData.model("hero")
	add_child(_model)
	_model.scale = Vector3.ONE * 1.12
	_staff = _model.get_node_or_null("Staff")
	for n: String in ["LegL", "LegR"]:
		if _model.has_node(n):
			_legs.append(_model.get_node(n))
	_mat = (load("res://models/toon_material.tres") as ShaderMaterial).duplicate()
	for m in _model.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_override = _mat
	# Menzil halkasi.
	_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	var r := float(cfg["range"])
	tm.inner_radius = r - 0.05
	tm.outer_radius = r + 0.05
	tm.rings = 56
	tm.ring_segments = 4
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = Color(1, 0.93, 0.6, 0.35)
	tm.material = sm
	_ring.mesh = tm
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.scale.y = 0.2
	_ring.position.y = 0.08
	add_child(_ring)


func hurt(dmg: float) -> void:
	if not alive:
		return
	hp -= dmg
	_safe = 0.0
	_flash = 1.0
	b.world.shake(0.12)
	b.hud.hurt_flash()
	b.fx.text(position + Vector3.UP * 2.3, "-%d" % int(dmg), Color("ff6a5a"), 46)
	if hp <= 0.0:
		hp = 0.0
		alive = false
		falls += 1
		respawn = float(cfg["respawn_time"])
		b.fx.burst(position + Vector3.UP * 0.6, Color("5b97e8"), 16, 1.2)
		b.world.shake(0.4)
		b.fx.puff(position + Vector3.UP * 0.5, 6, 1.3)
		visible = false


func tick(dt: float) -> void:
	_cd = maxf(_cd - dt, 0.0)
	_flash = maxf(_flash - dt * 6.0, 0.0)
	_mat.set_shader_parameter("flash", _flash * 0.7)
	if not alive:
		respawn -= dt
		if respawn <= 0.0 and not b.over:
			alive = true
			visible = true
			hp = max_hp
			position = HOME
			_vel = Vector3.ZERO
			b.fx.spark(HOME + Vector3.UP, 3.0)
		return
	_safe += dt
	if _safe > float(cfg["regen_delay"]):
		hp = minf(hp + float(cfg["regen_per_sec"]) * dt, max_hp)
	var want := Vector3.ZERO
	if not (b.over and b.wall.broken):
		want = b.world.screen_dir(move) * float(cfg["speed"])
	_vel = _vel.lerp(want, 1.0 - exp(-16.0 * dt))
	traveled += _vel.length() * dt
	position.x = clampf(position.x + _vel.x * dt, BOUNDS.position.x, BOUNDS.end.x)
	position.z = clampf(position.z + _vel.z * dt, BOUNDS.position.y, BOUNDS.end.y)
	# Surun ustunden otomatik ziplama: oyuncu kapi aramak zorunda kalmaz.
	var near := clampf(1.0 - absf(position.z) / 1.5, 0.0, 1.0)
	position.y = 0.0 if b.wall.broken else smoothstep(0.0, 1.0, near) * 2.0
	_attack()
	_animate(dt)
	b.world.blob(position, 0.62)
	b.world.glow(_staff.global_position + _staff.global_basis * Vector3(0, 0.7, 0.28) if _staff else position + Vector3.UP, 0.95 + _swing * 0.7)
	_dust += _dust_rate(dt)
	if _dust > 1.0:
		_dust = 0.0
		b.fx.puff(position + Vector3.UP * 0.1, 1, 0.5, Color("f0dfc0"))


func _dust_rate(dt: float) -> float:
	return dt * _vel.length() * 1.1 if position.y < 0.05 else 0.0


func _attack() -> void:
	if b.over:
		return
	var t := b.enemies.nearest(position, float(cfg["range"]))
	if t == null:
		return
	if _vel.length() < 1.0:
		_yaw = atan2(t.pos.x - position.x, t.pos.z - position.z)
	if _cd <= 0.0:
		_cd = float(cfg["attack_interval"])
		_swing = 1.0
		b.shots.fire("light_bolt", position + Vector3.UP * 1.6, t, float(cfg["damage"]), 19.0)


func _animate(dt: float) -> void:
	var sp := _vel.length()
	if sp > 1.0:
		_yaw = atan2(_vel.x, _vel.z)
	_model.rotation.y = lerp_angle(_model.rotation.y, _yaw, 1.0 - exp(-14.0 * dt))
	_phase += dt * sp * 2.4
	var amt := clampf(sp / 4.0, 0.0, 1.0)
	_model.position.y = absf(sin(_phase)) * 0.14 * amt
	_model.rotation.z = sin(_phase) * 0.06 * amt
	_model.rotation.x = 0.1 * amt
	for i in _legs.size():
		_legs[i].rotation.x = sin(_phase + i * PI) * 0.8 * amt
	_swing = maxf(_swing - dt * 5.0, 0.0)
	if _staff:
		_staff.rotation.x = sin(_swing * PI) * 0.7
