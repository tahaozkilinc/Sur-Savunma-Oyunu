extends SceneTree
## build/units/*.glb (art/units.py ciktisi) -> models/*.tscn
## Kullanim: godot --headless --path . -s tools/import_units.gd

func _initialize() -> void:
	var mat: ShaderMaterial = load("res://models/toon_material.tres")
	for f in DirAccess.get_files_at("res://build/units"):
		if not f.ends_with(".glb"):
			continue
		var id := f.get_basename()
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		if doc.append_from_file("res://build/units/" + f, st) != OK:
			push_error("okunamadi: " + f)
			continue
		var src := doc.generate_scene(st)
		var im: Node3D = src.find_child("Body*", true, false)
		var a: Array = im.mesh.get_surface_arrays(0) if im is ImporterMeshInstance3D else (im as MeshInstance3D).mesh.surface_get_arrays(0)
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		for k: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
			arr[k] = a[k]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		mesh.surface_set_material(0, mat)
		var path := "res://models/%s_body.res" % id
		ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
		# Kalabalik icin hafif kopya: patronlar tek olduklari icin tam modelle cizilir.
		var full := (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
		if not id.begins_with("boss") and id != "archer" and id != "clay_captain":
			var tool := SurfaceTool.new()
			tool.create_from(mesh, 0)
			var want := 2300 if full > 11000 else 1500
			for kind: String in ["lite", "crowd"]:   # crowd: sahada 60'tan cok dusman varken
				arr[Mesh.ARRAY_INDEX] = tool.generate_lod(0.06 if kind == "lite" else 0.12, (want if kind == "lite" else want * 2 / 5) * 3)
				var lite := ArrayMesh.new()
				lite.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
				lite.surface_set_material(0, mat)
				ResourceSaver.save(lite, "res://models/%s_%s.res" % [id, kind], ResourceSaver.FLAG_COMPRESS)
				print("%s %d -> %d ucgen" % [id, full / 3, (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3])
		var root := Node3D.new()
		root.name = id.to_pascal_case()
		var mi := MeshInstance3D.new()
		mi.name = "Body"
		mi.mesh = load(path)
		root.add_child(mi)
		mi.owner = root
		var ps := PackedScene.new()
		ps.pack(root)
		ResourceSaver.save(ps, "res://models/%s.tscn" % id)
		root.free()
		src.free()
	quit()
