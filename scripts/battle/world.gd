class_name World
extends Node3D
## Zemin, yol, cevre, isik ve kamera.

const YAW := -0.5
const PITCH := 0.92
const DIST := 34.0
const FOV := 36.0

var b: Battle
var cam: Camera3D
var curves := {}
var _trauma := 0.0
var _focus := Vector3.ZERO
var _t := 0.0


func setup(battle: Battle) -> void:
	b = battle
	_light()
	var noise := _noise()
	var plane := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(150, 150)
	var gm := ShaderMaterial.new()
	gm.shader = load("res://shaders/ground.gdshader")
	gm.set_shader_parameter("noise_tex", noise)
	pm.material = gm
	plane.mesh = pm
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plane)
	var rm := ShaderMaterial.new()
	rm.shader = load("res://shaders/road.gdshader")
	rm.set_shader_parameter("noise_tex", noise)
	var i := 0
	for id: String in b.level["paths"]:
		var pts: Array = b.level["paths"][id]
		curves[id] = _curve(pts)
		_ribbon(_curve(pts + [[0, 0.0], [-0.3, -5], [-2.5, -9.5], [-3.4, -14.8]]), 3.6, 0.02 + i * 0.01, rm)
		i += 1
	_scenery()
	cam = Camera3D.new()
	cam.fov = FOV
	cam.near = 1.0
	cam.far = 120.0
	add_child(cam)


func _light() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 62, 0)
	sun.light_color = Color("fff0d2")
	sun.light_energy = 1.05
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.75
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 62.0
	sun.shadow_bias = 0.06
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("8fc7a0")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b9cdf5")
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _noise() -> Texture2D:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.02
	n.fractal_octaves = 3
	var img := n.get_seamless_image(128, 128)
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
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _place(id: String, x: float, z: float, yaw := 0.0, sc := 1.0) -> void:
	var m := GameData.model(id)
	m.position = Vector3(x, 0, z)
	m.rotation_degrees.y = yaw
	m.scale = Vector3.ONE * sc
	add_child(m)


func _scenery() -> void:
	_place("lantern_tower", -3.5, -15.5, 0, 1.0)
	_place("cottage_1", -9.5, -9.0, 35)
	_place("cottage_2", 5.5, -12.5, -25)
	_place("cottage_1", 1.8, -19.5, -8)
	_place("cottage_2", -11.5, -17.0, 60)
	_place("lamp_post", 1.4, -8.2, -60)
	_place("lamp_post", -4.6, -7.0, 90)
	_place("barrel", -6.6, -7.2, 20)
	_place("barrel", 7.6, -9.4, 120)
	_place("barrel", 2.8, -10.4, 200)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for x: float in [-27.0, -11.0, 6.0, 23.0]:
		_place("cliff", x, -29.0 + rng.randf_range(-1, 1), 0, 1.0)
	_place("cliff", 30, -14, -80)
	_place("cliff", 33, 6, -90)
	_place("cliff", -31, -16, 80)
	# Tekrarlanan bitkiler tek cizim cagrisiyla cizilir.
	var spots := {"tree_round": [], "tree_pine": [], "rock": [], "grass": [], "flower_1": [], "flower_2": []}
	var want := {"tree_round": 34, "tree_pine": 44, "rock": 26, "grass": 260, "flower_1": 45, "flower_2": 45}
	for id: String in want:
		var big := id.begins_with("tree") or id == "rock"
		var tries := 0
		while (spots[id] as Array).size() < want[id] and tries < 4000:
			tries += 1
			var p := Vector3(rng.randf_range(-27, 27), 0, rng.randf_range(-26, 38))
			if big and absf(p.x) < 11.5 and p.z > -21 and p.z < 17:
				continue
			if absf(p.z) < 1.4 or _road_dist(p) < (3.4 if big else 2.1):
				continue
			if not big and p.z < -1 and p.z > -7 and absf(p.x) < 6.5:
				continue
			var s := rng.randf_range(0.8, 1.35)
			(spots[id] as Array).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), p))
	for id: String in spots:
		var arr: Array = spots[id]
		var pool := InstPool.create(self, GameData.model_mesh(id), arr.size(), false, false, not id in ["grass", "flower_1", "flower_2"])
		pool.begin()
		for xf: Transform3D in arr:
			pool.add(xf)
		pool.end()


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
	return Vector3(clampf(p.x * 0.55, -5, 5), 0, clampf(p.z * 0.75 + 0.6, -6.5, 11))


func snap_camera() -> void:
	_focus = _want_focus()
	tick(0.0)


func tick(dt: float) -> void:
	_t += dt
	_focus = _focus.lerp(_want_focus(), 1.0 - exp(-4.0 * dt))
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
