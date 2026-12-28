class_name StageMap
extends Control
## Haritanin bir bolgesi: kivrilan yol, bolum daireleri, yildizlar ve sandiklar.
## Asagidan yukari ilerler.

signal picked(n: int)
signal chest(i: int)

const STEP := 196.0
const HEAD := 330.0

var region := ""
var first := 1
var top := 0.0
var bottom := 0.0
var _press := Vector2.INF

static var _pics := {}      # susleme resimleri: bir kez cizilir


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	var ids: Array = (GameData.levels["regions"][region]["trees"] as Dictionary).keys()
	for id: String in ids + ["rock", "bush"]:
		if not _pics.has(id):
			var v := ModelView.make(id, 260)
			v.visible = false
			get_viewport().add_child(v)
			_pics[id] = v
			v.tree_exited.connect(func() -> void: _pics.erase(id))


func _at(i: float) -> Vector2:
	return Vector2(size.x * 0.5 + sin((first + i) * 1.02) * size.x * 0.29, size.y - bottom - HEAD - STEP * (i + 0.5))


func _chest_at(i: int) -> Vector2:
	return Vector2(size.x - 420 + i * 146, size.y - bottom - HEAD * 0.5 + 6)


func _gui_input(ev: InputEvent) -> void:
	if not (ev is InputEventMouseButton) or (ev as InputEventMouseButton).button_index != MOUSE_BUTTON_LEFT:
		return
	if ev.pressed:
		_press = ev.global_position
		return
	if ev.global_position.distance_to(_press) > 26.0:
		return
	var p: Vector2 = ev.position
	for i in int(GameData.levels["region_size"]):
		if p.distance_to(_at(i)) < 96.0 and first + i <= SaveData.unlocked():
			picked.emit(first + i)
			return
	for i in 3:
		if p.distance_to(_chest_at(i)) < 72.0:
			chest.emit(i)
			return


func _draw() -> void:
	var look: Dictionary = GameData.levels["regions"][region]
	var g := Color(look["grass"][1])
	draw_rect(Rect2(Vector2.ZERO, size), g)
	var rng := RandomNumberGenerator.new()
	rng.seed = first
	for i in 26:
		var p := Vector2(rng.randf() * size.x, rng.randf() * size.y)
		HudDraw.disc(self, p, rng.randf_range(60, 170), Color(Color(look["grass"][2 if i % 2 else 3]), 0.5))
	# Yol
	var n := int(GameData.levels["region_size"])
	var pts := PackedVector2Array()
	for k in range(-10, n * 8 + 6):
		var q := _at(k / 8.0)
		q.y = clampf(q.y, -20, size.y + 20)
		pts.append(q)
	draw_polyline(pts, Color(look["road"][0]).darkened(0.12), 92)
	draw_polyline(pts, Color(look["road"][1]), 74)
	draw_polyline(pts, Color(Color(look["road"][2]), 0.7), 34)
	# Suslemeler yoldan uzaga
	var trees: Array = (look["trees"] as Dictionary).keys()
	var snow := float(look["cap"]) > 0.0
	for k in 34:
		var y := size.y * (k + rng.randf()) / 34.0
		var at := (size.y - bottom - HEAD - y) / STEP - 0.5
		var road := _at(at).x
		var x := rng.randf_range(70, size.x - 70)
		if absf(x - road) < 210 or (y > size.y - bottom - HEAD - 40 and y < size.y - bottom + 60):
			continue
		var id: String = trees[rng.randi() % trees.size()] if k % 5 else ["rock", "bush"][rng.randi() % 2]
		var s := rng.randf_range(150, 230) if k % 5 else 110.0
		HudDraw.disc(self, Vector2(x, y + s * 0.3), s * 0.24, Color(0, 0, 0.1, 0.16))
		draw_texture_rect((_pics[id] as ModelView).texture, Rect2(x - s / 2, y - s / 2, s, s), false, Color(0.82, 0.95, 1.25) if snow else Color.WHITE)
	_header(look)
	var open := SaveData.unlocked()
	for i in n:
		_stage(first + i, _at(i), open)


func _header(look: Dictionary) -> void:
	var y := size.y - bottom - HEAD * 0.5
	var r := Rect2(24, y - 104, size.x - 48, 214)
	draw_style_box(UiKit.style(Color(look["color"]).darkened(0.1), 44, 14), r)
	_text(Vector2(64, y - 14), tr(region), 58, Color.WHITE, false)
	Icon.paint(self, "star", Vector2(90, y + 48), 32, Color("ffd23e"))
	_text(Vector2(134, y + 66), "%d/%d" % [SaveData.region_stars(region), 3 * int(GameData.levels["region_size"])], 48, Color.WHITE, false)
	for i in 3:
		var st := SaveData.chest_state(region, i)
		var c := _chest_at(i)
		HudDraw.disc(self, c + Vector2(0, 6), 64, UiKit.INK)
		HudDraw.disc(self, c, 58, [Color("8d8096"), Color("ffbf2b"), Color("6b5f74")][st])
		Icon.paint(self, "check" if st == 2 else "chest", c + Vector2(0, -8), 38, Color.WHITE if st < 2 else Color("b7a9c2"))
		if st < 2:
			_text(c + Vector2(0, 52), str(int(GameData.modes["chests"]["stars"][i])), 34, Color.WHITE)


func _stage(n: int, p: Vector2, open: int) -> void:
	var boss := (GameData.levels["campaign"][n - 1]["boss"] as String).begins_with("boss")
	var r := 82.0 if boss else 66.0
	var on := n == SaveData.last
	var stars := int(SaveData.stars.get("level_%02d" % n, 0))
	var col := Color("9c93a6")
	if n <= open:
		col = Color("e8573f") if boss else (UiKit.YELLOW if n == open and stars == 0 else UiKit.GREEN)
	if on:
		HudDraw.disc(self, p + Vector2(0, 4), r + 24, Color(1, 1, 1, 0.85))
	HudDraw.disc(self, p + Vector2(0, 12), r + 6, UiKit.INK)
	HudDraw.disc(self, p, r + 6, UiKit.INK)
	HudDraw.disc(self, p, r - 1, col)
	HudDraw.disc(self, p + Vector2(0, -r * 0.3), r * 0.62, Color(1, 1, 1, 0.16))
	if n > open:
		Icon.paint(self, "lock", p, r * 0.5, Color("e4dcea"))
	elif boss:
		Icon.paint(self, "skull", p + Vector2(0, -4), r * 0.62)
	else:
		_text(p + Vector2(0, 24), str(n), 68, Color.WHITE)
	if n <= open and stars > 0:
		for i in 3:
			var c := p + Vector2((i - 1) * 46, r + (16 if i == 1 else 8))
			Icon.paint(self, "star", c, 27, UiKit.INK)
			Icon.paint(self, "star", c, 20, Color("ffd23e") if i < stars else Color("8d8096"))
	if int(SaveData.stars.get("level_%02dh" % n, 0)) > 0:
		HudDraw.disc(self, p + Vector2(r * 0.8, -r * 0.7), 27, UiKit.INK)
		Icon.paint(self, "flame", p + Vector2(r * 0.8, -r * 0.7), 20, Color("ff7a35"))


func _text(p: Vector2, t: String, z: int, col: Color, center := true) -> void:
	var f := Hud.bold_font()
	var o := p - Vector2(f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x / 2 if center else 0.0, 0)
	draw_string_outline(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, z, int(z * 0.26), UiKit.INK)
	draw_string(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, z, col)
