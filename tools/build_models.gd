extends SceneTree
## Yer tutucu modelleri models/ klasorune yazar.
## Kullanim: godot --headless --path . -s tools/build_models.gd
## Dikkat: elle degistirilen models/*.tscn dosyalarinin ustune yazar.
## Sadece bazilarini uretmek icin: ... -s tools/build_models.gd -- coin arrow

const WOOD := Color("9a6440")
const WOOD_D := Color("6d4430")
const WOOD_L := Color("c08a58")
const STONE := Color("a9a7ad")
const STONE_D := Color("85838d")
const BLUE := Color("3f7fd6")
const BLUE_D := Color("2c5aa8")
const SKIN := Color("f2c398")
const CLAY := Color("ea4430")
const CLAY_D := Color("a92a2c")
const CLAY_L := Color("ff7a55")
const CREAM := Color("ffe3b0")
const EYE := Color(1.0, 0.95, 0.45, 0.5)
const GOLD := Color(1.0, 0.76, 0.2, 0.8)
const GOLD_D := Color(0.93, 0.58, 0.12, 0.8)
const ROPE := Color("dcb878")
const DARK := Color("33252a")
const LIGHT := Color(1.0, 0.86, 0.42, 0.5)

var mat: ShaderMaterial
var only: PackedStringArray


func _initialize() -> void:
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/toon.gdshader")
	ResourceSaver.save(mat, "res://models/toon_material.tres")
	mat = load("res://models/toon_material.tres")
	only = OS.get_cmdline_user_args()
	units()
	buildings()
	nature()
	items()
	quit()


func save(id: String, parts: Dictionary, offsets := {}) -> void:
	if not only.is_empty() and not id in only:
		return
	var root := Node3D.new()
	root.name = id.to_pascal_case()
	for k: String in parts:
		var mesh: ArrayMesh = (parts[k] as MeshKit).build()
		mesh.surface_set_material(0, mat)
		var path := "res://models/%s_%s.res" % [id, k.to_lower()]
		ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
		var mi := MeshInstance3D.new()
		mi.name = k
		mi.mesh = load(path)
		mi.position = offsets.get(k, Vector3.ZERO)
		root.add_child(mi)
		mi.owner = root
	var ps := PackedScene.new()
	ps.pack(root)
	ResourceSaver.save(ps, "res://models/%s.tscn" % id)
	root.free()


func eyes(k: MeshKit, y: float, z: float, dx: float, r: float) -> void:
	for s: float in [-1.0, 1.0]:
		k.ball(MeshKit.at(s * dx, y, z, Vector3.ZERO, Vector3(0.8, 1.2, 0.6)), r, DARK, 6, 4)


