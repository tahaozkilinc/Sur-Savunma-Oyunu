class_name Fx
extends Node3D
## Kisa omurlu efektler: kil parcalari, vurus yildizi, ucusan yazilar.

const MAX_SHARDS := 260

var world: World
var shards: Array[Dictionary] = []
var sparks: Array[Dictionary] = []
var texts: Array[Dictionary] = []
var puffs: Array[Dictionary] = []
var _puff_pool: InstPool
var _shard_pool: InstPool
var _spark_pool: InstPool


const WAVES := 10

var _waves: Array[MeshInstance3D] = []
var _wave_t := PackedFloat32Array()
var _wave_len := PackedFloat32Array()
var _wave_i := 0
var beams: Array[Array] = []
var _beam_pool: InstPool


## Genisleyen isik halkasi.
func wave(pos: Vector3, radius: float, col: Color) -> void:
	_wave(Vector3(pos.x, 0.16, pos.z), 0.0, radius, 7.0, col, 0.0, 0.38)


## Kilic yayi; arc 2*PI'den buyukse tam donus.
func slash(pos: Vector3, yaw: float, radius: float, arc: float, col: Color) -> void:
	_wave(pos, yaw, radius, arc, col, 1.0, 0.24)


func _wave(pos: Vector3, yaw: float, radius: float, arc: float, col: Color, is_slash: float, length: float) -> void:
	var m := _waves[_wave_i]
	var sm := m.material_override as ShaderMaterial
	m.position = pos
	m.rotation.y = yaw
	m.scale = Vector3(radius, 1, radius)
	m.visible = true
	sm.set_shader_parameter("tint", col)
	sm.set_shader_parameter("arc", arc)
	sm.set_shader_parameter("slash", is_slash)
	sm.set_shader_parameter("t", 0.02)
	_wave_t[_wave_i] = 0.0
	_wave_len[_wave_i] = length
	_wave_i = (_wave_i + 1) % WAVES


func _tick_waves(dt: float) -> void:
	for i in WAVES:
		if not _waves[i].visible:
			continue
		_wave_t[i] += dt / _wave_len[i]
		if _wave_t[i] >= 1.0:
			_waves[i].visible = false
		else:
			(_waves[i].material_override as ShaderMaterial).set_shader_parameter("t", _wave_t[i])


func _ready() -> void:
	var q := PlaneMesh.new()
	q.size = Vector2(2, 2)
	q.subdivide_width = 7
	q.subdivide_depth = 7   # halka yamaca yatar
	for i in WAVES:
		var m := MeshInstance3D.new()
		m.mesh = q
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/wave.gdshader")
		sm.set_shader_parameter("height_tex", world._h_tex)
		m.material_override = sm
		m.visible = false
		add_child(m)
		_waves.append(m)
	_wave_t.resize(WAVES)
	_wave_len.resize(WAVES)
	var bm := BoxMesh.new()
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.albedo_color = Color(0.75, 0.95, 1.0)
	bm.material = bmat
	_beam_pool = InstPool.create(self, bm, 120)
	_shard_pool = InstPool.create(self, GameData.model_mesh("shard"), MAX_SHARDS, true, false, false)
	_puff_pool = InstPool.create(self, GameData.model_mesh("puff"), 70, true)
	_spark_pool = InstPool.create(self, GameData.model_mesh("spark"), 60, false, false, false)


## Dusmandan dusmana sicrayan simsek.
func beam(a: Vector3, c: Vector3) -> void:
	if beams.size() < 30:
		beams.append([a, c, 0.18])


func _tick_beams(dt: float) -> void:
	_beam_pool.begin()
	for e in beams:
		e[2] -= dt
		var a: Vector3 = e[0]
		var d: Vector3 = e[1] - a
		var l := d.length()
		if l < 0.1:
			continue
		var side := d.cross(Vector3.UP).normalized()
		var from := a
		for i in 4:
			var to := a + d * (i + 1) / 4.0 + (side * randf_range(-0.25, 0.25) if i < 3 else Vector3.ZERO)
			var s := to - from
			_beam_pool.add(Transform3D(Basis.looking_at(s.normalized()).scaled_local(Vector3(0.13, 0.13, s.length())), (from + to) * 0.5))
			from = to
	_beam_pool.end()
	beams = beams.filter(func(e: Array) -> bool: return e[2] > 0.0)


func prewarm(pos: Vector3) -> void:
	burst(pos - Vector3.UP * 3.0, Color.WHITE, 1)
	slash(pos - Vector3.UP * 3.0, 0.0, 1.0, 1.0, Color.WHITE)
	spark(pos - Vector3.UP * 3.0)
	beam(pos - Vector3.UP * 3.0, pos - Vector3.UP * 3.0 + Vector3.RIGHT)
	puff(pos - Vector3.UP * 3.0, 1)


