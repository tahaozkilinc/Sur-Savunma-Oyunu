class_name HudDraw
extends Control
## Dunya ustu 2D cizimler: can barlari, hasar sayilari, joystick, ogretici parmak.

var hud: Hud
var _font: Font
var _warm := 3


func _ready() -> void:
	_font = Hud.bold_font()


func _bar(c: Vector2, w: float, h: float, k: float, col: Color) -> void:
	var r := Rect2(c - Vector2(w, h) / 2, Vector2(w, h))
	draw_rect(r.grow(5), Color(0.98, 0.96, 0.9))
	draw_rect(r, Color(0.13, 0.13, 0.2))
	draw_rect(Rect2(r.position, Vector2(w * clampf(k, 0, 1), h)), col)


func _draw() -> void:
	var b := hud.b
	var cam := b.world.cam
	if _warm > 0:
		_warm -= 1
		_text(Vector2(-900, -900), "0123456789+-", 48, Color.WHITE, 1.0)
	for e in b.enemies.list:
		if e.hp < e.max_hp and not e.dead:
			var p := cam.unproject_position(e.pos + Vector3.UP * (e.height + 0.3))
			var w := 130.0 if e.radius > 0.7 else 54.0
			draw_rect(Rect2(p.x - w / 2 - 3, p.y - 3, w + 6, 14), Color(0.13, 0.1, 0.12, 0.85))
			draw_rect(Rect2(p.x - w / 2, p.y, w * e.hp / e.max_hp, 8), Color("ff5b45"))
	if not b.wall.broken:
		var k := b.wall.hp / b.wall.max_hp
		var col := Color("5fb4ff") if k > 0.5 else (Color("ffb52e") if k > 0.25 else Color("ff4b3a"))
		_bar(cam.unproject_position(Vector3(0, 4.3, 0)), 260, 26, k, col)
	if b.hero.alive:
		if b.hero.hp < b.hero.max_hp:
			_bar(cam.unproject_position(b.hero.position + Vector3.UP * 2.9), 110, 14, b.hero.hp / b.hero.max_hp, Color("6fe06a"))
	elif not b.over:
		var c := cam.unproject_position(Hero.HOME + Vector3.UP * 1.0)
		draw_circle(c, 62, Color(0.1, 0.13, 0.16, 0.65), true, -1, true)
		draw_arc(c, 62, -PI / 2, -PI / 2 + TAU * (1.0 - b.hero.respawn / float(b.hero.stats["respawn_time"])), 40, Color("5fb4ff"), 12, true)
		_text(c + Vector2(0, 22), str(ceili(b.hero.respawn)), 64, Color.WHITE, 1.0)
	for e in b.fx.texts:
		var l: float = e["l"]
		_text(cam.unproject_position(e["p"]), e["s"], int(e["z"] * (1.0 + clampf(l - 0.55, 0, 1) * 3.0)), e["c"], clampf(l * 4.0, 0, 1))
	_special_badge(b.hero)
	if hud._hurt > 0.0:
		var a := hud._hurt * 0.35
		var red := Color(1, 0.1, 0.05, a)
		var clr := Color(1, 0.1, 0.05, 0)
		var s := size
		for q: Array in [[Vector2(0, 0), Vector2(s.x, 0), Vector2(s.x, 220), Vector2(0, 220)], [Vector2(0, s.y), Vector2(s.x, s.y), Vector2(s.x, s.y - 220), Vector2(0, s.y - 220)]]:
			draw_polygon(PackedVector2Array(q), PackedColorArray([red, red, clr, clr]))
	if hud._touch >= 0:
		draw_circle(hud._origin, 118, Color(1, 1, 1, 0.13), true, -1, true)
		draw_arc(hud._origin, 118, 0, TAU, 48, Color(1, 1, 1, 0.45), 6, true)
		draw_circle(hud._knob, 48, Color(1, 1, 1, 0.6), true, -1, true)
	elif b.guide.show_hand:
		_hand()
	_offscreen(cam)


