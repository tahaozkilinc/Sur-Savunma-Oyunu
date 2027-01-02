class_name World
extends Node3D
## Zemin, yol, cevre, isik ve kamera.

const YAW := -0.5
const PITCH := 0.92
const DIST := 34.0
const FOV := 36.0
const EXTENT := 76.0
const GRID := 77             # arazi yuksekligi: 1 m aralikli dugumler
const GX := -38.0
const GZ := -30.0
const SOLID := {"lantern_tower": 2.0, "cottage_1": 1.7, "cottage_2": 1.7, "well": 0.9, "hay": 0.7, "barrel": 0.55, "lamp_post": 0.15,
	"column": 0.6, "column_low": 0.6, "arch": 1.9, "tent": 1.3, "grave": 0.4, "dead_tree": 0.35, "crystal": 0.6, "windmill": 1.7, "log": 0.8, "stump": 0.5,
	"cactus": 0.4, "mushroom": 0.5, "monolith": 0.6, "campfire": 0.6, "statue": 0.9, "rock": 0.8, "crops": 1.3, "flag": 0.15, "boat": 1.0}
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
var lanes: Array = []                # koy ici yollar: [egri, yari genislik]; ustlerine bir sey konmaz
var solids: Array[Vector3] = []   # x, z, yaricap: kahraman iclerine giremez
var look: Dictionary
var scene: Dictionary              # su, tema, koy yerlesimi (data/levels.json "scenes")
var _river: Curve3D
var _warns: InstPool
var _h := PackedFloat32Array()
var _h_tex: Texture2D
var _seed := 21
var _trauma := 0.0
var _focus := Vector3.ZERO
var _t := 0.0


func setup(battle: Battle) -> void:
	b = battle
	look = (GameData.levels["regions"][b.level["region"]] as Dictionary).duplicate()
	look.merge(GameData.levels["looks"].get(b.level["look"], {}), true)
	scene = b.level["scene"]
	_seed = 21 + int(b.level["n"])
	_terrain()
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
	var tone := (int(b.level["n"]) * 3 % 5 - 2) * 0.012   # ayni bolgede bile cimen her bolumde az farkli
	for k in 4:
		(grass.material_override as ShaderMaterial).set_shader_parameter("c%d" % k, _v3(look["grass"][k], tone))
	_bake_vp.add_child(grass)
	var rm := _shader_mat("bake_road")
	for k in 3:
		rm.set_shader_parameter("c%d" % k, _v3(look["road"][k]))
	rm.set_shader_parameter("lip", _v3(look["grass"][3]) * 0.68)
	var core := rm.duplicate() as ShaderMaterial
	core.set_shader_parameter("core", 1.0)
	_water()
	var town: Dictionary = VILLAGES[int(scene["village"])]
	var i := 0
	for id: String in b.level["paths"]:
		_ribbon(_curve((b.level["paths"][id] as Array) + town["main"]), 3.8, 0.1 + i * 0.05, rm, core)
		i += 1
	# Ana yol kulenin kapisina varir, sokak ondan ayrilir, her ev kapisindan bir patika cikar.
	lanes = [[_curve([[0, 4.2]] + town["main"]), 1.9], [_curve(town["street"]), 1.3]]
	_ribbon(lanes[1][0], 2.6, 0.3, rm, core)
	for q: Array in (town["put"] as Array).duplicate():
		if not q[0] in ["cottage_1", "cottage_2", "windmill"]:
			continue
		var door := Vector3(q[1], 0, q[2]) + Vector3(0.0 if q[0] == "windmill" else -0.5, 0, 1.5).rotated(Vector3.UP, deg_to_rad(q[3]))
		var to := door
		var best := INF
		for l: Array in lanes:
			var lc := l[0] as Curve3D   # yolun ucuna degil, icine baglansin
			var c := lc.sample_baked(clampf(lc.get_closest_offset(door), 0.0, lc.get_baked_length() - 1.3))
			if lc == lanes[1][0]:
				c = lc.sample_baked(clampf(lc.get_closest_offset(door), 1.3, lc.get_baked_length() - 1.3))
			if c.distance_to(door) < best:
				best = c.distance_to(door)
				to = c
		var step := door + Vector3(0, 0, 0.9).rotated(Vector3.UP, deg_to_rad(q[3]))
		var path := _curve([[door.x, door.z], [step.x, step.z], [to.x, to.z]])
		lanes.append([path, 0.7])
		_ribbon(path, 1.5, 0.35, rm, core)
	_scenery()
	var plane := MeshInstance3D.new()
	plane.mesh = _ground_mesh()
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
	_glows = InstPool.create(self, _quad("glow"), 120, true)
	_warns = InstPool.create(self, _quad("warn"), 4)


