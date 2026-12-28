class_name Wall
extends Node3D
## Sur: tek ortak can. Kapi hasar aldikca kirik modele doner.

var b: Battle
var hp := 1.0
var max_hp := 1.0
var broken := false
var _segments: Array[Node3D] = []
var _gate: Node3D
var _gate_bad: Node3D
var _shadow: Node3D
var _shake := 0.0
var _t := 0.0
var _mat: ShaderMaterial


func _ready() -> void:
	max_hp = float(b.level["wall_hp"]) * float(b.mods["wall_hp"])
	hp = max_hp
	_mat = (load("res://models/toon_material.tres") as ShaderMaterial).duplicate()
	for i in 12:
		var s := GameData.model("wall_segment")
		var side := 1.0 if i % 2 else -1.0
		s.position.x = side * (4.0 + (i / 2) * 4.0)
		add_child(s)
		_segments.append(s)
	_gate = GameData.model("gate")
	add_child(_gate)
	_gate_bad = GameData.model("gate_broken")
	_gate_bad.visible = false
	add_child(_gate_bad)
	_shadow = b.world.add_shadow(self)
	for s: Node3D in [_segments[0], _segments[1], _gate, _gate_bad]:
		for m in s.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).material_override = _mat


func hurt(dmg: float, x: float) -> void:
	if broken:
		return
	hp = maxf(hp - dmg, 0.0)
	_shake = 1.0
	b.fx.burst(Vector3(x, 0.8, 0.3), Color("a06a42"), 2, 0.8)
	b.world.shake(0.04 + dmg * 0.006)
	Sfx.play("wall")
	_update()
	if hp <= 0.0:
		if b.offer_revive() or get_tree().paused:
			hp = 1.0   # karar beklenirken ayni karedeki diger vuruslar yikmasin
			return
		fall()


func fall() -> void:
	if not broken:
		hp = 0.0
		Sfx.play("boom", 4.0, 0.6)
		broken = true
		_gate_bad.visible = false
		b.world.shake(0.8)
		_shadow.queue_free()
		b.world.refresh_shadows()
		for i in 6:
			b.fx.puff(Vector3(-6 + i * 2.4, 0.4, 0), 5, 2.0)
		for i in 5:
			b.fx.burst(Vector3(-4 + i * 2, 0.8, 0), Color("a06a42"), 14, 1.6)
		for i in _segments.size():
			var s := _segments[i]
			var tw := create_tween()
			tw.tween_interval((i / 2) * 0.12)
			tw.tween_property(s, "rotation:x", -PI * 0.47, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		b.on_wall_destroyed()


func repair(part: float) -> void:
	hp = minf(hp + max_hp * part, max_hp)
	_shake = 0.6
	b.fx.text(Vector3(0, 2.6, 0), "+%d" % int(max_hp * part), Color("8dff7a"), 52)
	_update()


func _update() -> void:
	var bad := hp < max_hp * 0.5
	_gate.visible = not bad and not broken
	_gate_bad.visible = bad and not broken


func tick(dt: float) -> void:
	_t += dt
	if not broken and hp < max_hp and float(b.mods["wall_regen"]) > 0.0:
		hp = minf(hp + max_hp * float(b.mods["wall_regen"]) * dt, max_hp)
	_shake = maxf(_shake - dt * 4.0, 0.0)
	_mat.set_shader_parameter("flash", _shake * 0.25)
	position.z = sin(_t * 60.0) * 0.05 * _shake
