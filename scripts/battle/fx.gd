class_name Fx
extends Node3D
## Kisa omurlu efektler: kil parcalari, vurus yildizi, ucusan yazilar.

const MAX_SHARDS := 260

var shards: Array[Dictionary] = []
var sparks: Array[Dictionary] = []
var texts: Array[Dictionary] = []
var puffs: Array[Dictionary] = []
var _puff_pool: InstPool
var _shard_pool: InstPool
var _spark_pool: InstPool


func _ready() -> void:
	_shard_pool = InstPool.create(self, GameData.model_mesh("shard"), MAX_SHARDS, true, false, false)
	_puff_pool = InstPool.create(self, GameData.model_mesh("puff"), 70, true)
	_spark_pool = InstPool.create(self, GameData.model_mesh("spark"), 60, false, false, false)


func prewarm(pos: Vector3) -> void:
	burst(pos - Vector3.UP * 3.0, Color.WHITE, 1)
	spark(pos - Vector3.UP * 3.0)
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
	_shard_pool.begin()
	for e in shards:
		e["l"] -= dt
		var v: Vector3 = e["v"]
		v.y -= 14.0 * dt
		var p: Vector3 = e["p"] + v * dt
		if p.y < 0.08:
			p.y = 0.08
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