static func _v3(hex: String, tone := 0.0) -> Vector3:
	var c := Color(hex)
	c.h = fposmod(c.h + tone, 1.0)
	return Vector3(c.r, c.g, c.b)


func _shader_mat(id: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % id)
	if id in ["blob", "warn", "bake_shadow"]:
		m.set_shader_parameter("height_tex", _h_tex)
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
	_blobs.add(Transform3D(_blob_basis.scaled_local(Vector3(r * 1.35, 1, r)), Vector3(p.x - r * 0.5, 0.07, p.z + r * 0.16)))


## Patron darbesinden once yerde beliren halka.
func warn(p: Vector3, r: float) -> void:
	_warns.add(Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(p.x, 0.14, p.z)))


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


## Araziyi yolun yuksekliklerinden kurar: yol cevresi yolu izler, uzaklasinca tepeler baslar,
## surun onu ve koy duz kalir, kule alanlari duzlenir.
func _terrain() -> void:
	var sx := PackedFloat32Array()
	var sz := PackedFloat32Array()
	var sy := PackedFloat32Array()
	for id: String in b.level["paths"]:
		var pts: Array = b.level["paths"][id]
		var c := _curve(pts)
		curves[id] = c
		var marks: Array[float] = []
		for p: Array in pts:
			marks.append(c.get_closest_offset(Vector3(p[0], 0, p[1])))
		marks[pts.size() - 1] = c.get_baked_length()
		var k := 0
		var l := c.get_baked_length()
		var n := int(l / 1.4)
		for i in n + 1:
			var d := l * i / n
			while k < pts.size() - 2 and d > marks[k + 1]:
				k += 1
			var t := smoothstep(0.0, 1.0, clampf((d - marks[k]) / maxf(marks[k + 1] - marks[k], 0.1), 0.0, 1.0))
			var q := c.sample_baked(d)
			sx.append(q.x)
			sz.append(q.z)
			sy.append(lerpf(_lift(pts[k]), _lift(pts[k + 1]), t))
	var hill := FastNoiseLite.new()
	hill.seed = _seed
	hill.frequency = 0.04
	hill.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_h.resize(GRID * GRID)
	for iz in GRID:
		var z := GZ + iz
		var free := smoothstep(3.2, 7.0, z)
		if free <= 0.0:
			continue
		for ix in GRID:
			var x := GX + ix
			var sum := 0.0
			var ws := 0.0
			var near := INF
			for i in sx.size():
				var dx := x - sx[i]
				var dz := z - sz[i]
				var d2 := dx * dx + dz * dz
				near = minf(near, d2)
				var w := 1.0 / ((d2 + 4.0) * (d2 + 4.0))   # yollar arasi yumusak gecis
				ws += w
				sum += w * sy[i]
			var wild := smoothstep(3.0, 14.0, sqrt(near)) * (hill.get_noise_2d(x, z) * 0.5 + 0.5) * 3.4 * float(scene["hills"])
			_h[iz * GRID + ix] = (sum / ws + wild) * free
	if scene.has("mound"):
		var md: Array = scene["mound"]
		for iz in GRID:
			for ix in GRID:
				var dm := Vector2(GX + ix - md[0], GZ + iz - md[1]).length()
				_h[iz * GRID + ix] += float(md[3]) * smoothstep(float(md[2]) + 2.0, float(md[2]) - 3.5, dm)
	if scene.has("river"):
		_river = _curve(scene["river"])
	_carve()
	for i in 3:
		_smooth()
	for p: Dictionary in b.level["pads"]:
		if float(p["z"]) > 3.0:
			var flat := height(p["x"], p["z"])
			_flatten(p["x"], p["z"], flat)
	var img := Image.create_empty(GRID, GRID, false, Image.FORMAT_RH)
	for iz in GRID:
		for ix in GRID:
			img.set_pixel(ix, iz, Color(_h[iz * GRID + ix], 0, 0))
	_h_tex = ImageTexture.create_from_image(img)


