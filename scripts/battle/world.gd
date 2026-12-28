class_name World
extends Node3D
## Zemin, yol, cevre, isik ve kamera.

const YAW := -0.5
const PITCH := 0.92
const DIST := 34.0
const FOV := 36.0
const EXTENT := 76.0
const SOLID := {"lantern_tower": 2.0, "cottage_1": 1.7, "cottage_2": 1.7, "well": 0.9, "hay": 0.7, "barrel": 0.55, "lamp_post": 0.15}
const CENTER := Vector2(0, 8)

var b: Battle
var cam: Camera3D
var _noise_tex: Texture2D
var _bake_vp: SubViewport
var _mask_vp: SubViewport
var _blobs: InstPool
var _glows: InstPool
var _chunks := {}
var _mesh_cache := {}
var _ao: Array[Vector3] = []
var _lamps: Array[Vector4] = []
var _blob_basis := Basis(Vector3.UP, 0.313)
var _tufts: Array[MeshInstance3D] = []
var curves := {}
var solids: Array[Vector3] = []   # x, z, yaricap: kahraman iclerine giremez
var look: Dictionary
var _warns: InstPool
var _trauma := 0.0
var _focus := Vector3.ZERO
var _t := 0.0


func setup(battle: Battle) -> void:
	b = battle
	look = GameData.levels["regions"][b.level["region"]]
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(look["sky"])
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	_noise_tex = _noise()
	_bake_vp = _bake_viewport(2048, Color(look["grass"][1]))
	_mask_vp = _bake_viewport(1024, Color.WHITE)
	var grass := MeshInstance3D.new()
	var gp := PlaneMesh.new()
	gp.size = Vector2.ONE * EXTENT
	grass.mesh = gp
	grass.position = Vector3(CENTER.x, 0, CENTER.y)
	grass.material_override = _shader_mat("bake_grass")
	for k in 4:
		(grass.material_override as ShaderMaterial).set_shader_parameter("c%d" % k, _v3(look["grass"][k]))
	_bake_vp.add_child(grass)
	var rm := _shader_mat("bake_road")
	for k in 3:
		rm.set_shader_parameter("c%d" % k, _v3(look["road"][k]))
	rm.set_shader_parameter("lip", _v3(look["grass"][3]) * 0.68)
	var i := 0
	for id: String in b.level["paths"]:
		var pts: Array = b.level["paths"][id]
		curves[id] = _curve(pts)
		_ribbon(_curve(pts + [[0, 0.0], [-0.3, -5], [-2.5, -9.5], [-3.4, -14.8]]), 3.8, 0.1 + i * 0.05, rm)
		i += 1
	# Koy meydani ve evlere giden patika.
	_ribbon(_curve([[-8.5, -11.6], [-3, -11.8], [3.6, -10.4], [5.4, -12.2]]), 2.6, 0.3, rm)
	_scenery()
	var plane := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * 130.0
	plane.mesh = pm
	var gm := _shader_mat("ground")
	gm.set_shader_parameter("base_tex", _bake_vp.get_texture())
	gm.set_shader_parameter("shadow_tex", _mask_vp.get_texture())
	gm.set_shader_parameter("center", CENTER)
	gm.set_shader_parameter("extent", EXTENT)
	plane.material_override = gm
	add_child(plane)
	_freeze_ground(gm)
	cam = Camera3D.new()
	cam.fov = FOV
	cam.near = 4.0
	cam.far = 90.0
	add_child(cam)
	cam.make_current()
	_blobs = InstPool.create(self, _quad("blob"), 220)
	_glows = InstPool.create(self, _quad("glow"), 90, true)
	_warns = InstPool.create(self, _quad("warn"), 4)


static func _v3(hex: String) -> Vector3:
	var c := Color(hex)
	return Vector3(c.r, c.g, c.b)


func _shader_mat(id: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % id)
	if id in ["ground", "bake_grass", "bake_road"]:
		m.set_shader_parameter("noise_tex", _noise_tex)
	return m


func _quad(shader: String) -> Mesh:
	var q := PlaneMesh.new()
	q.size = Vector2(2, 2)
	q.material = _shader_mat(shader)
	return q


## Tepeden bakan, bir kez cizilen doku. Zemin ve sabit golgeler buraya pisirilir.
func _bake_viewport(px: int, bg: Color) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(px, px)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X if px > 1024 else Viewport.MSAA_2X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = bg
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = EXTENT
	c.position = Vector3(CENTER.x, 30, CENTER.y)
	c.rotation.x = -PI / 2
	c.near = 0.1
	c.far = 60.0
	vp.add_child(c)
	add_child(vp)
	c.make_current()
	return vp