func units() -> void:
	# Kil er: testi govdeli asker. Ekranda 100+ tane olur, ucgen sayisi dusuk tutulur.
	var e := MeshKit.new()
	for x: float in [-0.17, 0.17]:
		e.box(MeshKit.at(x, 0.1, 0.05), Vector3(0.24, 0.2, 0.34), CLAY_D.darkened(0.25), 0.0)
	e.lathe(MeshKit.at(0, 0.16, 0), [Vector2(0.2, 0), Vector2(0.42, 0.2), Vector2(0.4, 0.44), Vector2(0.2, 0.6)], 9, CLAY)
	e.lathe(MeshKit.at(0, 0.36, 0), [Vector2(0.42, 0), Vector2(0.46, 0.02), Vector2(0.45, 0.13), Vector2(0.38, 0.15)], 9, CREAM)
	e.ball(MeshKit.at(0, 0.93, 0.02), 0.31, CLAY_L, 9, 5)
	for s2: float in [-1.0, 1.0]:
		e.box(MeshKit.at(s2 * 0.12, 0.95, 0.3, Vector3(0, s2 * 14, s2 * 14)), Vector3(0.13, 0.1, 0.06), EYE, 0.0)
		e.box(MeshKit.at(s2 * 0.13, 1.03, 0.31, Vector3(0, s2 * 14, s2 * 20)), Vector3(0.18, 0.06, 0.08), CLAY_D.darkened(0.3), 0.0)
		e.ball(MeshKit.at(s2 * 0.45, 0.56, 0.08), 0.13, CLAY_L, 6, 4)
	# Testi agzi seklinde migfer, iki kulplu.
	e.lathe(MeshKit.at(0, 1.06, 0), [Vector2(0.35, -0.02), Vector2(0.37, 0.05), Vector2(0.28, 0.17), Vector2(0.13, 0.24), Vector2(0.13, 0.32), Vector2(0.2, 0.38), Vector2(0, 0.35)], 9, CLAY_D)
	e.lathe(MeshKit.at(0, 1.06, 0), [Vector2(0.36, 0.03), Vector2(0.385, 0.05), Vector2(0.35, 0.1)], 9, CREAM)
	for s3: float in [-1.0, 1.0]:
		e.box(MeshKit.at(s3 * 0.29, 1.27, 0, Vector3(0, 0, s3 * 35)), Vector3(0.07, 0.24, 0.1), CLAY_D, 0.0)
	e.box(MeshKit.at(0.46, 0.8, 0.22, Vector3(35, 0, 0)), Vector3(0.08, 0.95, 0.08), WOOD_D, 0.0)
	e.lathe(MeshKit.at(0.46, 1.17, 0.48, Vector3(35, 0, 0)), [Vector2(0.13, 0), Vector2(0.0, 0.32)], 4, Color(0.86, 0.88, 0.95, 0.8), false)
	e.lathe(MeshKit.at(-0.48, 0.6, 0.2, Vector3(80, -20, 0)), [Vector2(0.31, 0), Vector2(0.27, 0.06), Vector2(0.1, 0.08), Vector2(0, 0.13)], 8, WOOD)
	save("clay_soldier", {"Body": e})

	# Kil dev: iri kup, iki kulplu.
	var g := MeshKit.new()
	for x: float in [-0.34, 0.34]:
		g.cyl(MeshKit.at(x, 0, 0), 0.27, 0.2, 0.42, CLAY_D.darkened(0.2), 7)
	g.lathe(MeshKit.at(0, 0.34, 0), [Vector2(0.45, 0), Vector2(0.88, 0.5), Vector2(0.82, 1.05), Vector2(0.45, 1.35), Vector2(0.42, 1.45), Vector2(0.58, 1.58), Vector2(0.42, 1.6), Vector2(0.3, 1.45), Vector2(0, 1.4)], 14, CLAY)
	for yb: float in [0.72, 1.02]:
		g.lathe(MeshKit.at(0, yb, 0), [Vector2(0.84, 0), Vector2(0.92, 0.02), Vector2(0.91, 0.1), Vector2(0.84, 0.12)], 14, CREAM)
	for i in 7:
		var a := TAU * i / 7 + 0.4
		g.box(MeshKit.at(sin(a) * 0.9, 0.93, cos(a) * 0.9, Vector3(0, rad_to_deg(a), 45)), Vector3(0.17, 0.17, 0.06), GOLD_D, 0.02)
	for s4: float in [-1.0, 1.0]:
		g.box(MeshKit.at(s4 * 0.22, 1.36, 0.72, Vector3(-25, s4 * 14, s4 * 12)), Vector3(0.26, 0.17, 0.08), EYE, 0.02)
		g.box(MeshKit.at(s4 * 0.23, 1.5, 0.68, Vector3(-25, s4 * 14, s4 * 20)), Vector3(0.38, 0.12, 0.16), CLAY_D.darkened(0.25), 0.03)
		g.ball(MeshKit.at(s4 * 0.95, 1.18, 0), 0.27, CLAY_L, 8, 6)
		g.lathe(MeshKit.at(s4 * 0.97, 1.28, 0, Vector3(0, 0, s4 * -25)), [Vector2(0.14, 0), Vector2(0, 0.4)], 6, CREAM)
		g.cyl(MeshKit.at(s4 * 1.02, 0.6, 0.14), 0.18, 0.14, 0.5, CLAY_L, 8)
		g.ball(MeshKit.at(s4 * 1.04, 0.5, 0.18), 0.28, CLAY_D, 8, 6)
	save("clay_brute", {"Body": g})
	# Kil komutan: devin tacli, pelerinli hali (oyunda buyuk olcekte).
	g.lathe(MeshKit.at(0, 1.56, 0), [Vector2(0.5, 0), Vector2(0.56, 0.02), Vector2(0.58, 0.2), Vector2(0.5, 0.2)], 12, GOLD)
	for i in 6:
		var ca := TAU * i / 6
		g.lathe(MeshKit.at(sin(ca) * 0.54, 1.72, cos(ca) * 0.54), [Vector2(0.13, 0), Vector2(0, 0.36)], 4, GOLD)
		g.ball(MeshKit.at(sin(ca) * 0.57, 1.68, cos(ca) * 0.57), 0.08, EYE if i % 2 else Color(0.4, 0.85, 1.0, 0.5), 6, 4)
	for i in 5:
		var cb := -0.8 + i * 0.4
		g.box(MeshKit.at(sin(cb) * 0.95, 0.85, -cos(cb) * 0.95, Vector3(10, -rad_to_deg(cb), 0)), Vector3(0.44, 1.2, 0.08), Color("5b2a86") if i % 2 else Color("6f37a0"), 0.03)
	save("clay_captain", {"Body": g})

	# Koylu okcu.
	var ar := MeshKit.new()
	for x: float in [-0.11, 0.11]:
		ar.box(MeshKit.at(x, 0.12, 0.02), Vector3(0.16, 0.24, 0.24), WOOD_D, 0.04)
	ar.lathe(MeshKit.at(0, 0.22, 0), [Vector2(0, 0), Vector2(0.27, 0), Vector2(0.24, 0.3), Vector2(0.15, 0.48), Vector2(0, 0.5)], 9, Color("4a9a6a"))
	ar.ball(MeshKit.at(0, 0.87, 0), 0.22, SKIN, 9, 6)
	eyes(ar, 0.87, 0.2, 0.08, 0.035)
	ar.lathe(MeshKit.at(0, 0.9, -0.02, Vector3(-12, 0, 0)), [Vector2(0.24, 0), Vector2(0.26, 0.05), Vector2(0.18, 0.2), Vector2(0, 0.34)], 9, Color("2f7a52"))
	for i in 6:
		var a2 := lerpf(-1.1, 1.1, i / 5.0)
		ar.box(MeshKit.at(-0.2, 0.55 + sin(a2) * 0.36, 0.1 + cos(a2) * 0.26, Vector3(-rad_to_deg(a2), 0, 0)), Vector3(0.05, 0.17, 0.05), WOOD, 0.01)
	ar.box(MeshKit.at(0.12, 0.6, -0.22, Vector3(0, 0, -15)), Vector3(0.16, 0.4, 0.12), WOOD, 0.03)
	save("archer", {"Body": ar})


