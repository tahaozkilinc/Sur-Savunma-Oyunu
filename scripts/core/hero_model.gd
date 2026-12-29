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

## Ekipman silahi takilinca govdenin kendi silahi cizilmez.
const PROP := {"warrior": "propR", "mage": "propR", "ranger": "propL"}

var id := ""
var _mi: MeshInstance3D
var _worn := "-"

const SOFT := 0.10    # renk yumusatma: 0 = canli, 1 = gri
var light := false    # savasta kucuk gorunur: daha az ucgen yeter

static var _meshes := {}
static var _outfits := {}   # hazir kiyafetler: savasa her giriste yeniden kurulmaz


static func create(id: String, for_battle := false) -> HeroModel:
	var h := HeroModel.new()
	h.light = for_battle
	h._build(id)
	return h


func _build(hero: String) -> void:
	id = hero
	var root: Node3D = (load("res://models/heroes/%s.glb" % id) as PackedScene).instantiate()
	add_child(root)
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/toon_skin.gdshader" if light else "res://shaders/toon_skin_hd.gdshader")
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
	_mi = MeshInstance3D.new()
	_mi.material_override = mat
	_mi.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 5, 4))
	_skel.add_child(_mi)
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


## Kahraman seviye atladikca kiyafeti degisir: koylu, asker, sovalye, usta.
static func tier(level: int) -> int:
	return clampi(level / 5, 0, 3)


## Takili esyalari giydirir. eq: {"weapon": "emberblade:2", ...}
## Govde ve parcalar tek mesh'te birlesir: cizim sayisi artmaz.
## up: yatirim yapilan ozellikler. Hasar silahi buyutup parlatir, hiz cizmeleri degistirir.
func dress(eq: Dictionary, level := 1, up := {}) -> void:
	var might := int(up.get("damage", 0))
	var pace := grade(int(up.get("speed", 0)))
	var t := tier(level)
	var parts: Array[String] = []
	for slot: String in GameData.items["slots"]:
		if eq.has(slot):
			parts.append(eq[slot])
	var key := "%s%d %d %d %s" % [id, t, might, pace, " ".join(parts)]
	if key == _worn:
		return
	_worn = key
	var weapon: String = eq.get("weapon", "")
	if light:
		key += " hafif"
	if _outfits.has(key):
		_mi.mesh = _outfits[key]
		return
	if _outfits.size() > 12:
		_outfits.clear()
	var a: Array = (_body_without_prop(t) if weapon else _body(t)).surface_get_arrays(0)
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var cs: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var u1: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var u2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for it in parts:
		var g := (load("res://models/gear/%s_%s.res" % [id, it.get_slice(":", 0)]) as Mesh).surface_get_arrays(0)
		var trim := Color(GameData.items["colors"][int(it.get_slice(":", 1))]).lightened(0.12)
		var gc: PackedColorArray = g[Mesh.ARRAY_COLOR]
		for i in gc.size():
			# Eflatun kenarlar esyanin kademe rengini alir (art/gear.py: TRIM).
			var c := gc[i]
			if c.g < 0.02 and c.r > 0.1 and c.b > 0.1:
				gc[i] = Color(trim.r * c.r, trim.g * c.r, trim.b * c.r, c.a)
		var base := vs.size()
		vs.append_array(g[Mesh.ARRAY_VERTEX])
		ns.append_array(g[Mesh.ARRAY_NORMAL])
		cs.append_array(gc)
		u1.append_array(g[Mesh.ARRAY_TEX_UV])
		u2.append_array(g[Mesh.ARRAY_TEX_UV2])
		var gi: PackedInt32Array = g[Mesh.ARRAY_INDEX]
		for i in gi.size():
			gi[i] += base
		ix.append_array(gi)
	_forge(vs, cs, u1, might, pace)
	cs = GameData.soften(cs, SOFT)
	if light:
		ix = _simplify(vs, ix)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = vs
	out[Mesh.ARRAY_NORMAL] = ns
	out[Mesh.ARRAY_COLOR] = cs
	out[Mesh.ARRAY_TEX_UV] = u1
	out[Mesh.ARRAY_TEX_UV2] = u2
	out[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	_mi.mesh = mesh
	_outfits[key] = mesh


## Ozellik basamagi: 3, 6 ve 9. seviyede renk degisir.
static func grade(n: int) -> int:
	return clampi(n / 3, 0, 3)


const EDGE := [Color.WHITE, Color("6fb7ff"), Color("ffc23a"), Color("ff7a30")]

## Hasar arttikca silah buyur ve celigi parlar; hiz arttikca cizmeler renklenir.
func _forge(vs: PackedVector3Array, cs: PackedColorArray, bone: PackedVector2Array, might: int, pace: int) -> void:
	if might == 0 and pace == 0:
		return
	var prop := _bones.find(_skel.find_bone(PROP[id]))
	var legs := [_bones.find(_skel.find_bone("legL")), _bones.find(_skel.find_bone("legR"))]
	var grip := _binds[prop].affine_inverse().origin
	var edge: Color = EDGE[grade(might)]
	var shoe: Color = EDGE[pace]
	for i in vs.size():
		var on := int(bone[i].x + 0.5)
		var c := cs[i]
		if on == prop:
			vs[i] = grip + (vs[i] - grip) * (1.0 + 0.03 * might)
			if might >= 3:
				var k := 0.85 if c.s < 0.4 and c.v > 0.2 else 0.3
				var n := c.lerp(edge * (0.75 + 0.5 * c.v), k)
				cs[i] = Color(n.r, n.g, n.b, c.a)
		elif pace > 0 and on in legs and vs[i].y < 0.22:
			var m := c.lerp(shoe * maxf(c.v, 0.5), 0.6)
			cs[i] = Color(m.r, m.g, m.b, c.a)


## Sekli bozmadan ucgen sayisini azaltir.
func _simplify(vs: PackedVector3Array, ix: PackedInt32Array) -> PackedInt32Array:
	var st := SurfaceTool.new()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = vs
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	st.create_from(m, 0)
	var r := st.generate_lod(0.02, ix.size() / 5 * 2)
	return r if r.size() > 300 else ix


func _body(t: int) -> Mesh:
	return _meshes[id] if t == 0 else load("res://models/gear/%s_t%d.res" % [id, t])


func _body_without_prop(t: int) -> ArrayMesh:
	var key := "%s%d_silahsiz" % [id, t]
	if not _meshes.has(key):
		var a: Array = _body(t).surface_get_arrays(0)
		var prop := _bones.find(_skel.find_bone(PROP[id]))
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var keep := PackedInt32Array()
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i in range(0, ix.size(), 3):
			if int(uv[ix[i]].x + 0.5) != prop:
				keep.append(ix[i])
				keep.append(ix[i + 1])
				keep.append(ix[i + 2])
		a[Mesh.ARRAY_INDEX] = keep
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_meshes[key] = m
	return _meshes[key]


## Kemik agirliklarini normal kose verisine tasir (en guclu iki kemik yeter).
## map: kaynak kemik sirasindan kahramanin sirasina cevrim (ekipman parcalari icin).
static func _flatten(src: Mesh, map := PackedInt32Array(), flags := 0) -> ArrayMesh:
	var a := src.surface_get_arrays(0)
	var n: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	if not map.is_empty():
		for i in bones.size():
			bones[i] = map[bones[i]]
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
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, flags)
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
