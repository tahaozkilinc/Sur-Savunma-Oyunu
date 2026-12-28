class_name Hud
extends CanvasLayer
## Altin, dalga, joystick, dunya ustu cizimler ve sonuc ekrani.

static var _bold: FontVariation

var b: Battle
var _root: Control
var _draw: HudDraw
var _gold: Label
var _gold_box: PanelContainer
var _wave: Label
var badge_y := 200.0
var _bump := 0.0
var _hurt := 0.0
var _touch := -1
var _origin := Vector2.ZERO
var _knob := Vector2.ZERO
var _fps: Label
var _pause: Control
var _shown := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_draw = HudDraw.new()
	_draw.hud = self
	_draw.set_anchors_preset(Control.PRESET_FULL_RECT)
	_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_draw)
	var top := _safe_top()
	_gold_box = PanelContainer.new()
	_gold_box.add_theme_stylebox_override("panel", box(Color(0.09, 0.13, 0.12, 0.72), 44, 22))
	_gold_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_gold_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_gold_box.position = Vector2(-28, top)
	_gold_box.offset_right = -28
	_gold_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_gold_box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_gold_box.add_child(row)
	var icon := CoinIcon.new()
	icon.custom_minimum_size = Vector2(66, 66)
	row.add_child(icon)
	_gold = label("0", 64)
	_gold.custom_minimum_size.x = 90
	row.add_child(_gold)
	_wave = label("", 44)
	_wave.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_wave.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_wave.position.y = top + 8
	_wave.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(_wave)
	var p := button("II", Color(0.09, 0.13, 0.12, 0.72))
	p.custom_minimum_size = Vector2(104, 96)
	p.position = Vector2(28, top)
	p.pressed.connect(func() -> void: _set_pause(true))
	_root.add_child(p)
	badge_y = top + 172
	_fps = label("", 34)
	_fps.position = Vector2(150, top + 104)
	_root.add_child(_fps)


func _safe_top() -> float:
	if OS.has_feature("web"):
		return 26.0
	var win := DisplayServer.window_get_size()
	var safe := DisplayServer.get_display_safe_area()
	if not OS.has_feature("mobile") or win.y <= 0:
		return 30.0
	return 30.0 + safe.position.y * get_viewport().get_visible_rect().size.y / win.y


static func box(col: Color, radius := 40, pad := 26) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.3
	s.content_margin_bottom = pad * 0.3
	return s


static func bold_font() -> Font:
	if _bold == null:
		_bold = FontVariation.new()
		_bold.base_font = load("res://assets/baloo2.ttf")
		_bold.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 800}
	return _bold