## Zemin bir kez pisince siradan dokuya cevrilir; buyuk cizim yuzeyi bellekten atilir.
func _freeze_ground(gm: ShaderMaterial) -> void:
	for i in 2:
		await RenderingServer.frame_post_draw
	var img := _bake_vp.get_texture().get_image()
	if img == null or img.is_empty():
		return
	img.generate_mipmaps()
	gm.set_shader_parameter("base_tex", ImageTexture.create_from_image(img))
	_bake_vp.queue_free()


## Cok yavas cihazda ot ve cicekler gizlenir.
func set_detail(on: bool) -> void:
	for t in _tufts:
		t.visible = on


## Sonradan kurulan yapinin (kule) golgesini maskeye ekler.
func add_shadow(node: Node3D) -> Node3D:
	var root := Node3D.new()
	var m := _shader_mat("bake_shadow")
	for src: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if not src.is_visible_in_tree():
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = src.mesh
		mi.transform = src.global_transform
		mi.material_override = m
		mi.custom_aabb = AABB(Vector3(-10, -1, -10), Vector3(20, 12, 20))
		root.add_child(mi)
	_mask_vp.add_child(root)
	refresh_shadows()
	return root


func refresh_shadows() -> void:
	_mask_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


## Hareketli birimlerin yumusak golgesi; her karede yeniden eklenir.
func blob(p: Vector3, r: float) -> void:
	_blobs.add(Transform3D(_blob_basis.scaled_local(Vector3(r * 1.35, 1, r)), Vector3(p.x - r * 0.5, 0.04, p.z + r * 0.16)))


## Patron darbesinden once yerde beliren halka.
func warn(p: Vector3, r: float) -> void:
	_warns.add(Transform3D(Basis.from_scale(Vector3(r, 1, r)), p + Vector3.UP * 0.1))


const WARM := Color(1.0, 0.78, 0.35)


func glow(p: Vector3, r: float, col := WARM) -> void:
	var i := _glows.add(Transform3D((cam.basis * Basis(Vector3.RIGHT, PI / 2)).scaled_local(Vector3(r, 1, r)), p))
	if i >= 0:
		_glows.multimesh.set_instance_color(i, col)


func begin_frame() -> void:
	_blobs.begin()
	_glows.begin()
	_warns.begin()
	for l: Vector4 in _lamps:
		glow(Vector3(l.x, l.y, l.z), l.w * (1.0 + 0.06 * sin(_t * 5.0 + l.x * 3.0)))


func _noise() -> Texture2D:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.02
	n.fractal_octaves = 3
	var img := n.get_seamless_image(256, 256)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _curve(pts: Array) -> Curve3D:
	var c := Curve3D.new()
	c.bake_interval = 0.4
	for i in pts.size():
		var p := Vector3(pts[i][0], 0, pts[i][1])
		var prev := Vector3(pts[maxi(i - 1, 0)][0], 0, pts[maxi(i - 1, 0)][1])
		var nxt_i := mini(i + 1, pts.size() - 1)
		var nxt := Vector3(pts[nxt_i][0], 0, pts[nxt_i][1])
		var tan := (nxt - prev).normalized()
		c.add_point(p, -tan * p.distance_to(prev) * 0.33, tan * p.distance_to(nxt) * 0.33)
	return c


func _ribbon(c: Curve3D, width: float, y: float, m: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var l := c.get_baked_length()
	var n := int(l / 0.5)
	for i in n + 1:
		var d := l * i / n
		var p := c.sample_baked(d)
		var dir := (c.sample_baked(minf(d + 0.2, l)) - c.sample_baked(maxf(d - 0.2, 0.0))).normalized()
		var side := Vector3(-dir.z, 0, dir.x) * width * 0.5
		var v := minf(minf(d, l - d) / 1.5, 1.0)
		for s: float in [-1.0, 1.0]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(s * 0.5 + 0.5, v))
			st.add_vertex(p + side * s + Vector3.UP * y)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.sorting_offset = y
	_bake_vp.add_child(mi)


