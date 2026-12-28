extends SceneTree
## build/towers/*.glb (art/towers.py ciktisi) -> models/*.tscn
## Kullanim: godot --headless --path . -s tools/import_towers.gd

func _initialize() -> void:
	var mat: ShaderMaterial = load("res://models/toon_material.tres")
	for f in DirAccess.get_files_at("res://build/towers"):
		if not f.ends_with(".glb"):
			continue
		var id := f.get_basename()
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		if doc.append_from_file("res://build/towers/" + f, st) != OK:
			push_error("okunamadi: " + f)
			continue
		var src := doc.generate_scene(st)
		var root := Node3D.new()
		root.name = id.to_pascal_case()
		for part: String in ["Base", "Head"]:
			var im: Node3D = src.find_child(part + "*", true, false)
			var a: Array = im.mesh.get_surface_arrays(0) if im is ImporterMeshInstance3D else (im as MeshInstance3D).mesh.surface_get_arrays(0)
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			for k: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_INDEX]:
				arr[k] = a[k]
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
			mesh.surface_set_material(0, mat)
			var path := "res://models/%s_%s.res" % [id, part.to_lower()]
			ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
			var mi := MeshInstance3D.new()
			mi.name = part
			mi.mesh = load(path)
			mi.position = im.position
			root.add_child(mi)
			mi.owner = root
		var ps := PackedScene.new()
		ps.pack(root)
		ResourceSaver.save(ps, "res://models/%s.tscn" % id)
		root.free()
		src.free()
	quit()
