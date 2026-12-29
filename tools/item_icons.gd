extends SceneTree
## Ekipman resimlerini 3B parcalardan uretir (assets/items): xvfb-run godot --path . -s tools/item_icons.gd

const PX := 192

func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var data := root.get_node("GameData")
	DirAccess.make_dir_recursive_absolute("res://assets/items")
	var vp := SubViewport.new()
	vp.size = Vector2i(PX * 3, PX * 3)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var mi := MeshInstance3D.new()
	mi.material_override = load("res://models/toon_material.tres")
	vp.add_child(mi)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	for h: String in data.heroes["order"]:
		for id: String in data.items["list"]:
			var a: Array = (load("res://models/gear/%s_%s.res" % [h, id]) as Mesh).surface_get_arrays(0)
			var cs: PackedColorArray = a[Mesh.ARRAY_COLOR]
			for i in cs.size():
				if cs[i].g < 0.02 and cs[i].r > 0.1 and cs[i].b > 0.1:
					cs[i] = Color(1.0 * cs[i].r, 0.78 * cs[i].r, 0.3 * cs[i].r, cs[i].a)
			a[Mesh.ARRAY_COLOR] = cs
			var slot: String = data.items["list"][id]["slot"]
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			if slot == "ring":
				# Iki koldaki bilekligin teki yeter.
				var ix := PackedInt32Array()
				var old: PackedInt32Array = a[Mesh.ARRAY_INDEX]
				for i in range(0, old.size(), 3):
					if vs[old[i]].x < 0.0:
						ix.append_array([old[i], old[i + 1], old[i + 2]])
				a[Mesh.ARRAY_INDEX] = ix
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			mi.mesh = m
			# Silah capraz durur; digerleri hafif yandan gorunur.
			var turn := Basis(Vector3.BACK, -PI / 4) if slot == "weapon" else Basis(Vector3.RIGHT, 0.25) * Basis(Vector3.UP, -0.45)
			if id == "windcloak":
				turn = Basis(Vector3.RIGHT, 0.15) * Basis(Vector3.UP, PI + 0.4)
			if slot == "ring":
				turn = Basis(Vector3.RIGHT, 0.55) * Basis(Vector3.UP, 1.0)
			if h == "ranger" and slot == "weapon":
				turn = turn * Basis(Vector3.UP, PI / 2)
			var box := AABB()
			for k: int in a[Mesh.ARRAY_INDEX]:
				var p := turn * vs[k]
				box = AABB(p, Vector3.ZERO) if box.position == Vector3.ZERO and box.size == Vector3.ZERO else box.expand(p)
			mi.transform = Transform3D(turn, -box.get_center())
			cam.size = maxf(box.size.x, box.size.y) * 1.06
			cam.position = Vector3(0, 0, 10)
			for i in 3:
				await process_frame
			var img := vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			img.fix_alpha_edges()
			img.resize(PX, PX, Image.INTERPOLATE_LANCZOS)
			img.save_png("res://assets/items/%s_%s.png" % [h, id])
	quit()