func _place(id: String, x: float, z: float, yaw := 0.0, sc := 1.0, ao := 0.0) -> void:
	_static(id, Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * sc), Vector3(x, 0, z)))
	if ao > 0.0:
		_ao.append(Vector3(x, z, ao))
	if SOLID.has(id):
		solids.append(Vector3(x, z, float(SOLID[id]) * sc))


## Sabit modeli bulundugu bolgenin tek parca mesh'ine ekler (az cizim cagrisi).
func _static(id: String, xf: Transform3D) -> void:
	if not _mesh_cache.has(id):
		_mesh_cache[id] = GameData.model_mesh(id)
	var leafy := id.begins_with("tree") or id in ["grass", "flower_1", "flower_2", "bush"]
	var key := "%d_%d_%s" % [floori(xf.origin.x / 14.0), floori(xf.origin.z / 14.0), "yaprak" if leafy else "kati"]
	if id in ["grass", "flower_1", "flower_2"]:
		key += "_ot"
	if not _chunks.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_chunks[key] = st
	(_chunks[key] as SurfaceTool).append_from(_mesh_cache[id], 0, xf)


func _commit_chunks() -> void:
	var solid: Material = load("res://models/toon_material.tres")
	var leaf := (solid as ShaderMaterial).duplicate() as ShaderMaterial
	leaf.set_shader_parameter("sway", 0.022)
	leaf.set_shader_parameter("tint", _v3(look["leaf"]))
	leaf.set_shader_parameter("cap", float(look["cap"]))
	if float(look["cap"]) > 0.0:
		solid = (solid as ShaderMaterial).duplicate()
		(solid as ShaderMaterial).set_shader_parameter("cap", float(look["cap"]) * 0.85)
	var tuft := leaf.duplicate() as ShaderMaterial
	tuft.set_shader_parameter("sway", 0.16)
	tuft.set_shader_parameter("tint", _v3(look["tuft"]))
	var shadow := _shader_mat("bake_shadow")
	for key: String in _chunks:
		var mesh := (_chunks[key] as SurfaceTool).commit()
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = tuft if key.ends_with("_ot") else (leaf if "yaprak" in key else solid)
		add_child(mi)
		if key.ends_with("_ot"):
			_tufts.append(mi)
		if not key.ends_with("_ot"):
			var sh := MeshInstance3D.new()
			sh.mesh = mesh
			sh.material_override = shadow
			sh.extra_cull_margin = 20.0
			_mask_vp.add_child(sh)
	_chunks.clear()
	var ao := InstPool.create(_bake_vp, _quad("blob"), maxi(_ao.size(), 1))
	ao.sorting_offset = 5.0
	ao.begin()
	for a in _ao:
		ao.add(Transform3D(Basis.from_scale(Vector3(a.z, 1, a.z)), Vector3(a.x, 0.6, a.y)))
	ao.end()


