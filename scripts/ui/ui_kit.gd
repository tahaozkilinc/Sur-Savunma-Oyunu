class_name UiKit
extends RefCounted
## Menu ve savas arayuzunun ortak gorunumu: kalin kenarli oyun dugmeleri, kartlar.

const INK := Color("3a2740")
const PAPER := Color("fdf3dd")
const SAND := Color("ecdcb8")
const YELLOW := Color("ffbf2b")
const GREEN := Color("4fb85a")
const PURPLE := Color("7a4fd0")


static func style(col: Color, radius := 34, lip := 12, edge := INK) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(radius)
	s.set_border_width_all(5)
	s.border_width_bottom = lip
	s.border_color = edge
	s.set_content_margin_all(20)
	s.content_margin_bottom = 20 + lip * 0.5
	s.anti_aliasing_size = 1.2
	return s


static func text(t: String, px: int, col := INK, outline := 0) -> Label:
	var l := Hud.label(t, px, col)
	l.add_theme_constant_override("outline_size", outline)
	l.add_theme_color_override("font_outline_color", INK)
	return l


static func wrap(l: Label, center := false) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func button(t: String, col: Color, px := 50, size := Vector2(0, 120)) -> Button:
	var bt := Button.new()
	bt.text = t
	bt.focus_mode = Control.FOCUS_NONE
	bt.custom_minimum_size = size
	bt.add_theme_font_override("font", Hud.bold_font())
	bt.add_theme_font_size_override("font_size", px)
	bt.add_theme_constant_override("outline_size", int(px * 0.24))
	bt.add_theme_color_override("font_outline_color", INK)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		bt.add_theme_color_override(c, Color.WHITE)
	paint(bt, col)
	bt.pressed.connect(Sfx.play.bind("tap"))
	bt.button_down.connect(func() -> void:
		bt.pivot_offset = bt.size / 2
		bt.scale = Vector2.ONE * 0.95)
	bt.button_up.connect(func() -> void:
		bt.create_tween().tween_property(bt, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	return bt


## Dugme rengi; ust parlaklik seridi ayri bir panel olarak eklenir.
static func paint(bt: Button, col: Color) -> void:
	for st: String in ["normal", "hover", "pressed", "disabled"]:
		var s := style(col.darkened(0.12) if st == "pressed" else col)
		s.content_margin_top = 8
		s.content_margin_bottom = 16
		bt.add_theme_stylebox_override(st, s)
	var g: Panel = bt.get_node_or_null("Parlak")
	if g == null:
		g = Panel.new()
		g.name = "Parlak"
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		g.set_anchors_preset(Control.PRESET_TOP_WIDE)
		g.offset_left = 14
		g.offset_right = -14
		g.offset_top = 10
		g.offset_bottom = 34
		bt.add_child(g)
	var gs := StyleBoxFlat.new()
	gs.bg_color = Color(1, 1, 1, 0.22)
	gs.set_corner_radius_all(14)
	g.add_theme_stylebox_override("panel", gs)


static func card(col := PAPER, radius := 34, lip := 12) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style(col, radius, lip))
	return p


## Renkli kare icinde simge.
static func badge(icon: String, px: float, col: Color) -> PanelContainer:
	var p := card(col, int(px * 0.26), 9)
	(p.get_theme_stylebox("panel") as StyleBoxFlat).set_content_margin_all(px * 0.15)
	p.custom_minimum_size = Vector2(px, px)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(Icon.make(icon, px * 0.6))
	return p


## Degistiricileri okunur satira cevirir: "Hasar +%12, Kritik +%4".
static func describe(cfg: Dictionary, k: float) -> String:
	var out := PackedStringArray()
	var tr_mode := TranslationServer.get_locale().begins_with("tr")
	for group: String in ["mul", "add"]:
		var d: Dictionary = cfg.get(group, {})
		for s: String in d:
			var v := float(d[s]) * k
			var t := ""
			if group == "add" and s in ["heal_kill", "start_gold", "shots"]:
				t = String.num(snappedf(absf(v), 0.1)).trim_suffix(".0")
			else:
				t = String.num(snappedf(absf(v) * 100.0, 0.1)).trim_suffix(".0")
				t = "%" + t if tr_mode else t + "%"
			out.append("%s %s%s" % [TranslationServer.translate("S_" + s), "-" if v < 0.0 else "+", t])
	return ", ".join(out)


class Pips:
	extends Control
	var n := 3
	var on := 0
	var col := Color("ffab2e")

	func _init(total: int, filled: int, color := Color("ffab2e")) -> void:
		n = total
		on = filled
		col = color
		custom_minimum_size = Vector2(0, 18)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := minf(size.x / n, 46.0)
		var x0 := (size.x - w * n) / 2
		for i in n:
			var r := Rect2(x0 + i * w + 3, 2, w - 6, size.y - 4)
			draw_rect(r, INK)
			draw_rect(r.grow(-3), col if i < on else Color("bba98a"))


## Efekt ve muzik seviyesi cubuklari. song(): o an calmasi gereken parca.
static func sound_rows(v: BoxContainer, song: Callable) -> void:
	for k: String in ["music", "sound"]:
		var s := VolumeBar.new()
		s.value = SaveData.get(k)
		s.icon = "note" if k == "music" else "speaker"
		s.label = TranslationServer.translate(k.to_upper())
		s.custom_minimum_size = Vector2(0, 118)
		s.moved.connect(func(x: float) -> void:
			if k == "music":
				Sfx.set_music(x, song.call())
			else:
				SaveData.sound = x
				Sfx.play("coin"))
		s.released.connect(SaveData.store)
		v.add_child(s)


## Parmakla suruklenen ses cubugu. Simgeye dokununca susar ya da geri acilir.
class VolumeBar:
	extends Control
	signal moved(x: float)
	signal released
	const LEFT := 116.0
	const RIGHT := 36.0
	var value := 0.8
	var icon := ""
	var label := ""
	var _hold := false
	var _back := 0.8
	var _ic: Icon

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		_ic = Icon.make(icon, 76, INK)
		_ic.position = Vector2(8, 20)
		_ic.size = Vector2(76, 76)
		_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_ic)
		_show()

	func _show() -> void:
		_ic.modulate.a = 1.0 if value > 0.0 else 0.35
		queue_redraw()

	func _put(x: float) -> void:
		x = snappedf(clampf(x, 0.0, 1.0), 0.05)
		if x == value:
			return
		value = x
		_show()
		moved.emit(x)

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed and ev.position.x < LEFT - 20.0:
				if value > 0.0:
					_back = value
				_put(0.0 if value > 0.0 else _back)
				released.emit()
			elif ev.pressed:
				_hold = true
				_put(_at(ev.position.x))
			elif _hold:
				_hold = false
				released.emit()
			accept_event()
		elif ev is InputEventMouseMotion and _hold:
			_put(_at(ev.position.x))
			accept_event()

	func _at(x: float) -> float:
		return (x - LEFT) / (size.x - LEFT - RIGHT)

	func _draw() -> void:
		var w := size.x - LEFT - RIGHT
		var f := Hud.bold_font()
		draw_string(f, Vector2(LEFT, 38), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, INK)
		draw_string(f, Vector2(LEFT, 38), "%d%%" % roundi(value * 100.0), HORIZONTAL_ALIGNMENT_RIGHT, w, 38, Color("8a6a4f"))
		draw_style_box(Hud.box(INK, 20), Rect2(LEFT - 6, 58, w + 12, 40))
		draw_style_box(Hud.box(Color("d8c6a0"), 14), Rect2(LEFT, 64, w, 28))
		if value > 0.0:
			draw_style_box(Hud.box(Color("ffb12e"), 14), Rect2(LEFT, 64, maxf(w * value, 28.0), 28))
		var c := Vector2(LEFT + w * value, 78)
		draw_circle(c, 33, INK)
		draw_circle(c, 26, Color("fff6e0"))
