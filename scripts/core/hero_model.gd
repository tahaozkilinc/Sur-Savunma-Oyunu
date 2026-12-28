class_name HeroModel
extends Node3D
## Blender'dan gelen iskeletli karakter + hareket karistirma.
## Kosarken saldirinca yalnizca ust govde saldirir, bacaklar kosmaya devam eder.

const UPPER := ["torso", "head", "armL", "armR", "foreL", "foreR", "propL", "propR", "cape1", "cape2"]

var mat: ShaderMaterial
var _tree: AnimationTree
var _skel: Skeleton3D
var _run := 0.0
var _bones := PackedInt32Array()
var _binds: Array[Transform3D] = []
var _rows := PackedVector4Array()

static var _meshes := {}


static func create(id: String) -> HeroModel:
	var h := HeroModel.new()
	h._build(id)
	return h


func _build(id: String) -> void:
	var root: Node3D = (load("res://models/heroes/%s.glb" % id) as PackedScene).instantiate()
	add_child(root)
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/toon_skin.gdshader")
	# Kahramanin yuzu golgede kalmasin: isik biraz onden gelir.
	mat.set_shader_parameter("sun", Vector3(0.42, 0.70, 0.58))
	_skel = root.find_children("*", "Skeleton3D", true, false)[0]
	var src: MeshInstance3D = root.find_children("*", "MeshInstance3D", true, false)[0]
	for i in src.skin.get_bind_count():
		var bone := _skel.find_bone(src.skin.get_bind_name(i)) if src.skin.get_bind_name(i) else src.skin.get_bind_bone(i)
		_bones.append(bone)
		_binds.append(src.skin.get_bind_pose(i))
	_rows.resize(48)
	if not _meshes.has(id):
		_meshes[id] = _flatten(src.mesh)
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[id]
	mi.material_override = mat
	mi.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 5, 4))
	_skel.add_child(mi)
	src.free()
	var player: AnimationPlayer = root.find_children("*", "AnimationPlayer", true, false)[0]
	var skel_path := str(root.get_path_to(_skel))
	var bt := AnimationNodeBlendTree.new()
	for a: String in ["idle", "run", "attack", "special", "cheer"]:
		var n := AnimationNodeAnimation.new()
		n.animation = a
		bt.add_node(a, n)
	bt.add_node("speed", AnimationNodeTimeScale.new())
	bt.connect_node("speed", 0, "run")
	bt.add_node("move", AnimationNodeBlend2.new())
	bt.connect_node("move", 0, "idle")
	bt.connect_node("move", 1, "speed")
	var hit := AnimationNodeOneShot.new()
	hit.fadein_time = 0.04
	hit.fadeout_time = 0.12
	hit.filter_enabled = true
	for b: String in UPPER:
		hit.set_filter_path(NodePath("%s:%s" % [skel_path, b]), true)
	bt.add_node("hit_speed", AnimationNodeTimeScale.new())
	bt.connect_node("hit_speed", 0, "attack")
	bt.add_node("hit", hit)
	bt.connect_node("hit", 0, "move")
	bt.connect_node("hit", 1, "hit_speed")
	var sp := AnimationNodeOneShot.new()
	sp.fadein_time = 0.06
	sp.fadeout_time = 0.15
	bt.add_node("ultra", sp)
	bt.connect_node("ultra", 0, "hit")
	bt.connect_node("ultra", 1, "special")
	bt.add_node("joy", AnimationNodeBlend2.new())
	bt.connect_node("joy", 0, "ultra")
	bt.connect_node("joy", 1, "cheer")
	bt.connect_node("output", 0, "joy")
	_tree = AnimationTree.new()
	_tree.tree_root = bt
	root.add_child(_tree)
	_tree.anim_player = _tree.get_path_to(player)
	_tree.active = true


## Kemik agirliklarini normal kose verisine tasir (en guclu iki kemik yeter).
static func _flatten(src: Mesh) -> ArrayMesh:
	var a := src.surface_get_arrays(0)
	var n: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	uv.resize(n)
	uv2.resize(n)
	for i in n:
		var o := i * 4
		var first := o
		var second := -1
		for k in range(o, o + 4):
			if w[k] > w[first]:
				first = k
		for k in range(o, o + 4):
			if k != first and w[k] > 0.01 and (second < 0 or w[k] > w[second]):
				second = k
		if second < 0:
			uv[i] = Vector2(bones[first], bones[first])
		else:
			uv[i] = Vector2(bones[first], bones[second])
			uv2[i] = Vector2(w[second] / (w[first] + w[second]), 0)
	a[Mesh.ARRAY_BONES] = null
	a[Mesh.ARRAY_WEIGHTS] = null
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out


func _process(_dt: float) -> void:
	if not is_visible_in_tree():
		return
	for i in _bones.size():
		var t := _skel.get_bone_global_pose(_bones[i]) * _binds[i]
		var bs := t.basis
		var o := t.origin
		_rows[i * 3] = Vector4(bs.x.x, bs.y.x, bs.z.x, o.x)
		_rows[i * 3 + 1] = Vector4(bs.x.y, bs.y.y, bs.z.y, o.y)
		_rows[i * 3 + 2] = Vector4(bs.x.z, bs.y.z, bs.z.z, o.z)
	mat.set_shader_parameter("bones", _rows)


func set_run(amount: float, dt: float) -> void:
	_run = lerpf(_run, clampf(amount, 0.0, 1.0), 1.0 - exp(-14.0 * dt))
	_tree.set("parameters/move/blend_amount", _run)
	_tree.set("parameters/speed/scale", 1.25)


func attack(speed := 1.0) -> void:
	_tree.set("parameters/hit_speed/scale", speed)
	_tree.set("parameters/hit/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


func special() -> void:
	_tree.set("parameters/ultra/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


func cheer(on := true) -> void:
	_tree.set("parameters/joy/blend_amount", 1.0 if on else 0.0)


## Silahin ucunun dunya konumu (isik ve mermi cikisi icin).
func tip(bone: String, up: float) -> Vector3:
	var i := _skel.find_bone(bone)
	return _skel.global_transform * (_skel.get_bone_global_pose(i) * Vector3(0, up, 0))
