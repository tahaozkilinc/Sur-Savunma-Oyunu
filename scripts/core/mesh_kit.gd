class_name MeshKit
extends RefCounted
## Basit parcalardan tek bir low-poly mesh ureten yardimci.
## Renkler vertex renginde tutulur, boylece model basina tek cizim cagrisi yeter.

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()


func tri(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, col: Color) -> void:
	var g := (b - a).cross(c - a)
	if g.length_squared() < 1e-12:
		return
	# Godot on yuzleri saat yonunde ister.
	if g.dot(na + nb + nc) > 0.0:
		_v.append_array([a, c, b])
		_n.append_array([na, nc, nb])
	else:
		_v.append_array([a, b, c])
		_n.append_array([na, nb, nc])
	_c.append_array([col, col, col])


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	tri(a, b, c, n, n, n, col)
	tri(a, c, d, n, n, n, col)


func box(xf: Transform3D, size: Vector3, col: Color, bevel := 0.04) -> void:
	var h := size * 0.5
	var b := minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.8)
	var inner := h - Vector3.ONE * b
	var center := xf.origin
	var pt := func(axis: int, s: Vector3) -> Vector3:
		var p := s * inner
		p[axis] = s[axis] * h[axis]
		return xf * p
	for axis in 3:
		var u := (axis + 1) % 3
		var w := (axis + 2) % 3
		for sa: float in [-1.0, 1.0]:
			var ps: Array[Vector3] = []
			for uv: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var s := Vector3.ZERO
				s[axis] = sa
				s[u] = uv.x
				s[w] = uv.y
				ps.append(pt.call(axis, s))
			var n := Vector3.ZERO
			n[axis] = sa
			quad(ps[0], ps[1], ps[2], ps[3], (xf.basis * n).normalized(), col)
			if b <= 0.0:
				continue
			# Bu eksen ile bir sonraki eksen arasindaki pah.
			for su: float in [-1.0, 1.0]:
				var e: Array[Vector3] = []
				for sw: float in [-1.0, 1.0]:
					var s2 := Vector3.ZERO
					s2[axis] = sa
					s2[u] = su
					s2[w] = sw
					e.append(pt.call(axis, s2))
					e.append(pt.call(u, s2))
				var en := Vector3.ZERO
				en[axis] = sa
				en[u] = su
				quad(e[0], e[1], e[3], e[2], (xf.basis * en).normalized(), col.lightened(0.08))
	for i in (8 if b > 0.0 else 0):
		var s3 := Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1)
		var p0: Vector3 = pt.call(0, s3)
		var cn := (p0 - center).normalized()
		tri(p0, pt.call(1, s3), pt.call(2, s3), cn, cn, cn, col)


## Profil (yaricap, yukseklik) noktalarini Y ekseni etrafinda dondurur.
func lathe(xf: Transform3D, profile: Array, seg: int, col: Color, smooth := true) -> void:
	var nb := xf.basis.inverse().transposed()
	for i in profile.size() - 1:
		var p0: Vector2 = profile[i]
		var p1: Vector2 = profile[i + 1]
		var n0 := _pn(p0, p1)
		var n1 := n0
		if smooth:
			if i > 0:
				var q := _pn(profile[i - 1], p0)
				if q.dot(n0) > 0.4:
					n0 = (n0 + q).normalized()
			if i < profile.size() - 2:
				var q2 := _pn(p1, profile[i + 2])
				if q2.dot(n1) > 0.4:
					n1 = (n1 + q2).normalized()
		for k in seg:
			var a0 := TAU * k / seg
			var a1 := TAU * (k + 1) / seg
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var up := Vector3.UP
			var a := xf * (d0 * p0.x + up * p0.y)
			var b := xf * (d1 * p0.x + up * p0.y)
			var c := xf * (d1 * p1.x + up * p1.y)
			var d := xf * (d0 * p1.x + up * p1.y)
			var na := (nb * (d0 * n0.x + up * n0.y)).normalized()
			var nbb := (nb * (d1 * n0.x + up * n0.y)).normalized()
			var nc := (nb * (d1 * n1.x + up * n1.y)).normalized()
			var nd := (nb * (d0 * n1.x + up * n1.y)).normalized()
			tri(a, b, c, na, nbb, nc, col)
			tri(a, c, d, na, nc, nd, col)


func _pn(a: Vector2, b: Vector2) -> Vector2:
	var t := b - a
	return Vector2(t.y, -t.x).normalized()


func cyl(xf: Transform3D, r0: float, r1: float, h: float, col: Color, seg := 10) -> void:
	lathe(xf, [Vector2(0, 0), Vector2(r0, 0), Vector2(r1, h), Vector2(0, h)], seg, col)


func ball(xf: Transform3D, r: float, col: Color, seg := 10, rings := 6) -> void:
	var p := []
	for i in rings + 1:
		var a := -PI / 2 + PI * i / rings
		p.append(Vector2(cos(a) * r, sin(a) * r))
	lathe(xf, p, seg, col)


## Iki egimli cati: genislik x, yukseklik y, derinlik z. Tabani y=0.
func roof(xf: Transform3D, w: float, h: float, d: float, col: Color, thick := 0.16) -> void:
	var slope := atan2(h, w * 0.5)
	var l := Vector2(w * 0.5, h).length()
	for s: float in [-1.0, 1.0]:
		var rows := 4
		for r in rows:
			var t := (r + 0.5) / rows
			var pos := Vector3(s * w * 0.5 * (1.0 - t), h * t, 0)
			var bs := Basis(Vector3.BACK, -s * slope)
			var c := col.darkened(0.1) if r % 2 else col
			box(xf * Transform3D(bs, pos), Vector3(l / rows + 0.1, thick, d), c, 0.03)
	var g := col.lightened(0.45)
	for z: float in [-d * 0.5 + 0.12, d * 0.5 - 0.12]:
		var n := xf.basis * Vector3(0, 0, signf(z))
		tri(xf * Vector3(-w * 0.45, 0, z), xf * Vector3(w * 0.45, 0, z), xf * Vector3(0, h * 0.95, z), n, n, n, g)


func build(shade := 0.22) -> ArrayMesh:
	var lo := INF
	var hi := -INF
	for p in _v:
		lo = minf(lo, p.y)
		hi = maxf(hi, p.y)
	for i in _v.size():
		var t := (_v[i].y - lo) / maxf(hi - lo, 0.001)
		var k := lerpf(1.0 - shade, 1.0 + shade * 0.25, t)
		var c := _c[i]
		_c[i] = Color(minf(c.r * k, 1), minf(c.g * k, 1), minf(c.b * k, 1), c.a)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _v
	arr[Mesh.ARRAY_NORMAL] = _n
	arr[Mesh.ARRAY_COLOR] = _c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


static func at(x: float, y: float, z: float, rot := Vector3.ZERO, sc := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(rot * PI / 180.0).scaled_local(sc), Vector3(x, y, z))
