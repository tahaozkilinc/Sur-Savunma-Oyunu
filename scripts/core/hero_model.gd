class_name HeroModel
extends Node3D
## Blender'dan gelen iskeletli karakter + hareket karistirma.
## Kosarken saldirinca yalnizca ust govde saldirir, bacaklar kosmaya devam eder.

const UPPER := ["torso", "head", "armL", "armR", "foreL", "foreR", "propL", "propR", "cape1", "cape2"]

var mat: ShaderMaterial
var _tree: AnimationTree
var _skel: Skeleton3D
var _run := 0.0


static func create(id: String) -> HeroModel:
	var h := HeroModel.new()
	h._build(id)
	return h


func _build(id: String) -> void:
	var root: Node3D = (load("res://models/heroes/%s.glb" % id) as PackedScene).instantiate()
	add_child(root)
	mat = (load("res://models/toon_material.tres") as ShaderMaterial).duplicate()
	# Kahramanin yuzu golgede kalmasin: isik biraz onden gelir.
	mat.set_shader_parameter("sun", Vector3(0.42, 0.70, 0.58))
	for m in root.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_override = mat
		(m as MeshInstance3D).extra_cull_margin = 3.0
	_skel = root.find_children("*", "Skeleton3D", true, false)[0]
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