func buildings() -> void:
	# 4 metrelik ahsap sur parcasi (x boyunca), tas ayakli.
	var w := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 9:
		var x := -2.0 + (i + 0.5) * 4.0 / 9
		var h := 1.35 + rng.randf_range(-0.08, 0.1)
		var c := WOOD.lerp(WOOD_L, rng.randf() * 0.35)
		w.lathe(MeshKit.at(x, 0, 0, Vector3(0, rng.randf() * 60, rng.randf_range(-2, 2))), [Vector2(0.21, 0), Vector2(0.2, h), Vector2(0.03, h + 0.36), Vector2(0, h + 0.36)], 7, c)
	for y: float in [0.5, 1.12]:
		w.box(MeshKit.at(0, y, -0.2), Vector3(4.0, 0.14, 0.12), WOOD_D, 0.03)
		w.box(MeshKit.at(0, y, 0.2), Vector3(4.0, 0.09, 0.08), ROPE, 0.03)
	for i in 6:
		w.box(MeshKit.at(-1.7 + i * 0.68, 0.1, 0.24, Vector3(0, rng.randf() * 40, 0)), Vector3(0.44, 0.3, 0.32) * rng.randf_range(0.75, 1.1), STONE if i % 2 else STONE_D, 0.08)
	save("wall_segment", {"Body": w})

	for broken in 2:
		var g := MeshKit.new()
		for s: float in [-1.0, 1.0]:
			g.cyl(MeshKit.at(s * 1.75, 0, 0), 0.3, 0.26, 2.3, WOOD_D, 9)
			g.cyl(MeshKit.at(s * 1.75, 0, 0), 0.42, 0.36, 0.4, STONE, 9)
			g.cyl(MeshKit.at(s * 1.75, 2.3, 0), 0.34, 0.34, 0.1, STONE_D, 9)
			g.lathe(MeshKit.at(s * 1.75, 2.4, 0), [Vector2(0, 0), Vector2(0.13, 0), Vector2(0.17, 0.15), Vector2(0.12, 0.3), Vector2(0, 0.42)], 8, LIGHT)
			g.lathe(MeshKit.at(s * 1.75, 1.7, 0), [Vector2(0.27, 0), Vector2(0.32, 0.03), Vector2(0.31, 0.18), Vector2(0.27, 0.2)], 9, ROPE)
		for i in 7:
			var x := -1.29 + i * 0.43
			var lean := Vector3.ZERO
			var h := 1.4 - absf(i - 3) * 0.06
			if broken:
				if i == 3:
					continue
				lean = Vector3(rng.randf_range(-22, 14), 0, rng.randf_range(-13, 13))
				h *= rng.randf_range(0.55, 0.95)
			g.box(MeshKit.at(x, 0, 0, lean) * MeshKit.at(0, h * 0.5, 0), Vector3(0.38, h, 0.17), WOOD_L if i % 2 else WOOD, 0.05)
		if not broken:
			g.box(MeshKit.at(0, 0.38, 0.12), Vector3(3.1, 0.18, 0.1), WOOD_D, 0.03)
			g.box(MeshKit.at(0, 1.0, 0.12), Vector3(3.1, 0.18, 0.1), WOOD_D, 0.03)
			g.box(MeshKit.at(0, 0.7, 0.2), Vector3(0.5, 0.5, 0.08), STONE_D, 0.12)
		else:
			g.box(MeshKit.at(-0.8, 0.42, 0.14, Vector3(0, 0, -16)), Vector3(1.5, 0.18, 0.1), WOOD_D, 0.03)
			g.box(MeshKit.at(0.9, 0.08, 0.7, Vector3(0, 40, 0)), Vector3(1.1, 0.12, 0.3), WOOD, 0.04)
		save("gate_broken" if broken else "gate", {"Body": g})

	_towers()

	# Son Fener: koyun ortasindaki buyuk fener kulesi.
	var f := MeshKit.new()
	f.lathe(MeshKit.at(0, 0, 0), [Vector2(2.0, 0), Vector2(1.95, 0.5), Vector2(1.6, 0.6), Vector2(1.15, 4.4), Vector2(0, 4.4)], 12, Color("f1e4cb"))
	f.lathe(MeshKit.at(0, 1.7, 0), [Vector2(1.47, 0), Vector2(1.52, 0.02), Vector2(1.4, 0.78), Vector2(1.36, 0.8)], 12, BLUE)
	f.lathe(MeshKit.at(0, 3.2, 0), [Vector2(1.28, 0), Vector2(1.33, 0.02), Vector2(1.22, 0.7), Vector2(1.17, 0.72)], 12, BLUE)
	f.box(MeshKit.at(0, 0.95, 1.6, Vector3(-6, 0, 0)), Vector3(0.95, 1.7, 0.3), WOOD_D, 0.1)
	f.box(MeshKit.at(0, 0.9, 1.7, Vector3(-6, 0, 0)), Vector3(0.7, 1.4, 0.22), WOOD_L, 0.06)
	f.cyl(MeshKit.at(0, 4.4, 0), 1.35, 1.7, 0.3, WOOD, 12)
	for i in 12:
		var a4 := TAU * i / 12
		f.box(MeshKit.at(sin(a4) * 1.58, 4.95, cos(a4) * 1.58), Vector3(0.1, 0.6, 0.1), WOOD_D, 0.02)
	f.lathe(MeshKit.at(0, 5.2, 0), [Vector2(1.52, 0), Vector2(1.66, 0), Vector2(1.66, 0.1), Vector2(1.52, 0.1)], 12, WOOD_D)
	f.lathe(MeshKit.at(0, 4.7, 0), [Vector2(0.75, 0), Vector2(0.85, 0.6), Vector2(0.75, 1.3), Vector2(0, 1.3)], 10, LIGHT)
	for i in 6:
		var a5 := TAU * i / 6
		f.box(MeshKit.at(sin(a5) * 0.86, 5.35, cos(a5) * 0.86), Vector3(0.1, 1.35, 0.1), DARK, 0.02)
	f.lathe(MeshKit.at(0, 6.0, 0), [Vector2(0, 0), Vector2(1.45, 0), Vector2(1.4, 0.12), Vector2(0.35, 1.05), Vector2(0.12, 1.15), Vector2(0.1, 1.5), Vector2(0, 1.55)], 12, BLUE_D)
	f.ball(MeshKit.at(0, 7.6, 0), 0.16, GOLD, 8, 6)
	for i in 5:
		f.box(MeshKit.at(-1.7 + i * 0.1, 0.35 + (i % 2) * 0.45, 1.3 + i * 0.12 - (i % 2) * 0.2, Vector3(0, i * 25, 0)), Vector3(0.55, 0.45, 0.5), WOOD if i % 2 else WOOD_L, 0.05)
	save("lantern_tower", {"Body": f})

	for v in 2:
		var h := MeshKit.new()
		var roofc: Color = [Color("e09a3e"), Color("4a8fd0")][v]
		h.box(MeshKit.at(0, 0.18, 0), Vector3(3.0, 0.36, 2.6), STONE, 0.08)
		h.box(MeshKit.at(0, 1.0, 0), Vector3(2.7, 1.5, 2.3), Color("f3e2c2"), 0.05)
		for x: float in [-1.33, 0.0, 1.33]:
			for z: float in [-1.14, 1.14]:
				if x == 0.0:
					continue
				h.box(MeshKit.at(x, 1.0, z), Vector3(0.2, 1.6, 0.2), WOOD_D, 0.03)
		h.box(MeshKit.at(0, 1.72, 1.16), Vector3(2.8, 0.16, 0.16), WOOD_D, 0.03)
		h.roof(MeshKit.at(0, 1.7, 0), 3.5, 1.5, 3.0, roofc)
		h.box(MeshKit.at(0, 3.22, 0), Vector3(0.26, 0.2, 3.1), roofc.darkened(0.25), 0.06)
		h.box(MeshKit.at(-0.55, 0.85, 1.18), Vector3(0.7, 1.2, 0.12), WOOD, 0.05)
		h.box(MeshKit.at(0.65, 1.1, 1.18), Vector3(0.62, 0.62, 0.12), WOOD_D, 0.03)
		h.box(MeshKit.at(0.65, 1.1, 1.22), Vector3(0.44, 0.44, 0.1), LIGHT, 0.02)
		h.box(MeshKit.at(0.8, 2.9, -0.5), Vector3(0.5, 1.3, 0.5), STONE_D, 0.06)
		h.box(MeshKit.at(0.8, 3.55, -0.5), Vector3(0.62, 0.16, 0.62), STONE, 0.04)
		save("cottage_%d" % (v + 1), {"Body": h})

	var p := MeshKit.new()
	p.cyl(MeshKit.at(0, 0, 0), 0.08, 0.06, 1.5, WOOD_D, 6)
	p.box(MeshKit.at(0, 1.45, 0.2), Vector3(0.08, 0.08, 0.5), WOOD_D, 0.02)
	p.box(MeshKit.at(0, 1.18, 0.4), Vector3(0.24, 0.32, 0.24), LIGHT, 0.04)
	p.lathe(MeshKit.at(0, 1.34, 0.4), [Vector2(0, 0), Vector2(0.21, 0), Vector2(0, 0.16)], 4, DARK)
	save("lamp_post", {"Body": p})

	var br := MeshKit.new()
	br.lathe(MeshKit.at(0, 0, 0), [Vector2(0, 0), Vector2(0.27, 0), Vector2(0.35, 0.35), Vector2(0.27, 0.72), Vector2(0, 0.7)], 10, WOOD)
	for y: float in [0.14, 0.5]:
		br.lathe(MeshKit.at(0, y, 0), [Vector2(0.3, 0), Vector2(0.36, 0.01), Vector2(0.36, 0.08), Vector2(0.3, 0.09)], 10, STONE_D)
	br.box(MeshKit.at(0.72, 0.28, 0.1, Vector3(0, 20, 0)), Vector3(0.56, 0.56, 0.56), WOOD_L, 0.05)
	save("barrel", {"Body": br})


