class_name Intro
extends CanvasLayer
## Acilis: yalnizca logo. Kalkan donerek kayip gelir, kiliclar caprazlanir, yazi oturur,
## uzerinden isik gecer ve logo menudeki yerine kayar. Yaklasik iki bucuk saniye; dokununca gecilir.

const SIZE := Vector2(1100, 676)
const HOLD := 2.15

static var _done := false
static var on := false   # oynarken menu kendi logosunu gizler

var _t := 0.0
var _box: Control
var _parts := {}
var _back: ColorRect
var _sparks: Sparks
var _hit := 0
var _leaving := false


static func wanted() -> bool:
	if _done or not SaveData.enabled:
		return false
	_done = true
	return true


static func _lang() -> String:
	return "tr" if TranslationServer.get_locale().begins_with("tr") else "en"


static func _image(id: String) -> TextureRect:
	var r := TextureRect.new()
	r.texture = load("res://assets/ui/%s.png" % id)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func logo() -> TextureRect:
	return _image("logo_" + _lang())


## Menudeki yeri; acilis da ayni yere iner.
static func logo_rect(view: Vector2, safe_top: float) -> Rect2:
	var w := minf(view.x * 0.56, 620.0)
	return Rect2((view.x - w) / 2, safe_top + 112, w, w * 0.614)


func _ready() -> void:
	layer = 50
	on = true
	var menu := get_parent() as Menu
	var v := get_viewport().get_visible_rect().size
	_back = ColorRect.new()
	_back.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in 4:
		_back.set_offset(side, -20.0 if side < 2 else 20.0)   # sarsintida kenar acilmasin
	_back.mouse_filter = Control.MOUSE_FILTER_STOP
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/intro_back.gdshader")
	m.set_shader_parameter("ratio", v.y / v.x)
	_back.material = m
	add_child(_back)
	_sparks = Sparks.new()
	add_child(_sparks)
	_box = Control.new()
	_box.size = SIZE
	_box.pivot_offset = Vector2.ZERO
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	_fit(v.x * 0.96, Vector2(v.x * 0.02, v.y * 0.43 - v.x * 0.295))
	for id: String in ["sword_l", "sword_r", "shield", _lang()]:
		var r := _image("intro_" + id)
		r.size = SIZE
		r.pivot_offset = {"shield": Vector2(550, 215), "sword_l": Vector2(550, 270), "sword_r": Vector2(550, 270)}.get(id, Vector2(550, 480))
		r.modulate.a = 0.0
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/intro_shine.gdshader")
		r.material = sm
		_box.add_child(r)
		_parts[id] = r
	if is_instance_valid(menu.mark):
		menu.mark.visible = false
	menu.ui.visible = false
	menu.set_process(false)   # menu arkada beklesin


func _fit(w: float, at: Vector2) -> void:
	_box.scale = Vector2.ONE * w / SIZE.x
	_box.position = at


