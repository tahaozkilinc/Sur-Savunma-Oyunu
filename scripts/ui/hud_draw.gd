class_name HudDraw
extends Control
## Dunya ustu 2D cizimler: can barlari, hasar sayilari, joystick, ogretici parmak.

var hud: Hud
var _font: Font
var _warm := 3

# Daireler hazir dokudan cizilir: her karede cokgen uretmek telefonda pahali.
static var _disc: ImageTexture
static var _ring: ImageTexture


static func _circle_tex(inner: float) -> ImageTexture:
	const N := 128
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var d := Vector2(x + 0.5 - N / 2.0, y + 0.5 - N / 2.0).length()
			var a := clampf(N / 2.0 - 1.0 - d, 0.0, 1.0) * (clampf(d - inner * N / 2.0 + 0.5, 0.0, 1.0) if inner > 0.0 else 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _textures() -> void:
	if _disc == null:
		_disc = _circle_tex(0.0)
		_ring = _circle_tex(0.88)


## Baska denetimlerin de kullandigi hazir daire.
static func disc(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	_textures()
	ci.draw_texture_rect(_disc, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, col)


func _dot(c: Vector2, r: float, col: Color, tex := _disc) -> void:
	draw_texture_rect(tex, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, col)


func _ready() -> void:
	_textures()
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
		if e.hp < e.max_hp and not e.dead and e != hud.b.enemies.boss:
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
			_bar(cam.unproject_position(b.hero.position + Vector3.UP * 2.25), 90, 14, b.hero.hp / b.hero.max_hp, Color("6fe06a"))
	elif not b.over:
		var c := cam.unproject_position(Hero.HOME + Vector3.UP * 1.0)
		_dot(c, 62, Color(0.1, 0.13, 0.16, 0.65))
		draw_arc(c, 62, -PI / 2, -PI / 2 + TAU * (1.0 - b.hero.respawn / float(b.hero.stats["respawn_time"])), 40, Color("5fb4ff"), 12, true)
		_text(c + Vector2(0, 22), str(ceili(b.hero.respawn)), 64, Color.WHITE, 1.0)
	for e in b.fx.texts:
		var l: float = e["l"]
		_queue(cam.unproject_position(e["p"]), e["s"], int(e["z"] * (1.0 + clampf(l - 0.55, 0, 1) * 3.0)), e["c"], clampf(l * 4.0, 0, 1))
	_flush()
	_grow_buttons(cam)
	if hud._hurt > 0.0:
		var a := hud._hurt * 0.35
		var red := Color(1, 0.1, 0.05, a)
		var clr := Color(1, 0.1, 0.05, 0)
		var s := size
		for q: Array in [[Vector2(0, 0), Vector2(s.x, 0), Vector2(s.x, 220), Vector2(0, 220)], [Vector2(0, s.y), Vector2(s.x, s.y), Vector2(s.x, s.y - 220), Vector2(0, s.y - 220)]]:
			draw_polygon(PackedVector2Array(q), PackedColorArray([red, red, clr, clr]))
	if hud._touch >= 0:
		_dot(hud._origin, 118, Color(1, 1, 1, 0.13))
		_dot(hud._origin, 120, Color(1, 1, 1, 0.45), _ring)
		_dot(hud._knob, 48, Color(1, 1, 1, 0.6))
	elif b.guide.show_hand:
		_hand()
	_offscreen(cam)


## Kule yukseltme dugmeleri: [yer, BuildPad]. Cizerken doldurulur, dokunurken okunur.
var _grow: Array[Array] = []
static var _pill_on: StyleBoxFlat
static var _pill_off: StyleBoxFlat
const PILL := Vector2(176, 78)


func _grow_buttons(cam: Camera3D) -> void:
	var b := hud.b
	_grow.clear()
	if b.over:
		return
	if _pill_on == null:
		_pill_on = UiKit.style(UiKit.GREEN, 38, 9)
		_pill_off = UiKit.style(Color(0.16, 0.18, 0.22, 0.8), 30, 0)
		_pill_off.set_border_width_all(0)
	var area := Rect2(Vector2(105, 330), size - Vector2(210, 330 + 90))
	var far: BuildPad = null
	var t := Time.get_ticks_msec() / 1000.0
	for p in b.pads:
		if not p.can_grow():
			continue
		var at := cam.unproject_position(p.position) + Vector2(0, 34)
		var can := b.gold >= p.cost()
		if area.grow(60).has_point(at):
			_pill(_clear(at), p, can, t)
		elif can and (far == null or p.cost() < far.cost()):
			far = p
	# Ekran disindakilerden en ucuzu kenarda durur; dugmeler ust uste binmez.
	if far:
		var at := _clear(cam.unproject_position(far.position) + Vector2(0, 34))
		for g in _grow:
			if absf(at.x - g[0].x) < PILL.x and absf(at.y - g[0].y) < PILL.y + 10:
				at.y = g[0].y - PILL.y - 14
		_pill(at, far, true, t)
	_flush()


## Dugmeyi ekranin icinde ve ozel vurus dugmesinin disinda tutar.
func _clear(at: Vector2) -> Vector2:
	at = at.clamp(Vector2(105, 330), size - Vector2(105, 90))
	var special := Rect2(hud.special.position - Vector2(1, 1) * (SpecialButton.R * 1.25 + 95.0), Vector2(900, 900))
	if special.has_point(at):
		at.y = special.position.y
	return at


func _pill(at: Vector2, p: BuildPad, can: bool, t: float) -> void:
	var k := 1.0 + 0.05 * sin(t * 6.0) if can else 0.72
	var s := PILL * k
	var r := Rect2(at - s / 2, s)
	draw_style_box(_pill_on if can else _pill_off, r)
	if can:
		_grow.append([at, p])
		if hud.b.upgrades == 0:
			_queue(at + Vector2(0, 92), tr("TAP"), 46, Color("fff3d2"), 1.0)
	else:
		# Altin biriktikce dolan cubuk.
		var f := clampf(float(hud.b.gold) / p.cost(), 0.0, 1.0)
		draw_rect(Rect2(r.position + Vector2(16, s.y - 13), Vector2((s.x - 32) * f, 6)), Color("ffd23e"))
	var a := at + Vector2(-s.x * 0.30, -4 * k)
	var c := Color.WHITE if can else Color(1, 1, 1, 0.55)
	draw_colored_polygon(PackedVector2Array([a + Vector2(0, -24) * k, a + Vector2(24, 2) * k, a + Vector2(10, 2) * k, a + Vector2(10, 22) * k, a + Vector2(-10, 22) * k, a + Vector2(-10, 2) * k, a + Vector2(-24, 2) * k]), c)
	_queue(at + Vector2(s.x * 0.14, 12 * k), str(p.cost()), int(50 * k), Color("fff0b0") if can else Color("d8cfc0"), 1.0)


## Dokunulan yerde yukseltilebilir kule varsa yukseltir.
func tap(at: Vector2) -> bool:
	var best: BuildPad = null
	var bd := 125.0
	for g in _grow:
		# Dugme ya da ustundeki kulenin govdesi.
		var d := minf(at.distance_to(g[0]), at.distance_to(g[0] + Vector2(0, -105)))
		if d < bd:
			bd = d
			best = g[1]
	return best != null and best.grow()


## Yazi hep tek boyda uretilir, buyume donusumle yapilir. Her boy icin yeni
## harf dokusu uretmek oyunu anlik olarak takiltiyordu.
const BASE := 48
var _items: Array[Array] = []
var _widths := {}


func _queue(p: Vector2, s: String, z: int, col: Color, a: float) -> void:
	if not _widths.has(s):
		if _widths.size() > 600:
			_widths.clear()
		_widths[s] = _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, BASE).x / 2
	_items.append([p, s, float(z) / BASE, Color(col, a), Vector2(-_widths[s], 0)])


## Once tum kenarliklar, sonra tum yazilar: iki toplu cizim.
func _flush() -> void:
	for i in _items:
		draw_set_transform(i[0], 0.0, Vector2.ONE * i[2])
		draw_string_outline(_font, i[4], i[1], HORIZONTAL_ALIGNMENT_LEFT, -1, BASE, 13, Color(0.15, 0.08, 0.08, (i[3] as Color).a))
	for i in _items:
		draw_set_transform(i[0], 0.0, Vector2.ONE * i[2])
		draw_string(_font, i[4], i[1], HORIZONTAL_ALIGNMENT_LEFT, -1, BASE, i[3])
	_items.clear()
	draw_set_transform(Vector2.ZERO)


func _text(p: Vector2, s: String, z: int, col: Color, a: float) -> void:
	_queue(p, s, z, col, a)
	_flush()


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
	_dot(p, 58, Color(1, 1, 1, 0.3))
	for pass_i in 2:
		var g := 7.0 if pass_i == 0 else 0.0
		var col := Color("4a3228") if pass_i == 0 else Color("ffe3c4")
		var d := Vector2(0.35, 1).normalized()
		draw_line(p, p + d * 100, col, 44 + g * 2, true)
		_dot(p, 22 + g, col)
		_dot(p + d * 128, 58 + g, col)
		draw_line(p + d * 120, p + d * 128 + Vector2(-66, -30), col, 34 + g * 2, true)
		_dot(p + d * 128 + Vector2(-66, -30), 17 + g, col)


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
