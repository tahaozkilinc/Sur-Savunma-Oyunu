class_name Icon
extends Control
## Tek renkli vektor simgeler. Kendi gorsellerinle degistirmek icin assets/icons/<ad>.png koyman yeter.

var id := "":
	set(v):
		id = v
		queue_redraw()
var col := Color.WHITE:
	set(v):
		col = v
		queue_redraw()


static func make(icon: String, px: float, color := Color.WHITE) -> Icon:
	var i := Icon.new()
	i.id = icon
	i.col = color
	i.custom_minimum_size = Vector2(px, px)
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i


func _draw() -> void:
	paint(self, id, size / 2, minf(size.x, size.y) / 2, col)


## Noktalar -1..1 arasinda verilir.
static func _poly(ci: CanvasItem, c: Vector2, r: float, col: Color, pts: Array) -> void:
	var p := PackedVector2Array()
	for i in range(0, pts.size(), 2):
		p.append(c + Vector2(pts[i], pts[i + 1]) * r)
	ci.draw_colored_polygon(p, col)
	p.append(p[0])
	ci.draw_polyline(p, col, 1.5, true)


static func _disc(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	HudDraw.disc(ci, c, r, col)


static func _spikes(ci: CanvasItem, c: Vector2, r: float, inner: float, n: int, col: Color) -> void:
	var p := []
	for i in n * 2:
		var a := -PI / 2 + i * PI / n
		var k := 1.0 if i % 2 == 0 else inner
		p.append_array([cos(a) * k, sin(a) * k])
	_poly(ci, c, r, col, p)


static func paint(ci: CanvasItem, icon: String, c: Vector2, r: float, col := Color.WHITE) -> void:
	var path := "res://assets/icons/%s.png" % icon
	if ResourceLoader.exists(path):
		ci.draw_texture_rect(load(path), Rect2(c - Vector2(r, r), Vector2(r, r) * 2), false)
		return
	var w := r * 0.2
	var cut := Color(0, 0, 0, 0.35)
	match icon:
		"sword":
			_poly(ci, c, r, col, [0.85, -0.85, 0.8, -0.45, -0.15, 0.42, -0.42, 0.15, 0.45, -0.8])
			ci.draw_line(c + Vector2(-0.62, 0.02) * r, c + Vector2(-0.02, 0.62) * r, col, w, true)
			ci.draw_line(c + Vector2(-0.4, 0.4) * r, c + Vector2(-0.8, 0.8) * r, col, w * 1.1, true)
		"swords":
			for s: float in [-1.0, 1.0]:
				_poly(ci, c, r, col, [s * 0.85, -0.85, s * 0.78, -0.5, s * -0.3, 0.5, s * -0.5, 0.3, s * 0.5, -0.78])
				ci.draw_line(c + Vector2(s * -0.68, 0.16) * r, c + Vector2(s * -0.16, 0.68) * r, col, w * 0.9, true)
				ci.draw_line(c + Vector2(s * -0.45, 0.45) * r, c + Vector2(s * -0.8, 0.8) * r, col, w, true)
		"shield":
			_poly(ci, c, r, col, [0, -0.9, 0.75, -0.62, 0.72, 0.1, 0.45, 0.6, 0, 0.92, -0.45, 0.6, -0.72, 0.1, -0.75, -0.62])
			_poly(ci, c, r, cut, [0, -0.6, 0.48, -0.42, 0.46, 0.05, 0.28, 0.4, 0, 0.6])
		"armor":
			_poly(ci, c, r, col, [-0.35, -0.8, 0, -0.55, 0.35, -0.8, 0.9, -0.5, 0.7, 0.0, 0.52, -0.08, 0.5, 0.8, -0.5, 0.8, -0.52, -0.08, -0.7, 0.0, -0.9, -0.5])
			ci.draw_line(c + Vector2(0, -0.4) * r, c + Vector2(0, 0.7) * r, cut, w * 0.7)
		"heart":
			var p := []
			for i in 24:
				var a := TAU * i / 24
				p.append_array([pow(sin(a), 3) * 0.9, -(13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a)) / 17.0])
			_poly(ci, c, r, col, p)
		"boot":
			_poly(ci, c, r, col, [-0.45, -0.85, 0.25, -0.85, 0.22, 0.05, 0.8, 0.3, 0.85, 0.7, -0.5, 0.7])
			for i in 3:
				ci.draw_line(c + Vector2(-0.95, -0.35 + i * 0.35) * r, c + Vector2(-0.62, -0.35 + i * 0.35) * r, col, w * 0.6, true)
		"star":
			_spikes(ci, c, r * 0.95, 0.46, 5, col)
		"bolt":
			_poly(ci, c, r, col, [0.25, -0.95, -0.6, 0.12, -0.08, 0.12, -0.28, 0.95, 0.6, -0.2, 0.08, -0.2])
		"flame":
			_poly(ci, c, r, col, [0.05, -0.95, 0.3, -0.45, 0.62, -0.1, 0.68, 0.35, 0.4, 0.8, 0, 0.92, -0.42, 0.8, -0.68, 0.38, -0.58, -0.05, -0.3, -0.25, -0.18, -0.6])
			_poly(ci, c, r, cut, [0.02, 0.0, 0.3, 0.42, 0.18, 0.74, -0.2, 0.74, -0.32, 0.45])
		"snow":
			for i in 3:
				var d := Vector2.from_angle(PI / 2 + i * PI / 3)
				ci.draw_line(c - d * r * 0.9, c + d * r * 0.9, col, w * 0.75, true)
				for s: float in [-1.0, 1.0]:
					for t: float in [-0.5, 0.5]:
						ci.draw_line(c + d * r * 0.5 * s, c + (d * 0.8 * s + d.orthogonal() * t * 0.55) * r, col, w * 0.55, true)
		"coin":
			_disc(ci, c, r * 0.85, col)
			_poly(ci, c, r, cut, [0, -0.45, 0.35, 0, 0, 0.45, -0.35, 0])
		"tower":
			_poly(ci, c, r, col, [-0.7, -0.85, -0.4, -0.85, -0.4, -0.6, -0.15, -0.6, -0.15, -0.85, 0.15, -0.85, 0.15, -0.6, 0.4, -0.6, 0.4, -0.85, 0.7, -0.85, 0.7, -0.3, 0.48, -0.15, 0.6, 0.85, -0.6, 0.85, -0.48, -0.15, -0.7, -0.3])
			_poly(ci, c, r, cut, [-0.16, 0.85, -0.16, 0.35, 0, 0.2, 0.16, 0.35, 0.16, 0.85])
		"wall":
			for i in 3:
				var x := -0.62 + i * 0.62
				_poly(ci, c, r, col, [x - 0.26, 0.8, x - 0.26, -0.5, x, -0.88, x + 0.26, -0.5, x + 0.26, 0.8])
			ci.draw_line(c + Vector2(-0.92, 0.1) * r, c + Vector2(0.92, 0.1) * r, cut, w)
		"bow":
			ci.draw_arc(c + Vector2(-0.35, 0) * r, r * 0.85, -PI * 0.42, PI * 0.42, 20, col, w, true)
			ci.draw_line(c + Vector2(-0.13, -0.82) * r, c + Vector2(-0.13, 0.82) * r, col, w * 0.4, true)
			ci.draw_line(c + Vector2(-0.85, 0) * r, c + Vector2(0.7, 0) * r, col, w * 0.6, true)
			_poly(ci, c, r, col, [0.98, 0, 0.6, -0.25, 0.6, 0.25])
		"arrow":
			ci.draw_line(c + Vector2(-0.6, 0.6) * r, c + Vector2(0.45, -0.45) * r, col, w, true)
			_poly(ci, c, r, col, [0.9, -0.9, 0.1, -0.65, 0.65, -0.1])
			for t: float in [0.0, 0.25]:
				ci.draw_line(c + Vector2(-0.85 + t, 0.45 - t) * r, c + Vector2(-0.55 + t, 0.5 - t) * r, col, w * 0.7, true)
				ci.draw_line(c + Vector2(-0.45 + t, 0.85 - t) * r, c + Vector2(-0.5 + t, 0.55 - t) * r, col, w * 0.7, true)
		"orb":
			_disc(ci, c, r * 0.55, col)
			ci.draw_arc(c, r * 0.82, -0.4, 2.2, 20, col, w * 0.6, true)
			ci.draw_arc(c, r * 0.82, PI - 0.4, PI + 2.2, 20, col, w * 0.6, true)
			_disc(ci, c + Vector2(-0.18, -0.18) * r, r * 0.14, cut)
		"drop":
			_poly(ci, c, r, col, [0, -0.95, 0.35, -0.3, 0.6, 0.2, 0.5, 0.65, 0.2, 0.88, -0.2, 0.88, -0.5, 0.65, -0.6, 0.2, -0.35, -0.3])
			ci.draw_line(c + Vector2(-0.26, 0.4) * r, c + Vector2(0.26, 0.4) * r, cut, w * 0.8)
			ci.draw_line(c + Vector2(0, 0.14) * r, c + Vector2(0, 0.66) * r, cut, w * 0.8)
		"chain":
			_poly(ci, c, r, col, [-0.95, -0.25, -0.4, -0.75, -0.2, -0.1, 0.25, -0.55, 0.42, 0.1, 0.95, -0.3, 0.45, 0.65, 0.15, 0.0, -0.32, 0.5, -0.5, -0.2])
		"thorn":
			_spikes(ci, c, r * 0.95, 0.55, 9, col)
			_disc(ci, c, r * 0.28, cut)
		"magnet":
			ci.draw_arc(c + Vector2(0, -0.12) * r, r * 0.55, PI, TAU, 24, col, w * 1.7, true)
			for s: float in [-1.0, 1.0]:
				ci.draw_line(c + Vector2(s * 0.55, -0.14) * r, c + Vector2(s * 0.55, 0.45) * r, col, w * 1.7)
				ci.draw_line(c + Vector2(s * 0.55, 0.55) * r, c + Vector2(s * 0.55, 0.8) * r, Color(col, col.a * 0.6), w * 1.7)
		"ring":
			ci.draw_arc(c + Vector2(0, 0.18) * r, r * 0.6, 0, TAU, 28, col, w * 1.1, true)
			_disc(ci, c + Vector2(0, -0.5) * r, r * 0.32, col)
		"hammer":
			_poly(ci, c, r, col, [-0.75, -0.3, -0.2, -0.85, 0.45, -0.25, 0.2, 0.0, 0.0, -0.05, -0.45, 0.15])
			ci.draw_line(c + Vector2(-0.05, -0.05) * r, c + Vector2(0.75, 0.8) * r, col, w * 1.3, true)
		"helm":
			_poly(ci, c, r, col, [-0.7, 0.1, -0.6, -0.45, -0.3, -0.75, 0, -0.85, 0.3, -0.75, 0.6, -0.45, 0.7, 0.1, 0.62, 0.8, 0.2, 0.9, 0.2, 0.3, 0.5, 0.12, 0.5, -0.05, -0.5, -0.05, -0.5, 0.12, -0.2, 0.3, -0.2, 0.9, -0.62, 0.8])
		"tree":
			for q: Array in [[0, -0.65], [-0.6, 0.55], [0.6, 0.55]]:
				ci.draw_line(c + Vector2(0, 0.05) * r, c + Vector2(q[0], q[1]) * r, col, w * 0.7, true)
				_disc(ci, c + Vector2(q[0], q[1]) * r, r * 0.27, col)
			_disc(ci, c + Vector2(0, 0.05) * r, r * 0.2, col)
		"note":
			for s: float in [-0.45, 0.55]:
				_disc(ci, c + Vector2(s - 0.12, 0.6 if s < 0.0 else 0.45) * r, r * 0.27, col)
				ci.draw_line(c + Vector2(s + 0.08, 0.6 if s < 0.0 else 0.45) * r, c + Vector2(s + 0.08, -0.65 if s < 0.0 else -0.8) * r, col, w * 0.8, true)
			_poly(ci, c, r, col, [-0.46, -0.75, 0.72, -0.92, 0.72, -0.55, -0.46, -0.38])
		"speaker":
			_poly(ci, c, r, col, [-0.88, -0.28, -0.5, -0.28, 0.02, -0.72, 0.02, 0.72, -0.5, 0.28, -0.88, 0.28])
			for q: float in [0.36, 0.72]:
				ci.draw_arc(c + Vector2(0.1, 0) * r, r * q, -0.85, 0.85, 14, col, w * 0.8, true)
		"gear":
			for i in 4:
				var d := Vector2.from_angle(i * PI / 4)
				ci.draw_line(c - d * r * 0.88, c + d * r * 0.88, col, w * 1.3, true)
			_disc(ci, c, r * 0.62, col)
			_disc(ci, c, r * 0.26, cut)
		"lock":
			ci.draw_arc(c + Vector2(0, -0.2) * r, r * 0.38, PI, TAU, 16, col, w, true)
			_poly(ci, c, r, col, [-0.6, -0.15, 0.6, -0.15, 0.6, 0.75, -0.6, 0.75])
		"moon":
			var mp := []
			for i in 19:   # dis yay
				var a := deg_to_rad(40.0 + i * 280.0 / 18.0)
				mp.append_array([cos(a) * 0.86, sin(a) * 0.86])
			for i in 13:   # ic yay, geri doner
				var a := deg_to_rad(286.0 - i * 212.0 / 12.0)
				mp.append_array([0.44 + cos(a) * 0.6, sin(a) * 0.6])
			_poly(ci, c, r, col, mp)
		"sun":
			_disc(ci, c, r * 0.5, col)
			for i in 8:
				var d := Vector2.from_angle(i * PI / 4)
				ci.draw_line(c + d * r * 0.66, c + d * r * 0.95, col, w, true)
		"skull":
			_disc(ci, c + Vector2(0, -0.15) * r, r * 0.72, col)
			_poly(ci, c, r, col, [-0.4, 0.3, 0.4, 0.3, 0.36, 0.85, -0.36, 0.85])
			for s: float in [-1.0, 1.0]:
				_disc(ci, c + Vector2(s * 0.28, -0.1) * r, r * 0.2, cut)
			_poly(ci, c, r, cut, [0, 0.14, 0.1, 0.34, -0.1, 0.34])
		"gift":
			_poly(ci, c, r, col, [-0.85, -0.35, 0.85, -0.35, 0.85, 0.02, 0.7, 0.02, 0.7, 0.85, -0.7, 0.85, -0.7, 0.02, -0.85, 0.02])
			ci.draw_line(c + Vector2(0, -0.35) * r, c + Vector2(0, 0.85) * r, cut, w * 1.2)
			for s: float in [-1.0, 1.0]:
				ci.draw_arc(c + Vector2(s * 0.3, -0.6) * r, r * 0.24, 0, TAU, 16, col, w * 0.8, true)
		"chest":
			_poly(ci, c, r, col, [-0.85, -0.05, -0.8, -0.5, -0.5, -0.72, 0.5, -0.72, 0.8, -0.5, 0.85, -0.05])
			_poly(ci, c, r, col, [-0.85, 0.08, 0.85, 0.08, 0.8, 0.75, -0.8, 0.75])
			_poly(ci, c, r, cut, [-0.17, -0.12, 0.17, -0.12, 0.17, 0.32, -0.17, 0.32])
		"map":
			_poly(ci, c, r, col, [-0.88, -0.6, -0.32, -0.8, -0.32, 0.6, -0.88, 0.8])
			_poly(ci, c, r, col, [-0.24, -0.8, 0.24, -0.6, 0.24, 0.8, -0.24, 0.6])
			_poly(ci, c, r, col, [0.32, -0.6, 0.88, -0.8, 0.88, 0.6, 0.32, 0.8])
		"trophy":
			_poly(ci, c, r, col, [-0.5, -0.8, 0.5, -0.8, 0.44, -0.1, 0.14, 0.22, 0.14, 0.5, 0.45, 0.62, 0.45, 0.85, -0.45, 0.85, -0.45, 0.62, -0.14, 0.5, -0.14, 0.22, -0.44, -0.1])
			for s: float in [-1.0, 1.0]:
				ci.draw_arc(c + Vector2(s * 0.52, -0.45) * r, r * 0.26, 0, TAU, 16, col, w * 0.7, true)
		"check":
			ci.draw_polyline(PackedVector2Array([c + Vector2(-0.7, 0.05) * r, c + Vector2(-0.2, 0.55) * r, c + Vector2(0.75, -0.5) * r]), col, w * 1.5, true)
		"left":
			_poly(ci, c, r, col, [0.4, -0.75, 0.4, 0.75, -0.55, 0])
		"right":
			_poly(ci, c, r, col, [-0.4, -0.75, -0.4, 0.75, 0.55, 0])