## Suyun oldugu yer cukurlasir ve duzlesir; yolun gectigi yer yukarida kalir (kopru).
func _carve() -> void:
	if _river == null and not scene.has("lakes"):
		return
	for iz in range(int(3.0 - GZ), GRID):
		for ix in GRID:
			var p := Vector3(GX + ix, 0, GZ + iz)
			var d := water_dist(p)
			if d < 3.0:
				var i := iz * GRID + ix
				_h[i] = lerpf(_h[i], minf(_h[i] * 0.35, 0.8) - 0.55 * smoothstep(0.5, -1.0, d), smoothstep(3.0, 0.0, d) * smoothstep(1.6, 4.0, _road_dist(p)))


## Kiyiya uzaklik; suyun icinde eksi.
func water_dist(p: Vector3) -> float:
	var best := INF
	if _river:
		var q := _river.get_closest_point(p)
		best = Vector2(q.x - p.x, q.z - p.z).length() - float(scene["width"]) * 0.5
	for l: Array in scene.get("lakes", []):
		best = minf(best, Vector2(p.x - l[0], p.z - l[1]).length() - float(l[2]))
	return best


## Nehir ve goller zemin dokusuna pisirilir: oyun sirasinda ek maliyeti yoktur.
func _water() -> void:
	if _river == null and not scene.has("lakes"):
		return
	var m := _shader_mat("bake_road")
	for k in 3:
		m.set_shader_parameter("c%d" % k, _v3(look["water"][k]))
	m.set_shader_parameter("lip", _v3(look["road"][2]))
	m.set_shader_parameter("water", 1.0)
	if _river:
		_ribbon(_river, float(scene["width"]) * 1.25, 0.02, m)
		_bridges()
	for l: Array in scene.get("lakes", []):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var r := float(l[2]) * 1.15
		for i in 48:
			for v: Vector2 in [Vector2.ZERO, Vector2.from_angle(TAU * i / 48), Vector2.from_angle(TAU * (i + 1) / 48)]:
				var w := 1.0 + 0.1 * sin(v.angle() * 3.0 + r) + 0.06 * sin(v.angle() * 5.0)
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(0.5 if v == Vector2.ZERO else 0.0, 1))
				st.add_vertex(Vector3(l[0] + v.x * r * w, 0.03, l[1] + v.y * r * w))
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = m
		_bake_vp.add_child(mi)


## Yolun suyu gectigi yerlere tahta kopru.
func _bridges() -> void:
	for id: String in curves:
		var c: Curve3D = curves[id]
		var d := 0.0
		var k := 0
		while d < c.get_baked_length():
			var p := c.sample_baked(d)
			if water_dist(p) < 0.9:
				var dir := (c.sample_baked(d + 0.3) - c.sample_baked(maxf(d - 0.3, 0.0))).normalized()
				var bs := Basis(Vector3.UP, atan2(dir.x, dir.z))
				_static("plank", Transform3D(bs, p))
				if k % 4 == 0:
					for s: float in [-2.15, 2.15]:
						_static("rail", Transform3D(bs, p + bs.x * s))
				k += 1
			d += 0.56


## Komsu dugumlerin ortalamasi: keskin kirik ve basamak birakmaz.
func _smooth() -> void:
	var o := _h.duplicate()
	for iz in range(1, GRID - 1):
		for ix in range(1, GRID - 1):
			var i := iz * GRID + ix
			_h[i] = o[i] * 0.25 + (o[i - 1] + o[i + 1] + o[i - GRID] + o[i + GRID]) * 0.125 \
				+ (o[i - GRID - 1] + o[i - GRID + 1] + o[i + GRID - 1] + o[i + GRID + 1]) * 0.0625


static func _lift(p: Array) -> float:
	return float(p[2]) * 1.5 if p.size() > 2 else 0.0


func _flatten(x: float, z: float, to: float) -> void:
	for iz in range(int(z - GZ) - 4, int(z - GZ) + 6):
		for ix in range(int(x - GX) - 4, int(x - GX) + 6):
			var d := Vector2(GX + ix - x, GZ + iz - z).length()
			var i := iz * GRID + ix
			_h[i] = lerpf(to, _h[i], smoothstep(1.5, 4.2, d))