func nature() -> void:
	for v2 in 2:
		var t := MeshKit.new()
		var g0: Color = [Color("3f9f4d"), Color("e08a3c")][v2]
		t.cyl(MeshKit.at(0, 0, 0), 0.24, 0.14, 1.1, WOOD_D, 6)
		t.ball(MeshKit.at(0, 1.7, 0), 1.0, g0, 9, 6)
		t.ball(MeshKit.at(0.62, 1.42, 0.35), 0.62, g0.darkened(0.12), 7, 5)
		t.ball(MeshKit.at(-0.55, 1.5, 0.35), 0.64, g0.lightened(0.05), 7, 5)
		t.ball(MeshKit.at(0.12, 2.3, 0.05), 0.72, g0.lightened(0.16), 8, 5)
		t.ball(MeshKit.at(0.2, 2.72, 0.1), 0.42, g0.lightened(0.28), 7, 4)
		save(["tree_round", "tree_autumn"][v2], {"Body": t})
	var p := MeshKit.new()
	p.cyl(MeshKit.at(0, 0, 0), 0.18, 0.12, 0.6, WOOD_D, 5)
	for i in 4:
		var pc := Color("2b8457").lerp(Color("6cc46a"), i * 0.24)
		p.lathe(MeshKit.at(0, 0.42 + i * 0.6, 0, Vector3(0, i * 25, 0)), [Vector2(0, 0.1), Vector2(1.08 - i * 0.22, 0), Vector2(0.95 - i * 0.2, 0.16), Vector2(0.1, 1.0)], 8, pc)
	save("tree_pine", {"Body": p})
	var bu := MeshKit.new()
	bu.ball(MeshKit.at(0, 0.28, 0), 0.5, Color("4aa84e"), 7, 4)
	bu.ball(MeshKit.at(0.42, 0.2, 0.12), 0.36, Color("3d9447"), 6, 4)
	bu.ball(MeshKit.at(-0.4, 0.22, 0.08), 0.38, Color("5dbb58"), 6, 4)
	for i in 5:
		bu.box(MeshKit.at(sin(i * 1.9) * 0.45, 0.42 + (i % 2) * 0.15, cos(i * 1.9) * 0.3), Vector3(0.1, 0.1, 0.1), Color("ff7d8e"), 0.0)
	save("bush", {"Body": bu})
	var fe := MeshKit.new()
	for x: float in [-0.95, 0.0, 0.95]:
		fe.box(MeshKit.at(x, 0.38, 0), Vector3(0.14, 0.8, 0.14), WOOD, 0.03)
	for y: float in [0.3, 0.6]:
		fe.box(MeshKit.at(0, y, 0.08, Vector3(0, 0, 2 if y > 0.5 else -2)), Vector3(2.1, 0.11, 0.06), WOOD_L, 0.0)
	save("fence", {"Body": fe})
	var we := MeshKit.new()
	we.lathe(MeshKit.at(0, 0, 0), [Vector2(0.75, 0), Vector2(0.72, 0.62), Vector2(0.52, 0.62), Vector2(0.5, 0.2), Vector2(0, 0.2)], 10, STONE)
	we.cyl(MeshKit.at(0, 0.3, 0), 0.5, 0.5, 0.08, Color("4fb3e8"), 10)
	for x: float in [-0.62, 0.62]:
		we.box(MeshKit.at(x, 1.0, 0), Vector3(0.13, 1.4, 0.13), WOOD_D, 0.02)
	we.cyl(MeshKit.at(-0.62, 1.3, 0, Vector3(0, 0, -90)), 0.07, 0.07, 1.24, WOOD, 6)
	we.roof(MeshKit.at(0, 1.6, 0), 1.7, 0.6, 1.3, Color("d9573f"), 0.1)
	save("well", {"Body": we})
	var hy := MeshKit.new()
	hy.lathe(MeshKit.at(0, 0.5, 0.5, Vector3(90, 0, 0)), [Vector2(0, 0), Vector2(0.5, 0), Vector2(0.5, 1.0), Vector2(0, 1.0)], 10, Color("f0c552"))
	for z2: float in [0.22, 0.7]:
		hy.lathe(MeshKit.at(0, 0.5, 0.5 - z2, Vector3(90, 0, 0)), [Vector2(0.5, 0), Vector2(0.52, 0.02), Vector2(0.52, 0.08), Vector2(0.5, 0.1)], 10, Color("c98f35"))
	save("hay", {"Body": hy})
	var cr := MeshKit.new()
	for row in 4:
		cr.box(MeshKit.at(0, 0.05, row * 0.7 - 1.05), Vector3(3.4, 0.16, 0.42), Color("8a5a3c"), 0.05)
		for i in 7:
			var q0 := Vector3(-1.45 + i * 0.48, 0.12, row * 0.7 - 1.05)
			if row % 2:
				cr.ball(MeshKit.at(q0.x, 0.2, q0.z), 0.17, Color("f08a30"), 6, 4)
				cr.lathe(MeshKit.at(q0.x, 0.3, q0.z), [Vector2(0.1, 0), Vector2(0, 0.24)], 4, Color("58b552"), false)
			else:
				cr.ball(MeshKit.at(q0.x, 0.2, q0.z), 0.2, Color("7fd06a"), 6, 4)
	save("crops", {"Body": cr})
	var fg := MeshKit.new()
	fg.cyl(MeshKit.at(0, 0, 0), 0.07, 0.05, 2.6, WOOD_D, 6)
	fg.ball(MeshKit.at(0, 2.65, 0), 0.1, GOLD, 6, 4)
	fg.box(MeshKit.at(0.5, 2.25, 0, Vector3(0, 0, -4)), Vector3(0.95, 0.55, 0.05), BLUE, 0.0)
	fg.box(MeshKit.at(0.5, 2.25, 0, Vector3(0, 0, 41)), Vector3(0.24, 0.24, 0.08), GOLD, 0.0)
	save("flag", {"Body": fg})
	var r := MeshKit.new()
	r.lathe(MeshKit.at(0, 0, 0, Vector3(0, 0, 6), Vector3(1.2, 1, 0.9)), [Vector2(0.5, -0.1), Vector2(0.55, 0.2), Vector2(0.32, 0.52), Vector2(0, 0.56)], 6, STONE, false)
	r.lathe(MeshKit.at(0.6, 0, 0.25, Vector3(0, 30, 0)), [Vector2(0.27, -0.1), Vector2(0.28, 0.1), Vector2(0.14, 0.27), Vector2(0, 0.28)], 5, STONE_D, false)
	save("rock", {"Body": r})
	var c := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 5:
		var h := rng.randf_range(3.0, 6.5)
		var rad := rng.randf_range(2.6, 3.8)
		c.lathe(MeshKit.at(-7 + i * 3.5, -0.2, rng.randf_range(-1, 1), Vector3(0, rng.randf() * 90, 0)), [Vector2(rad, 0), Vector2(rad * 0.85, h * 0.55), Vector2(rad * 0.7, h), Vector2(0, h)], 7, Color("8f8791").lightened(rng.randf() * 0.08), false)
		c.lathe(MeshKit.at(-7 + i * 3.5, h - 0.25, 0, Vector3(0, 20, 0)), [Vector2(rad * 0.72, 0), Vector2(rad * 0.74, 0.25), Vector2(rad * 0.5, 0.5), Vector2(0, 0.55)], 8, Color("56a955"))
	save("cliff", {"Body": c})
	var g := MeshKit.new()
	for i in 5:
		var a := i * 72.0
		g.lathe(MeshKit.at(0, 0, 0, Vector3(0, a, 0)) * MeshKit.at(0.07, 0, 0, Vector3(0, 0, -20)), [Vector2(0.045, 0), Vector2(0, 0.34)], 3, Color("6cc85a"), false)
	save("grass", {"Body": g})
	for v in 2:
		var fl := MeshKit.new()
		for i in 3:
			var q := Vector3(cos(i * 2.1) * 0.16, 0, sin(i * 2.1) * 0.16)
			fl.box(MeshKit.at(q.x, 0.1, q.z), Vector3(0.03, 0.2, 0.03), Color("3f9d49"), 0.0)
			fl.ball(MeshKit.at(q.x, 0.23, q.z, Vector3.ZERO, Vector3(1, 0.55, 1)), 0.09, [Color("fff3f0"), Color("ffd84d")][v], 6, 4)
		save("flower_%d" % (v + 1), {"Body": fl})