static func label(t: String, size: int, col := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", bold_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.12, 0.14, 0.85))
	l.add_theme_constant_override("outline_size", int(size * 0.22))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func button(t: String, col: Color) -> Button:
	var bt := Button.new()
	bt.text = t
	bt.focus_mode = Control.FOCUS_NONE
	bt.custom_minimum_size = Vector2(620, 130)
	bt.add_theme_font_override("font", bold_font())
	bt.add_theme_font_size_override("font_size", 52)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		bt.add_theme_color_override(c, Color.WHITE)
	for st: String in ["normal", "hover", "pressed"]:
		var s := box(col.darkened(0.15) if st == "pressed" else col, 40)
		if col.a > 0.9:
			s.border_width_bottom = 10
			s.border_color = col.darkened(0.3)
		bt.add_theme_stylebox_override(st, s)
	return bt


func prewarm() -> void:
	# Kenar karartmasi: tek kucuk doku, sahneye derinlik verir.
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
	gr.colors = PackedColorArray([Color(0.05, 0.1, 0.2, 0), Color(0.05, 0.1, 0.2, 0), Color(0.05, 0.1, 0.2, 0.34)])
	var tx := GradientTexture2D.new()
	tx.gradient = gr
	tx.fill = GradientTexture2D.FILL_RADIAL
	tx.fill_from = Vector2(0.5, 0.5)
	tx.fill_to = Vector2(1.0, 1.0)
	tx.width = 64
	tx.height = 64
	var v := TextureRect.new()
	v.texture = tx
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.stretch_mode = TextureRect.STRETCH_SCALE
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(v)
	_root.move_child(v, 0)


func gold_bump() -> void:
	_bump = 1.0


func hurt_flash() -> void:
	_hurt = 1.0


func wave_started() -> void:
	_wave.pivot_offset = _wave.size / 2
	_wave.scale = Vector2.ONE * 1.6
	create_tween().tween_property(_wave, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func tick(dt: float) -> void:
	if b.gold != _shown:
		_shown = b.gold
		_gold.text = str(b.gold)
	_bump = maxf(_bump - dt * 5.0, 0.0)
	_gold_box.pivot_offset = _gold_box.size * Vector2(1, 0.5)
	_gold_box.scale = Vector2.ONE * (1.0 + _bump * 0.1)
	_hurt = maxf(_hurt - dt * 2.5, 0.0)
	_wave.text = "%s %d/%d" % [tr("WAVE"), b.wave, b.wave_count()] if b.wave > 0 else ""
	_fps.text = "%d FPS  %d%%" % [Engine.get_frames_per_second(), int(Quality.STEPS[Quality.step] * 100)] if GameData.show_fps else ""
	_draw.queue_redraw()


func _unhandled_input(ev: InputEvent) -> void:
	if get_tree().paused or b.bot:
		return
	if ev is InputEventScreenTouch:
		var t := ev as InputEventScreenTouch
		if t.pressed and _touch < 0:
			_press(t.index, t.position)
		elif not t.pressed and t.index == _touch:
			_release()
	elif ev is InputEventScreenDrag and (ev as InputEventScreenDrag).index == _touch:
		_drag((ev as InputEventScreenDrag).position)
	elif ev is InputEventMouseButton and ev.device != InputEvent.DEVICE_ID_EMULATION:
		var m := ev as InputEventMouseButton
		if m.button_index == MOUSE_BUTTON_LEFT:
			if m.pressed:
				_press(100, m.position)
			elif _touch == 100:
				_release()
	elif ev is InputEventMouseMotion and _touch == 100:
		_drag((ev as InputEventMouseMotion).position)


func _press(i: int, p: Vector2) -> void:
	_touch = i
	_origin = p
	_knob = p


func _drag(p: Vector2) -> void:
	_knob = p
	var v := p - _origin
	const R := 110.0
	# Parmak halkanin disina cikinca halka parmagi izler, yon degistirmek kolay kalir.
	if v.length() > R:
		_origin = p - v.normalized() * R
		v = p - _origin
	b.hero.move = v / R if v.length() > 14.0 else Vector2.ZERO


func _release() -> void:
	_touch = -1
	b.hero.move = Vector2.ZERO


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and b and _touch >= 0:
		_release()


func _panel() -> VBoxContainer:
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.08, 0.1, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(c)
	var pc := PanelContainer.new()
	var s := box(Color("fbf1dc"), 60, 60)
	s.content_margin_top = 50
	s.content_margin_bottom = 60
	s.border_width_bottom = 16
	s.border_color = Color("d9b98a")
	pc.add_theme_stylebox_override("panel", s)
	c.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 26)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	pc.add_child(v)
	pc.set_meta("dim", dim)
	v.set_meta("dim", dim)
	return v


func _title(v: VBoxContainer, t: String, size := 66) -> void:
	var l := label(t, size, Color("4a3228"))
	l.add_theme_constant_override("outline_size", 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 700
	v.add_child(l)


func _set_pause(on: bool) -> void:
	if on and (b.over or _pause):
		return
	get_tree().paused = on
	if _pause:
		_pause.queue_free()
		_pause = null
	if not on:
		return
	_release()
	var v := _panel()
	_pause = v.get_meta("dim")
	_title(v, tr("PAUSED"))
	var items := [
		["RESUME", Color("4fae5a"), func() -> void: _set_pause(false)],
		["RESTART", Color("d98a3a"), _restart],
		["HEROES", Color("8a5fd0"), _to_menu],
		["LANGUAGE", Color("4b86cf"), func() -> void:
			TranslationServer.set_locale("en" if TranslationServer.get_locale().begins_with("tr") else "tr")
			SaveData.locale = TranslationServer.get_locale().left(2)
			SaveData.store()
			_reopen()],
		["FPS_ON" if GameData.show_fps else "FPS_OFF", Color("8a8f98"), func() -> void:
			GameData.show_fps = not GameData.show_fps
			_reopen()],
	]
	for it: Array in items:
		var bt := button(tr(it[0]), it[1])
		bt.pressed.connect(it[2], CONNECT_DEFERRED)
		v.add_child(bt)


func _reopen() -> void:
	_set_pause(false)
	_set_pause(true)


func _to_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file.call_deferred("res://scenes/menu.tscn")


func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene.call_deferred()


func show_result(won: bool, stars: int, ember: int) -> void:
	_release()
	await get_tree().create_timer(1.6).timeout
	var v := _panel()
	var row := StarRow.new()
	row.stars = stars
	row.custom_minimum_size = Vector2(700, 210)
	if won:
		v.add_child(row)
	_title(v, tr("WIN" if won else "LOSE"))
	_title(v, "%s %d:%02d\n%s %d\n%s %d%%" % [tr("STAT_TIME"), int(b.time) / 60, int(b.time) % 60,
		tr("STAT_KILLS"), b.kills, tr("STAT_WALL"), roundi(b.wall.hp / b.wall.max_hp * 100)], 46)
	var er := HBoxContainer.new()
	er.alignment = BoxContainer.ALIGNMENT_CENTER
	er.add_theme_constant_override("separation", 14)
	var ei := EmberIcon.new()
	ei.custom_minimum_size = Vector2(70, 70)
	er.add_child(ei)
	er.add_child(label("+%d" % ember, 62, Color("ffb24a")))
	v.add_child(er)
	var hb := button(tr("HEROES"), Color("4b86cf"))
	hb.pressed.connect(_to_menu)
	v.add_child(hb)
	var bt := button(tr("AGAIN"), Color("4fae5a"))
	bt.pressed.connect(_restart)
	v.add_child(bt)


## Kor: alev bicimli kalici para simgesi.
class EmberIcon:
	extends Control
	func _draw() -> void:
		var c := size / 2
		var r := minf(c.x, c.y)
		for l: Array in [[1.0, Color("d9402a")], [0.72, Color("ff8a2b")], [0.42, Color("ffe27a")]]:
			var pts := PackedVector2Array()
			for i in 24:
				var a := TAU * i / 24
				var k: float = r * float(l[0])
				var up := maxf(-cos(a + PI), 0.0)
				pts.append(c + Vector2(sin(a) * k * 0.78 * (1.0 - up * up * 0.45), r * (1.0 - float(l[0])) * 0.7 - cos(a) * k * (0.72 + up * 0.28) + r * 0.05))
			draw_colored_polygon(pts, l[1])


class CoinIcon:
	extends Control
	func _draw() -> void:
		var c := size / 2
		var r := minf(c.x, c.y)
		draw_circle(c, r, Color("c9761a"), true, -1, true)
		draw_circle(c, r * 0.9, Color("ffc02e"), true, -1, true)
		draw_circle(c, r * 0.68, Color("f0a21f"), true, -1, true)
		var k := r * 0.42
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k), c + Vector2(k * 0.8, 0), c + Vector2(0, k), c + Vector2(-k * 0.8, 0)]), Color("fff0b0"))


class StarRow:
	extends Control
	var stars := 0
	var _t := 0.0

	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()

	func _star(c: Vector2, r: float, col: Color) -> void:
		var pts := PackedVector2Array()
		for i in 10:
			var a := -PI / 2 + i * PI / 5
			pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.5))
		draw_colored_polygon(pts, col)

	func _draw() -> void:
		for i in 3:
			var c := Vector2(size.x / 2 + (i - 1) * 215, size.y / 2 + (0 if i == 1 else 22))
			var r := 112.0 if i == 1 else 92.0
			_star(c, r, Color("d8c6a4"))
			if i < stars:
				var k := clampf((_t - 0.25 - i * 0.3) * 4.0, 0.0, 1.0)
				k = k + sin(k * PI) * 0.35
				if k > 0.01:
					_star(c, r * k, Color("e8941a"))
					_star(c, r * k * 0.86, Color("ffc93c"))