## Zeminin o noktadaki yuksekligi.
func height(x: float, z: float) -> float:
	var fx := clampf(x - GX, 0.0, GRID - 1.001)
	var fz := clampf(z - GZ, 0.0, GRID - 1.001)
	var i := int(fz) * GRID + int(fx)
	var u := fx - int(fx)
	var a := _h[i] + (_h[i + 1] - _h[i]) * u
	return a + (_h[i + GRID] + (_h[i + GRID + 1] - _h[i + GRID]) * u - a) * (fz - int(fz))


func _ground_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in GRID:
		for ix in GRID:
			var x := GX + ix
			var z := GZ + iz
			var h := _h[iz * GRID + ix]
			var nx := height(x - 1.0, z) - height(x + 1.0, z)
			var nz := height(x, z - 1.0) - height(x, z + 1.0)
			st.set_normal(Vector3(nx, 2.0, nz).normalized())
			# Kenar dugumleri ufka uzatilir.
			st.add_vertex(Vector3(x * (1.9 if ix % (GRID - 1) == 0 else 1.0), h, z + (-30.0 if iz == 0 else (30.0 if iz == GRID - 1 else 0.0))))
	for iz in GRID - 1:
		for ix in GRID - 1:
			var i := iz * GRID + ix
			for k: int in [i, i + 1, i + GRID, i + 1, i + GRID + 1, i + GRID]:
				st.add_index(k)
	return st.commit()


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


func _ribbon(c: Curve3D, width: float, y: float, m: Material, core: Material = null) -> void:
	if core:
		_ribbon(c, width, 0.3 + y * 0.5, core)
		y *= 0.5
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
	xf.origin.y += height(xf.origin.x, xf.origin.z)
	if not _mesh_cache.has(id):
		_mesh_cache[id] = Props.mesh(id) if Props.has(id) else GameData.model_mesh(id)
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


## Koyun dort yerlesimi. main: kapidan kulenin kapisina yol; put: [model, x, z, yon]; lamps: [x, z, yon].
## Yerler yollara ve birbirine degmez (tools/check_place.gd denetler).
const VILLAGES := [
	{"tower": Vector2(-3.5, -15.5), "main": [[0, 0.0], [-0.3, -5], [-2.2, -9.5], [-3.4, -13.4]], "street": [[-6.6, -10.6], [-2.4, -11.0], [2.8, -10.2]], "lamps": [[1.6, -7.6, -60], [-4.9, -7.0, 90]],
		"put": [["cottage_1", 2.4, -19.5, -8], ["cottage_1", -9.5, -9.0, 35], ["cottage_2", 5.5, -12.5, -25], ["cottage_2", -11.5, -17.0, 60], ["well", 3.2, -15.6, 20], ["crops", 10.2, -8.6, -12], ["hay", 8.6, -5.6, 30], ["hay", -9.4, -5.2, 10], ["barrel", -12.2, -10.6, 20], ["barrel", 8.1, -11.6, 120]]},
	{"tower": Vector2(7.0, -14.0), "main": [[0, 0.0], [-0.3, -5], [1.6, -9], [6.6, -11.9]], "street": [[-5.6, -9.8], [-2, -10.2], [1.8, -9.3]], "lamps": [[3.6, -5.8, -60], [-4.6, -7.0, 90]],
		"put": [["windmill", -5.0, -18.4, 20], ["cottage_2", -8.8, -12.4, 40], ["cottage_1", 0.6, -15.5, 5], ["cottage_1", 11.8, -7.6, -60], ["cottage_2", -13.5, -8.0, 70], ["crops", -13.0, -13.4, 8], ["hay", -10.0, -5.4, 40], ["log", 12.6, -11.4, 30], ["well", 4.8, -7.4, 0], ["barrel", -2.4, -14.0, 0]]},
	{"tower": Vector2(0.5, -17.5), "main": [[0, 0.0], [-0.3, -5], [-1.2, -10], [0.4, -15.4]], "street": [[-6.0, -12.6], [-1, -11.2], [6.0, -12.2]], "lamps": [[2.0, -8.2, -60], [-4.6, -7.0, 90]],
		"put": [["cottage_1", -8.2, -9.8, 50], ["cottage_1", 8.8, -9.6, -50], ["cottage_2", -8.6, -16.8, 30], ["cottage_2", 9.4, -16.6, -30], ["statue", 3.8, -14.8, 0], ["tent", -13.0, -6.0, 70], ["tent", 13.2, -5.6, -70], ["log", 4.6, -7.2, 80], ["barrel", -10.8, -11.6, 10], ["hay", 11.8, -12.8, 10]]},
	{"tower": Vector2(-8.5, -12.5), "main": [[0, 0.0], [-0.3, -5], [-2.8, -9], [-8.1, -10.4]], "street": [[-2.8, -9.2], [1, -10.8], [6.2, -10.4]], "lamps": [[1.6, -7.6, -60], [-5.2, -6.4, 90]],
		"put": [["cottage_2", -3.4, -18.6, 12], ["cottage_2", 1.6, -14.4, 0], ["cottage_1", 7.6, -13.4, -20], ["cottage_1", 12.8, -9.6, -55], ["crops", 7.8, -7.0, 4], ["crops", 12.6, -5.2, 4], ["hay", 4.4, -7.4, 0], ["well", -5.7, -14.2, 0], ["barrel", -11.6, -6.6, 0], ["log", -13.0, -9.6, 60]]},
]