func _scenery() -> void:
	_place("lantern_tower", -3.5, -15.5, 0, 1.0, 3.2)
	_place("cottage_1", -9.5, -9.0, 35, 1.0, 2.9)
	_place("cottage_2", 5.5, -12.5, -25, 1.0, 2.9)
	_place("cottage_1", 2.4, -19.5, -8, 1.0, 2.9)
	_place("cottage_2", -11.5, -17.0, 60, 1.0, 2.9)
	_place("lamp_post", 1.4, -8.2, -60, 1.0, 0.5)
	_place("lamp_post", -4.6, -7.0, 90, 1.0, 0.5)
	_place("barrel", -6.6, -7.2, 20, 1.0, 0.9)
	_place("barrel", 7.9, -9.8, 120, 1.0, 0.9)
	_place("well", 2.6, -11.6, 20, 1.0, 1.4)
	_place("crops", 10.2, -8.6, -12, 1.0, 2.2)
	_place("hay", 8.6, -5.6, 30, 1.0, 0.9)
	_place("hay", 9.8, -5.1, 75, 0.85, 0.8)
	_place("hay", -9.4, -5.2, 10, 1.0, 0.9)
	_place("flag", -1.9, -7.9, 0, 1.0, 0.4)
	_place("flag", 12.6, -1.8, 0, 1.15, 0.4)
	_place("flag", -12.6, -1.8, 0, 1.15, 0.4)
	for f: Array in [[8.0, -7.3, 78], [8.3, -10.4, -100], [10.0, -6.7, -12], [12.1, -7.1, -12], [-12.0, -7.2, 15], [-14.0, -7.8, 15], [-7.4, -12.8, 100]]:
		_place("fence", f[0], f[1], f[2])
	# Isikli noktalar: x, y, z, yaricap.
	_lamps = [Vector4(-3.5, 5.4, -15.5, 3.4), Vector4(-1.75, 2.6, 0, 1.0), Vector4(1.75, 2.6, 0, 1.0), Vector4(1.05, 1.2, -8.0, 0.9), Vector4(-4.2, 1.2, -7.0, 0.9)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for x: float in [-27.0, -11.0, 6.0, 23.0]:
		_place("cliff", x, -27.0 + rng.randf_range(-1, 1), 0, 1.0)
	_place("cliff", 27, -12, -80)
	_place("cliff", 29, 6, -90)
	_place("cliff", 29, 26, -85)
	_place("cliff", -29, -14, 80)
	var want := (look["trees"] as Dictionary).duplicate()
	want.merge({"rock": 22, "bush": 34})
	want.merge(look["tufts"])
	for id: String in want:
		var big := id.begins_with("tree") or id == "rock"
		var left := roundi(float(want[id]) * 1.2)
		for tries in 4000:
			if left == 0:
				break
			var p := Vector3(rng.randf_range(-23, 23), 0, rng.randf_range(-23, 44))
			if big and absf(p.x) < 11.5 and p.z > -21 and p.z < 25:
				continue
			if absf(p.z) < 1.4 or _road_dist(p) < (3.6 if big else 2.3):
				continue
			if not big and p.z < -1 and p.z > -7 and absf(p.x) < 8.5:
				continue
			if id == "bush" and p.z < 0 and p.z > -21 and absf(p.x) < 13:
				continue
			var s := rng.randf_range(0.8, 1.4)
			# Otlar kume halinde dursun.
			var n := 1 if big or id == "bush" else 3
			for k in n:
				var q := p + Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(-0.6, 0.6)) * float(k > 0)
				_static(id, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s * (1.0 - k * 0.15)), q))
			if id == "rock" or big:
				solids.append(Vector3(p.x, p.z, s * (0.8 if id == "rock" else 0.55)))
			if big or id == "bush":
				_ao.append(Vector3(p.x, p.z, s * (1.05 if big else 0.7)))
			left -= 1
	_commit_chunks()
	var area := Hero.BOUNDS.grow(2.0)
	solids = solids.filter(func(q: Vector3) -> bool: return area.has_point(Vector2(q.x, q.y)))


func _road_dist(p: Vector3) -> float:
	var best := INF
	for id: String in curves:
		var c: Curve3D = curves[id]
		best = minf(best, c.get_closest_point(p).distance_to(p))
	return best


## Ekran yonunu (joystick) dunya yonune cevirir.
func screen_dir(v: Vector2) -> Vector3:
	return Vector3(v.x, 0, v.y).rotated(Vector3.UP, YAW)


func shake(amount: float) -> void:
	_trauma = minf(_trauma + amount, 0.8)


func _want_focus() -> Vector3:
	var p := b.hero.position
	# Suru hep kadrajda tutmak icin kamera kahramani tam takip etmez.
	# Kahraman ekranin ortasinin biraz ustunde durur: basparmak onu ortmez.
	var lead := screen_dir(b.hero.move) * 1.7
	return Vector3(clampf(p.x * 0.8 + lead.x, -8.6, 8.6), 0, clampf(p.z * 0.82 + 1.9 + lead.z, -5.5, 20.5))


func snap_camera() -> void:
	_focus = _want_focus()
	begin_frame()
	tick(0.0)


func tick(dt: float) -> void:
	_t += dt
	_blobs.end()
	_glows.end()
	_warns.end()
	_focus = _focus.lerp(_want_focus(), 1.0 - exp(-3.2 * dt))
	var back := Vector3(0, sin(PITCH), cos(PITCH)).rotated(Vector3.UP, YAW)
	_trauma = maxf(_trauma - dt * 1.6, 0.0)
	var k := _trauma * _trauma * 0.9
	var off := Vector3(sin(_t * 71.0), sin(_t * 83.0 + 1.0), 0) * k
	cam.position = _focus + back * DIST
	cam.look_at(_focus)
	cam.translate_object_local(off)
	# Genis ekranlarda (tablet) yatay alan korunur; dar telefonda biraz uzaklas.
	var vs := get_viewport().get_visible_rect().size
	var aspect := vs.x / maxf(vs.y, 1.0)
	cam.fov = FOV * clampf(0.5625 / maxf(aspect, 0.1), 1.0, 1.25)
