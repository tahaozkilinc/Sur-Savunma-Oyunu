class_name InstPool
extends MultiMeshInstance3D
## Her karede doldurulan MultiMesh: begin() -> add()... -> end()

var _i := 0
var _cap := 0


static func create(parent: Node, mesh_res: Mesh, cap: int, colors := false, custom := false, shadow := true) -> InstPool:
	var p := InstPool.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	# Compatibility cizicide ozel veri tek basina kullanilinca vertex rengi siyah olur.
	mm.use_colors = colors or custom
	mm.use_custom_data = custom
	mm.mesh = mesh_res
	# Sinir kutusu her karede yeniden hesaplanmasin.
	mm.custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 30, 120))
	mm.instance_count = cap
	mm.visible_instance_count = 0
	if mm.use_colors:
		for i in cap:
			mm.set_instance_color(i, Color.WHITE)
	p.multimesh = mm
	p._cap = cap
	p.custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 30, 120))
	if not shadow:
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	return p


func begin() -> void:
	_i = 0


func add(xf: Transform3D) -> int:
	if _i >= _cap:
		return -1
	multimesh.set_instance_transform(_i, xf)
	_i += 1
	return _i - 1


func end() -> void:
	multimesh.visible_instance_count = _i