func items() -> void:
	var c := MeshKit.new()
	c.lathe(MeshKit.at(0, 0, 0), [Vector2(0, -0.05), Vector2(0.21, -0.05), Vector2(0.24, 0), Vector2(0.21, 0.05), Vector2(0, 0.05)], 9, GOLD)
	for s: float in [-1.0, 1.0]:
		c.box(MeshKit.at(0, s * 0.055, 0, Vector3(0, 45, 0)), Vector3(0.16, 0.03, 0.16), GOLD_D, 0.0)
	save("coin", {"Body": c})
	var a := MeshKit.new()
	a.box(MeshKit.at(0, 0, 0), Vector3(0.05, 0.05, 0.8), WOOD_L, 0.0)
	a.lathe(MeshKit.at(0, 0, 0.38, Vector3(90, 0, 0)), [Vector2(0.1, 0), Vector2(0, 0.24)], 4, STONE, false)
	a.box(MeshKit.at(0, 0, -0.36), Vector3(0.2, 0.03, 0.2), BLUE, 0.0)
	a.box(MeshKit.at(0, 0, -0.36), Vector3(0.03, 0.2, 0.2), BLUE, 0.0)
	save("arrow", {"Body": a})
	var b := MeshKit.new()
	b.ball(MeshKit.at(0, 0, 0), 0.17, Color(1, 0.96, 0.75, 0.5), 8, 6)
	b.lathe(MeshKit.at(0, 0, -0.05, Vector3(-90, 0, 0)), [Vector2(0.16, 0), Vector2(0, 0.7)], 8, LIGHT)
	var mo := MeshKit.new()
	mo.ball(MeshKit.at(0, 0, 0), 0.2, Color(0.8, 0.98, 1.0, 0.5), 8, 6)
	mo.lathe(MeshKit.at(0, 0, -0.05, Vector3(-90, 0, 0)), [Vector2(0.2, 0), Vector2(0, 0.75)], 8, Color(0.55, 0.55, 1.0, 0.5))
	save("magic_orb", {"Body": mo})
	var la := MeshKit.new()
	la.box(MeshKit.at(0, 0, 0), Vector3(0.06, 0.06, 0.9), Color(1.0, 0.93, 0.6, 0.5), 0.0)
	la.lathe(MeshKit.at(0, 0, 0.42, Vector3(90, 0, 0)), [Vector2(0.12, 0), Vector2(0, 0.3)], 4, Color(1, 1, 0.85, 0.5), false)
	la.box(MeshKit.at(0, 0, -0.4), Vector3(0.24, 0.03, 0.2), Color("ff8a2b"), 0.0)
	la.box(MeshKit.at(0, 0, -0.4), Vector3(0.03, 0.24, 0.2), Color("ff8a2b"), 0.0)
	save("light_arrow", {"Body": la})
	var pf := MeshKit.new()
	pf.ball(MeshKit.at(0, 0, 0), 0.5, Color(0.97, 0.95, 0.9), 7, 5)
	save("puff", {"Body": pf})
	var s2 := MeshKit.new()
	s2.lathe(MeshKit.at(0, -0.1, 0), [Vector2(0, 0), Vector2(0.13, 0.02), Vector2(0.1, 0.16), Vector2(0, 0.2)], 4, Color.WHITE, false)
	save("shard", {"Body": s2})
	var st := MeshKit.new()
	for i in 4:
		for d: float in [0.0, 180.0]:
			st.lathe(MeshKit.at(0, 0, 0, Vector3(0, 0, i * 45 + d)), [Vector2(0.11, 0), Vector2(0, 0.75 if i % 2 == 0 else 0.45)], 4, Color(1, 1, 1, 0.5), false)
	save("spark", {"Body": st})
	var h := MeshKit.new()
	h.cyl(MeshKit.at(0, 0, 0), 0.08, 0.07, 1.0, WOOD_L, 7)
	h.box(MeshKit.at(0, 1.05, 0), Vector3(0.7, 0.36, 0.36), STONE_D, 0.08)
	save("hammer", {"Body": h})
	for id: String in ["up_arrow", "guide_arrow"]:
		var u := MeshKit.new()
		var col := Color(0.55, 1, 0.45, 0.5) if id == "up_arrow" else Color(1, 0.88, 0.25, 0.5)
		var flip := 0.0 if id == "up_arrow" else 180.0
		var base := MeshKit.at(0, 0.5, 0, Vector3(0, 0, flip)) * MeshKit.at(0, -0.5, 0)
		u.box(base * MeshKit.at(0, 0.25, 0), Vector3(0.36, 0.5, 0.2), col, 0.05)
		for s3: float in [-1.0, 1.0]:
			u.box(base * MeshKit.at(s3 * 0.2, 0.64, 0, Vector3(0, 0, -s3 * 45)), Vector3(0.74, 0.3, 0.2), col, 0.05)
		save(id, {"Body": u})