## Harita temalari: yol boyunca bos yerlere serpilen yapilar [model, adet, kume].
const THEMES := {
	"farm": [["crops", 7, 2], ["hay", 9, 2], ["windmill", 2, 1], ["cottage_1", 2, 1], ["log", 3, 1]],
	"harbor": [["reed", 40, 3], ["boat", 5, 1], ["cottage_2", 2, 1], ["log", 5, 1], ["barrel", 6, 2]],
	"ruins": [["column", 16, 2], ["column_low", 12, 2], ["arch", 4, 1], ["statue", 3, 1]],
	"quarry": [["rock", 34, 3], ["crystal", 12, 2], ["log", 6, 1], ["barrel", 5, 2]],
	"camp": [["tent", 13, 2], ["campfire", 5, 1], ["barrel", 8, 2], ["log", 6, 1], ["flag", 6, 1]],
	"cactus": [["cactus", 34, 2], ["rock", 18, 2], ["dead_tree", 8, 1], ["column_low", 4, 1]],
	"wood": [["stump", 18, 2], ["log", 13, 1], ["mushroom", 8, 1], ["tent", 2, 1]],
	"graves": [["grave", 34, 4], ["dead_tree", 16, 1], ["column_low", 5, 1], ["arch", 2, 1]],
	"stones": [["monolith", 24, 3], ["campfire", 4, 1], ["statue", 2, 1], ["stump", 6, 1]],
	"tower": [["column_low", 8, 2], ["barrel", 6, 2], ["tent", 4, 1], ["log", 5, 1], ["hay", 5, 2]],
	"shore": [["reed", 30, 3], ["boat", 7, 1], ["cottage_1", 2, 1], ["barrel", 7, 2], ["log", 6, 1]],
	"mushroom": [["mushroom", 28, 2], ["stump", 12, 1], ["crystal", 5, 1], ["reed", 8, 2]],
}


func _scenery() -> void:
	var town: Dictionary = VILLAGES[int(scene["village"])]
	var tw: Vector2 = town["tower"]
	_place("lantern_tower", tw.x, tw.y, 0, 1.0, 3.2)
	for q: Array in town["put"]:
		_place(q[0], q[1], q[2], q[3], 1.0, float(SOLID.get(q[0], 0.7)) * 1.5)
	_place("flag", -3.6, -5.2, 0, 1.0, 0.4)
	_place("flag", 12.6, -1.8, 0, 1.15, 0.4)
	_place("flag", -12.6, -1.8, 0, 1.15, 0.4)
	# Isikli noktalar: x, y, z, yaricap.
	_lamps = [Vector4(tw.x, 5.4, tw.y, 3.4), Vector4(-1.75, 2.6, 0, 1.0), Vector4(1.75, 2.6, 0, 1.0)]
	for q: Array in town["lamps"]:
		_place("lamp_post", q[0], q[1], q[2], 1.0, 0.5)
		var arm := Vector3(0, 0, 0.4).rotated(Vector3.UP, deg_to_rad(q[2]))
		_lamps.append(Vector4(q[0] + arm.x, 1.2, q[1] + arm.z, 0.9))
	_theme()
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	for x: float in [-27.0, -11.0, 6.0, 23.0]:
		_place("cliff", x, -27.0 + rng.randf_range(-1, 1), 0, 1.0)
	if not scene["theme"] == "shore":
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
			if water_dist(p) < (1.4 if big else 0.4) or not _free(p, 1.6 if big else 0.6):
				continue
			if absf(p.z) < (2.6 if big else 1.4) or _road_dist(p) < (3.6 if big else 2.3) or _lane_gap(p) < (1.7 if big else 0.7):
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


