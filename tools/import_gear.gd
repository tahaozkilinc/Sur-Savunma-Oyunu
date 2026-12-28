extends SceneTree
## build/gear/*.glb (art/gear.py ciktisi) -> models/gear/*.res
## Kemik numaralari kahramanin sirasina cevrilir; oyunda govdeyle tek mesh olur.
## Kullanim: godot --headless --path . -s tools/import_gear.gd

func _names(root: Node) -> PackedStringArray:
	var skel: Skeleton3D = root.find_children("*", "Skeleton3D", true, false)[0]
	var skin: Skin
	for n in root.find_children("*", "", true, false):
		if n is MeshInstance3D or n is ImporterMeshInstance3D:
			skin = n.skin
	var out := PackedStringArray()
	for i in skin.get_bind_count():
		out.append(str(skin.get_bind_name(i)) if skin.get_bind_name(i) else skel.get_bone_name(skin.get_bind_bone(i)))
	return out


func _initialize() -> void:
	await process_frame
	var hm: GDScript = load("res://scripts/core/hero_model.gd")   # otomatik yuklenenlere bagli, gec yuklenir
	for f in DirAccess.get_files_at("res://build/gear"):
		if not f.ends_with(".glb"):
			continue
		var hero := f.get_slice("_", 0)
		var body := (load("res://models/heroes/%s.glb" % hero) as PackedScene).instantiate()
		var want := _names(body)
		body.free()
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		if doc.append_from_file("res://build/gear/" + f, st) != OK:
			push_error("okunamadi: " + f)
			continue
		var src := doc.generate_scene(st)
		var have := _names(src)
		var map := PackedInt32Array()
		for n in have:
			map.append(want.find(n))
			if want.find(n) < 0:
				push_error("kemik yok: " + n)
		var mesh: Mesh
		for n in src.find_children("*", "", true, false):
			if n is ImporterMeshInstance3D:
				mesh = n.mesh.get_mesh()
			elif n is MeshInstance3D:
				mesh = n.mesh
		var out: ArrayMesh = hm._flatten(mesh, map, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		ResourceSaver.save(out, "res://models/gear/%s.res" % f.get_basename(), ResourceSaver.FLAG_COMPRESS)
		src.free()
	quit()