func _input(ev: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	var tap := (ev is InputEventScreenTouch or ev is InputEventMouseButton or ev is InputEventKey) and ev.is_pressed()
	if tap and _t > 0.25:
		_leave()


static func _out(t: float, over := 1.4) -> float:
	var x := clampf(t, 0.0, 1.0) - 1.0
	return 1.0 + (over + 1.0) * x * x * x + over * x * x


func _process(dt: float) -> void:
	_t += minf(dt, 0.04)   # yuklenirken takilan kare animasyonu atlatmasin
	(_back.material as ShaderMaterial).set_shader_parameter("t", _t)
	if _leaving:
		return
	var sh: TextureRect = _parts["shield"]
	# Kalkan soldan kayarak gelir ve kendi ekseninde uc yarim tur doner.
	var k := clampf(_t / 0.75, 0.0, 1.0)
	var e := 1.0 - pow(1.0 - k, 3.0)
	sh.modulate.a = minf(_t * 8.0, 1.0)
	sh.position.x = lerpf(-1150.0, 0.0, e)
	var turn := cos((1.0 - e) * PI * 3.0)
	var side := maxf(absf(turn), 0.07)
	sh.scale = Vector2(side, 1.0) * (1.0 + 0.25 * (1.0 - e))
	sh.rotation = (1.0 - e) * -0.5
	(sh.material as ShaderMaterial).set_shader_parameter("dark", 0.55 * (1.0 - absf(turn)) + (0.35 if turn < 0.0 else 0.0))
	# Kiliclar arkadan savrularak caprazlanir.
	for i in 2:
		var sw: TextureRect = _parts["sword_l" if i == 0 else "sword_r"]
		var s := clampf((_t - 0.72 - i * 0.09) / 0.3, 0.0, 1.0)
		sw.modulate.a = minf(s * 5.0, 1.0)
		var o := _out(s, 1.8)
		sw.rotation = (1.0 - o) * (2.4 if i == 0 else -2.4)
		sw.scale = Vector2.ONE * lerpf(0.5, 1.0, o)
	# Yazi one dogru carpar.
	var w := clampf((_t - 1.08) / 0.32, 0.0, 1.0)
	var tx: TextureRect = _parts[_lang()]
	tx.modulate.a = minf(w * 4.0, 1.0)
	tx.scale = Vector2.ONE * lerpf(1.9, 1.0, _out(w, 1.1))
	for id: String in _parts:
		((_parts[id] as TextureRect).material as ShaderMaterial).set_shader_parameter("sweep", (_t - 1.42) / 0.5)
	if _hit == 0 and _t > 0.02:
		_hit = 1
		Sfx.play("swing")
	elif _hit == 1 and _t > 0.9:
		_hit = 2
		Sfx.play("upgrade")
		_burst(Vector2(550, 270), 26, 620.0)
	elif _hit == 2 and _t > 1.24:
		_hit = 3
		Sfx.play("boom")
		_burst(Vector2(550, 480), 54, 900.0)
	var shake := maxf(0.0, 1.0 - absf(_t - 1.33) / 0.12) * 9.0
	offset = Vector2(sin(_t * 95.0), cos(_t * 81.0)) * shake
	if _t > HOLD:
		_leave()


func _burst(at: Vector2, n: int, speed: float) -> void:
	_sparks.burst(_box.position + at * _box.scale.x, n, speed)


## Perde erir, logo menudeki yerine kayar.
func _leave() -> void:
	if _leaving:
		return
	_leaving = true
	offset = Vector2.ZERO
	var menu := get_parent() as Menu
	var to := logo_rect(get_viewport().get_visible_rect().size, menu._safe().x)
	for id: String in _parts:
		var r: TextureRect = _parts[id]
		r.position = Vector2.ZERO
		r.rotation = 0.0
		r.scale = Vector2.ONE
		r.modulate.a = 1.0
		(r.material as ShaderMaterial).set_shader_parameter("dark", 0.0)
		(r.material as ShaderMaterial).set_shader_parameter("sweep", -1.0)
	menu.ui.visible = true
	menu._wake(0.8)
	menu.set_process(true)
	var tw := create_tween().set_parallel()
	tw.tween_property(_back, "modulate:a", 0.0, 0.35)
	tw.tween_property(_sparks, "modulate:a", 0.0, 0.3)
	tw.tween_property(_box, "position", to.position, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_box, "scale", Vector2.ONE * to.size.x / SIZE.x, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.chain().tween_callback(func() -> void:
		on = false
		if is_instance_valid(menu.mark):
			menu.mark.visible = true
		menu._wake(0.3))
	tw.chain().tween_interval(0.1)
	tw.chain().tween_callback(queue_free)


## Demirden sicrayan kivilcimlar.
class Sparks extends Control:
	var _p: Array[Dictionary] = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func burst(at: Vector2, n: int, speed: float) -> void:
		for i in n:
			var a := i * 2.399
			var v := speed * (0.35 + 0.65 * fmod(i * 0.618, 1.0))
			_p.append({"at": at, "v": Vector2(cos(a), sin(a) * 0.7 - 0.25) * v, "t": 0.0, "life": 0.45 + 0.4 * fmod(i * 0.37, 1.0)})

	func _process(dt: float) -> void:
		if _p.is_empty():
			return
		for s in _p:
			s.t += dt
			s.v = s.v * exp(-2.2 * dt) + Vector2(0, 900.0 * dt)
			s.at += s.v * dt
		_p = _p.filter(func(s: Dictionary) -> bool: return s.t < s.life)
		queue_redraw()

	func _draw() -> void:
		for s in _p:
			var k: float = 1.0 - s.t / s.life
			draw_line(s.at, s.at - s.v * 0.035, Color(1.0, 0.55 + 0.4 * k, 0.2 + 0.5 * k, k), 2.0 + 6.0 * k, true)