func _bow(t: MeshKit, x: float, k: float, col: Color) -> void:
	t.box(MeshKit.at(x, 0.5, 0.1), Vector3(0.24, 0.2, 1.5) * k, WOOD, 0.05)
	t.box(MeshKit.at(x, 0.62, 0.1), Vector3(0.1, 0.08, 1.4) * k, WOOD_L, 0.02)
	for s: float in [-1.0, 1.0]:
		t.box(MeshKit.at(x + s * 0.34 * k, 0.52, 0.66 * k, Vector3(0, s * 18, 0)), Vector3(0.62, 0.15, 0.17) * k, WOOD_L, 0.05)
		t.box(MeshKit.at(x + s * 0.76 * k, 0.52, 0.44 * k, Vector3(0, s * 48, 0)), Vector3(0.46, 0.12, 0.13) * k, WOOD_L, 0.04)
		t.box(MeshKit.at(x + s * 0.44 * k, 0.55, 0.02, Vector3(0, s * -38, 0)), Vector3(1.05, 0.035, 0.035) * k, ROPE, 0.0)
	t.box(MeshKit.at(x, 0.5, 0.74 * k), Vector3(0.34, 0.28, 0.2) * k, col, 0.06)


func _bricks(b: MeshKit, r0: float, r1: float, y0: float, y1: float, n: int, col: Color) -> void:
	for i in n:
		var a := i * 2.4
		var y := lerpf(y0, y1, fmod(i * 0.37, 1.0))
		var r := lerpf(r0, r1, (y - y0) / (y1 - y0))
		b.box(MeshKit.at(sin(a) * r, y, cos(a) * r, Vector3(0, rad_to_deg(a), 0)), Vector3(0.36, 0.2, 0.12), col.darkened(0.16) if i % 2 else col.lightened(0.15), 0.04)