## Cizgi film dumani: buyur, sonra kuculerek kaybolur.
func puff(pos: Vector3, n: int, size := 1.0, col := Color(1, 1, 1)) -> void:
	for i in n:
		if puffs.size() >= 70:
			return
		var a := TAU * (i + randf() * 0.6) / n
		var life := randf_range(0.35, 0.6)
		puffs.append({"p": pos + Vector3(cos(a), 0.2, sin(a)) * 0.2 * size, "v": Vector3(cos(a) * 1.5, randf_range(0.5, 1.3), sin(a) * 1.5) * size,
			"s": randf_range(0.5, 0.95) * size, "l": life, "m": life, "c": col})


func burst(pos: Vector3, col: Color, n: int, power := 1.0) -> void:
	for i in n:
		if shards.size() >= MAX_SHARDS:
			return
		var a := randf() * TAU
		var s := randf_range(1.2, 3.6) * power
		shards.append({
			"g": pos.y - 0.4 + 0.08,
			"p": pos + Vector3(randf_range(-0.2, 0.2), randf_range(0, 0.6), randf_range(-0.2, 0.2)),
			"v": Vector3(cos(a) * s, randf_range(2.5, 5.5) * power, sin(a) * s),
			"r": Vector3(randf() * TAU, randf() * TAU, 0), "w": randf_range(-12, 12),
			"s": randf_range(0.7, 1.7) * sqrt(power), "l": randf_range(0.5, 0.9), "c": col.lightened(randf() * 0.2),
		})


func spark(pos: Vector3, size := 1.0) -> void:
	if sparks.size() < 60:
		sparks.append({"p": pos, "s": size, "l": 0.16, "a": randf() * TAU})


func text(pos: Vector3, s: String, col: Color, size := 40) -> void:
	if texts.size() > 26:
		texts.pop_front()
	texts.append({"p": pos + Vector3(randf_range(-0.25, 0.25), 0, 0), "s": s, "c": col, "z": size, "l": 0.7})


func tick(dt: float) -> void:
	_tick_waves(dt)
	_tick_beams(dt)
	_shard_pool.begin()
	for e in shards:
		e["l"] -= dt
		var v: Vector3 = e["v"]
		v.y -= 14.0 * dt
		var p: Vector3 = e["p"] + v * dt
		if p.y < float(e["g"]):
			p.y = float(e["g"])
			v = Vector3(v.x * 0.5, -v.y * 0.35, v.z * 0.5)
		e["v"] = v
		e["p"] = p
		var r: Vector3 = e["r"]
		r.x += float(e["w"]) * dt
		e["r"] = r
		var k: float = float(e["s"]) * clampf(float(e["l"]) * 4.0, 0.01, 1.0)
		var i := _shard_pool.add(Transform3D(Basis.from_euler(r).scaled(Vector3.ONE * k), p))
		if i >= 0:
			_shard_pool.multimesh.set_instance_color(i, e["c"])
	_shard_pool.end()
	shards = shards.filter(func(e: Dictionary) -> bool: return e["l"] > 0.0)
	_puff_pool.begin()
	for e in puffs:
		e["l"] -= dt
		e["v"] *= 1.0 - 3.0 * dt
		e["p"] += e["v"] * dt
		var q := 1.0 - float(e["l"]) / float(e["m"])
		var ps: float = float(e["s"]) * maxf(sin(clampf(q * 0.85 + 0.15, 0.0, 1.0) * PI), 0.01)
		var pi := _puff_pool.add(Transform3D(Basis.from_scale(Vector3.ONE * ps), e["p"]))
		if pi >= 0:
			_puff_pool.multimesh.set_instance_color(pi, e["c"])
	_puff_pool.end()
	puffs = puffs.filter(func(e: Dictionary) -> bool: return e["l"] > 0.0)
	_spark_pool.begin()
	var face := get_viewport().get_camera_3d().global_basis if get_viewport().get_camera_3d() else Basis.IDENTITY
	for e in sparks:
		e["l"] -= dt
		var t := 1.0 - float(e["l"]) / 0.16
		var k2: float = float(e["s"]) * sin(clampf(t, 0.05, 0.98) * PI) * 1.3
		_spark_pool.add(Transform3D((face * Basis(Vector3.BACK, e["a"])).scaled(Vector3.ONE * maxf(k2, 0.01)), e["p"]))
	_spark_pool.end()
	sparks = sparks.filter(func(e: Dictionary) -> bool: return e["l"] > 0.0)
	for e in texts:
		e["l"] -= dt
		e["p"] += Vector3.UP * dt * 1.8
	texts = texts.filter(func(e: Dictionary) -> bool: return e["l"] > 0.0)