## Ozel gucun dolumu: duraklat dugmesinin altinda sinif renginde rozet.
func _special_badge(h: Hero) -> void:
	var c := Vector2(80, hud.badge_y)
	var k := 1.0 - h.special_cd / float(h.stats["special_cooldown"])
	draw_circle(c, 52, Color(0.09, 0.13, 0.12, 0.72), true, -1, true)
	draw_circle(c, 40, h.color if k >= 1.0 else h.color.darkened(0.45), true, -1, true)
	draw_arc(c, 46, -PI / 2, -PI / 2 + TAU * k, 40, Color("ffd23e") if k >= 1.0 else Color(1, 1, 1, 0.85), 9, true)
	var w := Color.WHITE
	match h.id:
		"warrior":
			draw_line(c + Vector2(-16, 18), c + Vector2(18, -20), w, 9, true)
			draw_line(c + Vector2(-18, 2), c + Vector2(0, 20), w, 7, true)
		"mage":
			var pts := PackedVector2Array()
			for i in 10:
				var a := -PI / 2 + i * PI / 5
				pts.append(c + Vector2(cos(a), sin(a)) * (25.0 if i % 2 == 0 else 11.0))
			draw_colored_polygon(pts, w)
		"ranger":
			draw_line(c + Vector2(-18, 18), c + Vector2(14, -14), w, 6, true)
			draw_colored_polygon(PackedVector2Array([c + Vector2(23, -23), c + Vector2(3, -17), c + Vector2(17, -3)]), w)


func _text(p: Vector2, s: String, z: int, col: Color, a: float) -> void:
	# Yazi hep tek boyda uretilir, buyume donusumle yapilir. Her boy icin yeni
	# harf dokusu uretmek oyunu anlik olarak takiltiyordu.
	const BASE := 48
	var o := Vector2(-_font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, BASE).x / 2, 0)
	draw_set_transform(p, 0.0, Vector2.ONE * (float(z) / BASE))
	draw_string_outline(_font, o, s, HORIZONTAL_ALIGNMENT_LEFT, -1, BASE, 13, Color(0.15, 0.08, 0.08, a))
	draw_string(_font, o, s, HORIZONTAL_ALIGNMENT_LEFT, -1, BASE, Color(col, a))
	draw_set_transform(Vector2.ZERO)


## Sonsuzluk isareti cizen parmak: "surukle" demek, yazisiz.
func _hand() -> void:
	var t := Time.get_ticks_msec() / 1000.0 * 2.2
	var c := Vector2(size.x / 2, size.y * 0.74)
	var path := PackedVector2Array()
	for i in 49:
		var a := TAU * i / 48
		path.append(c + Vector2(sin(a) * 190, sin(a * 2) * 70))
	draw_polyline(path, Color(1, 1, 1, 0.45), 12, true)
	var p := c + Vector2(sin(t) * 190, sin(t * 2) * 70)
	draw_circle(p, 58, Color(1, 1, 1, 0.3), true, -1, true)
	for pass_i in 2:
		var g := 7.0 if pass_i == 0 else 0.0
		var col := Color("4a3228") if pass_i == 0 else Color("ffe3c4")
		var d := Vector2(0.35, 1).normalized()
		draw_line(p, p + d * 100, col, 44 + g * 2, true)
		draw_circle(p, 22 + g, col, true, -1, true)
		draw_circle(p + d * 128, 58 + g, col, true, -1, true)
		draw_line(p + d * 120, p + d * 128 + Vector2(-66, -30), col, 34 + g * 2, true)
		draw_circle(p + d * 128 + Vector2(-66, -30), 17 + g, col, true, -1, true)


## Hedef ekran disindaysa kenarda yon oku.
func _offscreen(cam: Camera3D) -> void:
	var tg := hud.b.guide.target
	if tg == Vector3.INF:
		return
	var p := cam.unproject_position(tg)
	var r := Rect2(Vector2.ZERO, size).grow(-90)
	if r.has_point(p):
		return
	var q := p.clamp(r.position, r.end)
	var d := (p - size / 2).normalized()
	var n := Vector2(-d.y, d.x)
	draw_colored_polygon(PackedVector2Array([q + d * 56, q - d * 34 + n * 48, q - d * 34 - n * 48]), Color("4a3228"))
	draw_colored_polygon(PackedVector2Array([q + d * 42, q - d * 26 + n * 35, q - d * 26 - n * 35]), Color("ffd23e"))