## Temanin yapilari: yoldan, sudan, kule yerlerinden ve birbirinden uzakta.
func _theme() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed * 7
	if scene.has("mound"):
		_place("lantern_tower", scene["mound"][0], scene["mound"][1], 30, 0.6, 2.0)
		_lamps.append(Vector4(scene["mound"][0], height(scene["mound"][0], scene["mound"][1]) + 3.3, scene["mound"][1], 2.2))
	for t: Array in THEMES[scene["theme"]]:
		var id: String = t[0]
		var r := float(SOLID.get(id, 0.5))
		var left := int(t[1])
		for tries in 900:
			if left <= 0:
				break
			var p := Vector3(rng.randf_range(-21, 21), 0, rng.randf_range(5, 40))
			for k in mini(int(t[2]), left):
				var q := p + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * (r + 1.0) * 1.7 * float(k > 0)
				var wet := water_dist(q)
				if id in ["reed", "boat"]:
					if absf(wet + (0.3 if id == "reed" else 0.2)) > 0.9 or _road_dist(q) < 3.0:
						continue
				elif wet < r + 0.6 or _road_dist(q) < r + 2.6:
					continue
				if id in ["windmill", "cottage_1", "cottage_2", "arch", "tent"] and (minf(_road_dist(q + Vector3(0, 0, -4)), _road_dist(q + Vector3(0, 0, -8))) < 4.5 or q.z > 34.0 or q.z < 11.0):
					continue   # yuksek yapi arkasindaki yolu ve suru kapatmasin
				if not id in ["reed", "boat", "rock"] and _slope(q, r) > 0.45 + r * 0.2:
					continue   # yamacta yarisi gomulu, yarisi havada durmasin
				if absf(q.x) > 22.0 or not _free(q, r + 0.3):
					continue
				var yaw := rng.randf() * 360.0 if not id in ["windmill", "statue"] else rng.randf_range(-30, 30)
				if id in ["cottage_1", "cottage_2", "tent"]:
					var to := _road_near(q) - q
					yaw = rad_to_deg(atan2(to.x, to.z))   # kapi yola baksin
				_place(id, q.x, q.z, yaw, rng.randf_range(0.85, 1.2), r * 1.4)
				if id == "campfire":
					_lamps.append(Vector4(q.x, height(q.x, q.z) + 0.7, q.z, 1.8))
				left -= 1


## Kule yerleri ve kati cisimler buradan uzak mi?
func _free(p: Vector3, r: float) -> bool:
	for d: Dictionary in b.level["pads"]:
		if Vector2(p.x - float(d["x"]), p.z - float(d["z"])).length() < r + 2.2:
			return false
	for s: Vector3 in solids:
		if Vector2(p.x - s.x, p.z - s.y).length() < r + s.z + 0.3:
			return false
	return true


func _road_dist(p: Vector3) -> float:
	return _road_near(p).distance_to(p)


func _road_near(p: Vector3) -> Vector3:
	var best := Vector3(0, 0, INF)
	for id: String in curves:
		var q := (curves[id] as Curve3D).get_closest_point(p)
		if q.distance_squared_to(p) < best.distance_squared_to(p):
			best = q
	return best


## Koy ici yolun kenarina uzaklik; yolun ustunde eksi.
func _lane_gap(p: Vector3) -> float:
	var best := INF
	if p.z < 6.0:
		for l: Array in lanes:
			best = minf(best, (l[0] as Curve3D).get_closest_point(p).distance_to(p) - float(l[1]))
	return best


## Cismin altindaki en yuksek ve en alcak nokta arasindaki fark.
func _slope(p: Vector3, r: float) -> float:
	var lo := INF
	var hi := -INF
	for k in 8:
		var v := Vector2.from_angle(k * PI / 4) * r
		var h := height(p.x + v.x, p.z + v.y)
		lo = minf(lo, h)
		hi = maxf(hi, h)
	return hi - lo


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
	return Vector3(clampf(p.x - clampf(p.x * 0.2, -2.0, 2.0) + lead.x, -18.0, 18.0), height(p.x, p.z) * 0.8,
		clampf(p.z - clampf(p.z * 0.18, -1.5, 3.4) + 1.9 + lead.z, -14.0, 34.5))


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
