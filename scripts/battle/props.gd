class_name Props
extends RefCounted
## Haritalari birbirinden ayiran kucuk yapilar. Hepsi az ucgenli, bir kez kurulur.

static var _cache := {}

const STONE := Color("b9b2a6")
const DARK := Color("8f897f")
const WOOD := Color("8a5a3a")


static func mesh(id: String) -> Mesh:
	if not _cache.has(id):
		var k := MeshKit.new()
		_draw(id, k)
		_cache[id] = k.build(0.2)
	return _cache[id]


static func has(id: String) -> bool:
	return id in ["column", "column_low", "arch", "tent", "grave", "dead_tree", "crystal", "windmill", "log", "stump",
		"cactus", "mushroom", "monolith", "plank", "rail", "campfire", "reed", "statue", "boat"]


static func _draw(id: String, k: MeshKit) -> void:
	var at := MeshKit.at
	match id:
		"column", "column_low":
			var h := 3.0 if id == "column" else 1.2
			k.box(at.call(0, 0.15, 0), Vector3(1.3, 0.3, 1.3), DARK)
			k.cyl(at.call(0, 0.3, 0), 0.48, 0.42, h, STONE, 8)
			if id == "column":
				k.box(at.call(0, 3.4, 0), Vector3(1.2, 0.3, 1.2), STONE.lightened(0.1))
			else:
				k.cyl(at.call(1.3, 0.4, 0.5, Vector3(0, 30, 88)), 0.42, 0.42, 1.5, STONE, 8)
		"arch":
			for s: float in [-1.0, 1.0]:
				k.box(at.call(s * 1.7, 1.5, 0), Vector3(0.9, 3.0, 0.9), STONE)
				k.box(at.call(s * 1.7, 0.15, 0), Vector3(1.2, 0.3, 1.2), DARK)
			k.box(at.call(-0.5, 3.3, 0), Vector3(3.3, 0.7, 1.0), STONE.lightened(0.08))
			k.box(at.call(1.9, 3.2, 0, Vector3(0, 0, -14)), Vector3(1.0, 0.6, 0.9), STONE)
			k.box(at.call(2.9, 0.3, 0.8, Vector3(12, 40, 8)), Vector3(1.0, 0.6, 0.8), DARK)
		"tent":
			var c := Color("c2483d")
			for s: float in [-1.0, 1.0]:
				k.box(at.call(s * 0.72, 0.85, 0, Vector3(0, 0, s * 38)), Vector3(0.1, 2.2, 2.6), c if s < 0 else c.lightened(0.12), 0.02)
			k.box(at.call(0, 1.75, 0), Vector3(0.14, 0.14, 3.0), WOOD, 0.02)
			k.tri(Vector3(-1.2, 0, -1.2), Vector3(1.2, 0, -1.2), Vector3(0, 1.65, -1.2), Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD, Color("7c2d2b"))
			k.tri(Vector3(-1.2, 0, 1.1), Vector3(1.2, 0, 1.1), Vector3(0, 1.65, 1.1), Vector3.BACK, Vector3.BACK, Vector3.BACK, Color("5a2226"))
		"grave":
			k.box(at.call(0, 0.5, 0, Vector3(-6, 0, 4)), Vector3(0.75, 1.0, 0.22), STONE)
			k.cyl(at.call(0, 0.98, 0.1, Vector3(-96, 0, 0)), 0.375, 0.375, 0.21, STONE, 10)
			k.box(at.call(0, 0.06, 0.8), Vector3(0.9, 0.14, 1.5), Color("7a6450"))
		"dead_tree":
			var c := Color("6d5648")
			k.cyl(at.call(0, 0, 0, Vector3(0, 0, 5)), 0.34, 0.18, 2.4, c, 6)
			for a: Array in [[0.2, 1.7, 50, 1.4], [-0.1, 2.1, -40, 1.5], [0.0, 1.3, -62, 1.0], [-0.2, 2.3, 12, 1.2]]:
				k.cyl(at.call(a[0], a[1], 0, Vector3(a[2] * 0.3, 0, -a[2])), 0.13, 0.03, a[3], c.lightened(0.06), 5)
		"crystal":
			for a: Array in [[0, 0, 0, 0, 2.3, 0.45], [0.5, 0.1, 0, -24, 1.5, 0.3], [-0.45, 0.2, 0, 26, 1.3, 0.28], [0.1, -0.45, 22, 0, 1.0, 0.25]]:
				k.lathe(at.call(a[0], 0, a[1], Vector3(a[2], 0, a[3])), [Vector2(a[5] * 0.7, 0), Vector2(a[5], a[4] * 0.6), Vector2(0, a[4])], 5, Color("6fd0f0"), false)
		"windmill":
			k.cyl(at.call(0, 0, 0), 1.7, 1.15, 4.2, Color("efe2c8"), 10)
			k.cyl(at.call(0, 4.2, 0), 1.45, 0.05, 1.5, Color("c2483d"), 10)
			k.box(at.call(0, 0.75, 1.6), Vector3(0.8, 1.5, 0.3), WOOD)
			for i in 4:
				var xf: Transform3D = at.call(0, 4.0, 1.5) * Transform3D(Basis(Vector3.BACK, PI / 2 * i + 0.4), Vector3.ZERO)
				k.box(xf * at.call(0, 1.4, 0), Vector3(0.14, 2.8, 0.1), WOOD, 0.0)
				k.box(xf * at.call(0.36, 1.7, 0), Vector3(0.62, 2.0, 0.05), Color("f7efdc"), 0.0)
			k.ball(at.call(0, 4.0, 1.5), 0.24, WOOD, 6, 4)
		"log":
			k.cyl(at.call(-1.2, 0.35, 0, Vector3(0, 0, -90)), 0.36, 0.33, 2.4, WOOD, 8)
			k.cyl(at.call(-1.0, 0.32, 0.7, Vector3(0, 6, -90)), 0.32, 0.3, 2.2, WOOD.lightened(0.07), 8)
			k.cyl(at.call(-1.1, 0.88, 0.35, Vector3(0, -4, -90)), 0.31, 0.3, 2.2, WOOD.darkened(0.06), 8)
		"stump":
			k.cyl(at.call(0, 0, 0), 0.6, 0.44, 0.55, WOOD, 8)
			k.cyl(at.call(0, 0.55, 0), 0.42, 0.42, 0.03, Color("d9b07a"), 8)
		"cactus":
			var c := Color("5f9a4c")
			k.cyl(at.call(0, 0, 0), 0.34, 0.3, 2.0, c, 7)
			k.ball(at.call(0, 2.0, 0), 0.3, c, 7, 4)
			for s: float in [-1.0, 1.0]:
				k.cyl(at.call(0, 0.9 + 0.2 * s, 0, Vector3(0, 0, -s * 78)), 0.18, 0.18, 0.7, c, 6)
				k.cyl(at.call(s * 0.7, 0.95 + 0.25 * s, 0), 0.19, 0.16, 0.8, c.lightened(0.06), 6)
		"mushroom":
			for a: Array in [[0, 0, 1.0], [0.8, 0.3, 0.6], [-0.5, 0.6, 0.45]]:
				k.cyl(at.call(a[0], 0, a[1]), 0.22 * a[2], 0.17 * a[2], 0.9 * a[2], Color("f3e6cf"), 7)
				k.lathe(at.call(a[0], 0.8 * a[2], a[1]), [Vector2(0.12, 0), Vector2(0.75, 0.05), Vector2(0.62, 0.38), Vector2(0, 0.62)], 9, Color("d4503f"))
				for d in 4:
					k.ball(at.call(a[0] + cos(d * 1.6) * 0.42 * a[2] * 1.0, (0.8 + 0.42) * a[2] + 0.02, a[1] + sin(d * 1.6) * 0.42 * a[2]), 0.1 * a[2], Color("fff3dc"), 5, 3)
		"monolith":
			k.box(at.call(0, 1.4, 0, Vector3(3, 0, 4)), Vector3(1.0, 2.9, 0.65), DARK, 0.16)
			k.box(at.call(0, 1.7, 0.3, Vector3(3, 0, 4)), Vector3(0.16, 1.1, 0.1), Color("ffcf5a"), 0.0)
			k.box(at.call(0, 2.0, 0.3, Vector3(3, 0, 4)), Vector3(0.5, 0.16, 0.1), Color("ffcf5a"), 0.0)
		"plank":
			k.box(at.call(0, 0.1, 0), Vector3(4.5, 0.2, 0.5), Color("a8754a"), 0.05)
		"rail":
			k.cyl(at.call(0, -0.3, 0), 0.13, 0.11, 1.3, WOOD, 6)
			k.ball(at.call(0, 1.02, 0), 0.15, WOOD.lightened(0.1), 6, 4)
		"campfire":
			for i in 7:
				k.ball(at.call(cos(i * 0.9) * 0.7, 0.08, sin(i * 0.9) * 0.7), 0.19, DARK, 5, 3)
			for i in 3:
				k.cyl(at.call(cos(i * 2.1) * 0.4, 0.05, sin(i * 2.1) * 0.4, Vector3(sin(i * 2.1) * -40, 0, cos(i * 2.1) * 40)), 0.1, 0.08, 0.7, WOOD, 5)
			k.lathe(at.call(0, 0.1, 0), [Vector2(0.28, 0), Vector2(0.3, 0.25), Vector2(0, 0.95)], 6, Color("ffa02e"))
		"reed":
			for i in 5:
				k.cyl(at.call(cos(i * 1.3) * 0.25, 0, sin(i * 1.3) * 0.25, Vector3(cos(i) * 8, 0, sin(i) * 8)), 0.04, 0.03, 0.9 + 0.12 * (i % 3), Color("6f9a4a"), 4)
				k.cyl(at.call(cos(i * 1.3) * 0.25, 0.8, sin(i * 1.3) * 0.25), 0.075, 0.07, 0.3, Color("7a4e34"), 5)
		"statue":
			k.box(at.call(0, 0.4, 0), Vector3(1.6, 0.8, 1.6), DARK)
			k.box(at.call(0, 0.9, 0), Vector3(1.2, 0.25, 1.2), STONE)
			k.cyl(at.call(0, 1.0, 0), 0.5, 0.32, 1.5, STONE.lightened(0.05), 8)
			k.ball(at.call(0, 2.8, 0), 0.34, STONE.lightened(0.08), 8, 5)
			k.box(at.call(0, 2.0, 0.42), Vector3(0.16, 1.9, 0.12), STONE.lightened(0.15))
			k.box(at.call(0, 2.45, 0.42), Vector3(0.7, 0.14, 0.14), STONE.lightened(0.15))
		"boat":
			k.box(at.call(0, 0.18, 0), Vector3(0.8, 0.16, 2.3), WOOD)
			for s: float in [-1.0, 1.0]:
				k.box(at.call(s * 0.46, 0.4, 0, Vector3(0, 0, -s * 14)), Vector3(0.12, 0.5, 2.4), WOOD.lightened(0.08))
				k.box(at.call(0, 0.4, s * 1.2, Vector3(s * 14, 0, 0)), Vector3(0.85, 0.5, 0.12), WOOD.lightened(0.08))
			k.box(at.call(0, 0.45, 0.2), Vector3(0.9, 0.08, 0.3), Color("a8754a"))