## Dort seviye, dort ayri siluet: ahsap iskele, tas kule, catili burc, isik kulesi.
func _towers() -> void:
	# 1: ahsap gozcu iskelesi
	var b := MeshKit.new()
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			b.box(MeshKit.at(x * 0.56, 0.75, z * 0.56, Vector3(z * -7, 0, x * 7)), Vector3(0.17, 1.6, 0.17), WOOD_D, 0.04)
	for i in 4:
		var side := Transform3D(Basis(Vector3.UP, i * PI / 2), Vector3.ZERO)
		b.box(side * MeshKit.at(0, 0.7, 0.62, Vector3(0, 0, 38 if i % 2 else -38)), Vector3(1.35, 0.1, 0.08), WOOD_L, 0.02)
		for j in 4:
			b.box(side * MeshKit.at(-0.54 + j * 0.36, 1.82, 0.72), Vector3(0.3, 0.42, 0.08), WOOD_L if (i + j) % 2 else WOOD, 0.03)
	b.box(MeshKit.at(0, 1.56, 0), Vector3(1.6, 0.14, 1.6), WOOD, 0.04)
	b.box(MeshKit.at(0.1, 0.8, 0.86, Vector3(-9, 0, 0)), Vector3(0.05, 1.6, 0.05), WOOD_L, 0.0)
	b.box(MeshKit.at(-0.25, 0.8, 0.86, Vector3(-9, 0, 0)), Vector3(0.05, 1.6, 0.05), WOOD_L, 0.0)
	for i in 5:
		b.box(MeshKit.at(-0.075, 0.2 + i * 0.3, 0.97 - i * 0.048), Vector3(0.36, 0.05, 0.05), WOOD_L, 0.0)
	b.box(MeshKit.at(-0.72, 2.3, -0.72), Vector3(0.07, 1.4, 0.07), WOOD_D, 0.0)
	b.box(MeshKit.at(-0.42, 2.76, -0.72), Vector3(0.56, 0.36, 0.04), BLUE, 0.0)
	var t := MeshKit.new()
	t.cyl(MeshKit.at(0, 0, 0), 0.13, 0.1, 0.5, WOOD_D, 6)
	_bow(t, 0, 0.78, WOOD_D)
	save("arrow_tower_1", {"Base": b, "Head": t}, {"Head": Vector3(0, 1.62, 0)})

	# 2: yuvarlak tas kule, mazgalli
	b = MeshKit.new()
	b.lathe(MeshKit.at(0, 0, 0), [Vector2(1.06, 0), Vector2(1.0, 0.3), Vector2(0.86, 0.36), Vector2(0.76, 2.1), Vector2(0, 2.1)], 12, STONE)
	_bricks(b, 0.86, 0.78, 0.55, 1.85, 11, STONE)
	b.box(MeshKit.at(0, 0.55, 0.86), Vector3(0.46, 0.8, 0.12), WOOD_D, 0.05)
	b.lathe(MeshKit.at(0, 1.98, 0), [Vector2(0.78, 0), Vector2(1.04, 0.2), Vector2(1.04, 0.36), Vector2(0, 0.36)], 12, STONE_D)
	for i in 8:
		var a := TAU * i / 8
		b.box(MeshKit.at(sin(a) * 0.93, 2.5, cos(a) * 0.93, Vector3(0, rad_to_deg(a), 0)), Vector3(0.4, 0.4, 0.2), STONE.lightened(0.1), 0.05)
	b.box(MeshKit.at(0, 1.62, 0.84, Vector3(-5, 0, 0)), Vector3(0.6, 0.86, 0.06), BLUE, 0.02)
	b.ball(MeshKit.at(0, 1.66, 0.88, Vector3.ZERO, Vector3(1, 1, 0.4)), 0.16, GOLD, 8, 5)
	t = MeshKit.new()
	t.cyl(MeshKit.at(0, 0, 0), 0.2, 0.16, 0.5, WOOD_D, 8)
	_bow(t, 0, 1.08, GOLD_D)
	save("arrow_tower_2", {"Base": b, "Head": t}, {"Head": Vector3(0, 2.34, 0)})

	# 3: kare burc, kose kuleleri, mavi sivri cati, cift balista
	b = MeshKit.new()
	b.box(MeshKit.at(0, 0.2, 0), Vector3(2.0, 0.4, 2.0), STONE_D, 0.08)
	b.box(MeshKit.at(0, 1.4, 0), Vector3(1.56, 2.3, 1.56), STONE.lightened(0.06), 0.08)
	b.box(MeshKit.at(0, 2.6, 0), Vector3(2.0, 0.26, 2.0), STONE_D, 0.06)
	b.box(MeshKit.at(0, 0.8, 0.8), Vector3(0.54, 0.9, 0.12), WOOD_D, 0.06)
	b.box(MeshKit.at(0, 1.85, 0.82), Vector3(0.7, 0.95, 0.06), BLUE, 0.02)
	b.ball(MeshKit.at(0, 1.9, 0.86, Vector3.ZERO, Vector3(1, 1, 0.4)), 0.2, GOLD, 8, 5)
	for i in 4:
		var side := Transform3D(Basis(Vector3.UP, i * PI / 2), Vector3.ZERO)
		b.cyl(side * MeshKit.at(0.86, 0.3, 0.86), 0.26, 0.23, 2.5, STONE, 8)
		b.box(side * MeshKit.at(0.8, 3.35, 0.8), Vector3(0.14, 1.4, 0.14), WOOD_D, 0.03)
		b.box(side * MeshKit.at(0, 2.86, 0.92), Vector3(1.4, 0.3, 0.12), STONE.lightened(0.1), 0.04)
		b.box(side * MeshKit.at(0, 1.2, 0.8), Vector3(1.6, 0.1, 0.06), GOLD_D, 0.0)
	b.lathe(MeshKit.at(0, 3.95, 0, Vector3(0, 45, 0)), [Vector2(1.55, 0), Vector2(1.5, 0.1), Vector2(0.85, 0.75), Vector2(0.0, 1.75)], 4, BLUE, false)
	b.ball(MeshKit.at(0, 5.7, 0), 0.15, GOLD, 8, 5)
	t = MeshKit.new()
	t.cyl(MeshKit.at(0, 0, 0), 0.22, 0.2, 0.42, WOOD_D, 8)
	t.box(MeshKit.at(0, 0.36, 0), Vector3(1.0, 0.12, 0.3), WOOD_D, 0.04)
	_bow(t, -0.42, 0.74, GOLD)
	_bow(t, 0.42, 0.74, GOLD)
	save("arrow_tower_3", {"Base": b, "Head": t}, {"Head": Vector3(0, 2.72, 0)})

	# 4: isik kulesi: beyaz tas, altin kusaklar, ustunde donen kristal
	var white := Color("efe6d8")
	b = MeshKit.new()
	b.lathe(MeshKit.at(0, 0, 0), [Vector2(1.3, 0), Vector2(1.26, 0.22), Vector2(1.08, 0.24), Vector2(1.04, 0.5), Vector2(0.84, 0.56), Vector2(0.56, 2.7), Vector2(0.98, 3.2), Vector2(1.0, 3.36), Vector2(0, 3.36)], 12, white)
	for y: float in [0.62, 1.55, 2.6]:
		var r := lerpf(0.84, 0.57, (y - 0.56) / 2.14)
		b.lathe(MeshKit.at(0, y, 0), [Vector2(r, 0), Vector2(r + 0.12, 0.03), Vector2(r + 0.1, 0.16), Vector2(r - 0.04, 0.2)], 12, GOLD)
	for i in 4:
		var side := Transform3D(Basis(Vector3.UP, i * PI / 2), Vector3.ZERO)
		b.box(side * MeshKit.at(0, 0.7, 1.0, Vector3(-20, 0, 0)), Vector3(0.24, 1.3, 0.34), white.darkened(0.08), 0.05)
		b.box(side * MeshKit.at(0, 2.1, 0.68), Vector3(0.22, 0.6, 0.08), Color(0.45, 0.85, 1.0, 0.5), 0.04)
		var horn := side * MeshKit.at(0.66, 3.3, 0.66, Vector3(0, 45, 0))
		b.box(horn * MeshKit.at(0, 0.45, 0.06, Vector3(14, 0, 0)), Vector3(0.18, 0.95, 0.18), GOLD, 0.04)
		b.box(horn * MeshKit.at(0, 1.1, 0.05, Vector3(-28, 0, 0)), Vector3(0.13, 0.55, 0.13), GOLD, 0.03)
	b.lathe(MeshKit.at(0, 3.36, 0), [Vector2(0.6, 0), Vector2(0.5, 0.14), Vector2(0, 0.14)], 10, Color(0.5, 0.9, 1.0, 0.5))
	t = MeshKit.new()
	t.lathe(MeshKit.at(0, -0.1, 0), [Vector2(0, 0), Vector2(0.4, 0.62), Vector2(0, 1.4)], 6, Color(0.45, 0.88, 1.0, 0.5), false)
	for i in 3:
		var a := TAU * i / 3
		t.lathe(MeshKit.at(sin(a) * 0.72, 0.4, cos(a) * 0.72), [Vector2(0, 0), Vector2(0.11, 0.17), Vector2(0, 0.38)], 5, Color(1.0, 0.86, 0.42, 0.5), false)
	save("arrow_tower_4", {"Base": b, "Head": t}, {"Head": Vector3(0, 3.75, 0)})
