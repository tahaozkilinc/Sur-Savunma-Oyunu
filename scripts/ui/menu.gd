class_name Menu
extends Node3D
## Karakter secimi ve kalici guclendirme ekrani.

const SPACING := 7.0

var _index := 0
var _order: Array
var _heroes: Array[HeroModel] = []
var _cam: Camera3D
var _cam_x := 0.0
var _spin := 0.0
var _drag := -1
var _drag_from := Vector2.ZERO
var _swiped := false
var _root: Control
var _ember: Label
var _name: Label
var _level: Label
var _desc: Label
var _special: Label
var _tabs: Array[Button] = []
var _rows := {}
var _mastery: Array[Label] = []
var _panel_style: StyleBoxFlat
var _panel: PanelContainer


func _ready() -> void:
	_order = GameData.heroes["order"]
	_index = maxi(_order.find(SaveData.hero), 0)
	_stage()
	_ui()
	_select(_index, true)
	add_child(Quality.new())


# ------------------------------------------------------------- 3D sahne
func _stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("bfe6f2")
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	for i in _order.size():
		var x := i * SPACING
		var col := Color(GameData.heroes[_order[i]]["color"])
		var k := MeshKit.new()
		k.lathe(MeshKit.at(x, 0, 0), [Vector2(1.75, -0.75), Vector2(1.7, -0.2), Vector2(1.55, -0.12), Vector2(0, -0.12)], 28, Color("8f8d99"))
		k.lathe(MeshKit.at(x, 0, 0), [Vector2(1.5, -0.14), Vector2(1.46, 0), Vector2(1.3, 0.0), Vector2(0, 0.0)], 28, Color("c9c5cf"))
		k.lathe(MeshKit.at(x, 0, 0), [Vector2(1.36, -0.02), Vector2(1.36, 0.02), Vector2(1.18, 0.02), Vector2(1.18, -0.02)], 28, Color(col.lightened(0.15), 0.5))
		var pod := MeshInstance3D.new()
		pod.mesh = k.build(0.12)
		pod.material_override = load("res://models/toon_material.tres")
		add_child(pod)
		var h := HeroModel.create(GameData.heroes[_order[i]]["model"])
		h.position.x = x
		add_child(h)
		_heroes.append(h)
	# Arka plan: cayir, agaclar, fener kulesi.
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(120, 60)
	g.mesh = pm
	g.position = Vector3(7, -0.75, -14)
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.albedo_color = Color("7fcb62")
	g.material_override = gm
	add_child(g)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var leaf := (load("res://models/toon_material.tres") as ShaderMaterial).duplicate() as ShaderMaterial
	leaf.set_shader_parameter("sway", 0.02)
	for id: String in ["tree_round", "tree_pine", "tree_autumn", "bush", "grass", "flower_2"]:
		var big := id.begins_with("tree")
		var n := 16 if big else 26
		var pool := InstPool.create(self, GameData.model_mesh(id), n)
		pool.material_override = leaf
		pool.begin()
		for i in n:
			var z := rng.randf_range(-17, -7) if big else rng.randf_range(-6, -1.8)
			pool.add(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.4)), Vector3(rng.randf_range(-12, 26), -0.75, z)))
		pool.end()
	for i in 3:
		var t := GameData.model("lantern_tower" if i == 1 else "cottage_%d" % (1 + i / 2))
		t.position = Vector3(i * SPACING + [-2.6, 2.6, 2.6][i], -0.75, -8.5)
		t.rotation.y = [0.5, 0.0, -0.4][i]
		add_child(t)
	_cam = Camera3D.new()
	_cam.near = 0.5
	_cam.far = 60.0
	add_child(_cam)


func _process(dt: float) -> void:
	_cam_x = lerpf(_cam_x, _index * SPACING, 1.0 - exp(-9.0 * dt))
	# Kahraman, panelin ustunde kalan alana her ekran oraninda tam sigar.
	var vh := get_viewport().get_visible_rect().size.y
	var band := clampf(_panel.position.y / vh, 0.25, 0.8)
	var span := 3.7 / band
	_cam.fov = 40.0
	_cam.rotation = Vector3(-0.2, 0, 0)
	_cam.position = Vector3(_cam_x, 1.4, 0) + _cam.basis.z * span / (2.0 * tan(deg_to_rad(20.0))) - _cam.basis.y * (0.5 - band * 0.5) * span
	_spin = lerpf(_spin, 0.0, 1.0 - exp(-1.2 * dt)) if _drag < 0 else _spin
	for i in _heroes.size():
		_heroes[i].visible = absf(i * SPACING - _cam_x) < 5.5
		_heroes[i].set_run(0.0, dt)
		_heroes[i].rotation.y = -0.25 + (_spin if i == _index else 0.0)


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch or (ev is InputEventMouseButton and ev.device != InputEvent.DEVICE_ID_EMULATION):
		if ev.pressed:
			_drag = 1
			_drag_from = ev.position
			_swiped = false
		else:
			_drag = -1
	elif _drag > 0 and (ev is InputEventScreenDrag or (ev is InputEventMouseMotion and ev.device != InputEvent.DEVICE_ID_EMULATION)):
		var dx: float = ev.position.x - _drag_from.x
		if not _swiped and absf(dx) > 170.0:
			_swiped = true
			_select(clampi(_index - int(signf(dx)), 0, _order.size() - 1))


# ------------------------------------------------------------- arayuz
func _ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_root)
	var top := 30.0
	if OS.has_feature("mobile"):
		top += DisplayServer.get_display_safe_area().position.y * get_viewport().get_visible_rect().size.y / maxf(DisplayServer.window_get_size().y, 1)
	var title := Hud.label("", 62)
	title.name = "TITLE"
	title.position = Vector2(36, top)
	_root.add_child(title)
	var eb := PanelContainer.new()
	eb.add_theme_stylebox_override("panel", Hud.box(Color(0.09, 0.13, 0.12, 0.72), 44, 22))
	eb.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	eb.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	eb.position = Vector2(-28, top)
	eb.offset_right = -28
	_root.add_child(eb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	eb.add_child(row)
	var ic := Hud.EmberIcon.new()
	ic.custom_minimum_size = Vector2(66, 66)
	row.add_child(ic)
	_ember = Hud.label("0", 60)
	row.add_child(_ember)

	var lang := Hud.button("", Color(0.09, 0.13, 0.12, 0.72))
	lang.name = "LANG"
	lang.custom_minimum_size = Vector2(104, 84)
	lang.add_theme_font_size_override("font_size", 40)
	lang.position = Vector2(36, top + 104)
	lang.pressed.connect(_toggle_lang)
	_root.add_child(lang)

	var panel := PanelContainer.new()
	_panel_style = Hud.box(Color("fbf1dc"), 56, 44)
	_panel_style.corner_radius_bottom_left = 0
	_panel_style.corner_radius_bottom_right = 0
	_panel_style.content_margin_top = 26
	_panel_style.content_margin_bottom = 46
	_panel_style.border_width_top = 14
	panel.add_theme_stylebox_override("panel", _panel_style)
	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_root.add_child(panel)
	_panel = panel
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 16)
	v.add_child(tabs)
	for i in _order.size():
		var t := Hud.button("", Color(GameData.heroes[_order[i]]["color"]))
		t.custom_minimum_size = Vector2(0, 104)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.add_theme_font_size_override("font_size", 46)
		t.pressed.connect(_select.bind(i))
		tabs.add_child(t)
		_tabs.append(t)

	var head := HBoxContainer.new()
	v.add_child(head)
	_name = _ink("", 60)
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_name)
	_level = _ink("", 46, Color("a8692c"))
	head.add_child(_level)
	_desc = _ink("", 36, Color("6b5346"))
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size.y = 122
	v.add_child(_desc)
	_special = _ink("", 36, Color("3a5fa8"))
	_special.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_special.custom_minimum_size.y = 122
	v.add_child(_special)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 14)
	v.add_child(grid)
	for k: String in GameData.heroes["upgrades"]["order"]:
		var bt := Hud.button("", Color("ead9b5"))
		bt.custom_minimum_size = Vector2(0, 134)
		bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bt.pressed.connect(_buy.bind(k))
		grid.add_child(bt)
		var u := UpgradeFace.new()
		u.set_anchors_preset(Control.PRESET_FULL_RECT)
		u.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bt.add_child(u)
		_rows[k] = u
	for i in 3:
		var l := _ink("", 32, Color("6b5346"))
		v.add_child(l)
		_mastery.append(l)
	var play := Hud.button("", Color("4fae5a"))
	play.name = "PLAY"
	play.custom_minimum_size = Vector2(0, 142)
	play.add_theme_font_size_override("font_size", 62)
	play.pressed.connect(_play)
	v.add_child(play)
	_play_button = play


var _play_button: Button


func _ink(t: String, size: int, col := Color("4a3228")) -> Label:
	var l := Hud.label(t, size, col)
	l.add_theme_constant_override("outline_size", 0)
	return l


func _select(i: int, instant := false) -> void:
	_index = i
	_spin = 0.0 if instant else 0.9
	if instant:
		_cam_x = i * SPACING
	else:
		_heroes[i].special()
	SaveData.hero = _order[i]
	if not instant:
		SaveData.store()
	_refresh()


func _buy(k: String) -> void:
	if SaveData.buy(_order[_index], k):
		_heroes[_index].attack()
		(_rows[k] as UpgradeFace).pulse = 1.0
		_refresh()
	else:
		(_rows[k] as UpgradeFace).deny = 1.0


func _toggle_lang() -> void:
	SaveData.locale = "en" if TranslationServer.get_locale().begins_with("tr") else "tr"
	TranslationServer.set_locale(SaveData.locale)
	SaveData.store()
	_refresh()


func _play() -> void:
	SaveData.store()
	get_tree().change_scene_to_file.call_deferred("res://scenes/battle.tscn")


func _refresh() -> void:
	var id: String = _order[_index]
	(_root.get_node("TITLE") as Label).text = tr("TITLE")
	(_root.get_node("LANG") as Button).text = "TR" if TranslationServer.get_locale().begins_with("tr") else "EN"
	_play_button.text = tr("PLAY")
	_ember.text = str(SaveData.ember)
	_panel_style.border_color = Color(GameData.heroes[id]["color"])
	for i in _tabs.size():
		_tabs[i].text = tr(_order[i] + "_NAME")
		_tabs[i].modulate = Color.WHITE if i == _index else Color(1, 1, 1, 0.45)
	_name.text = tr(id + "_NAME")
	var lv := SaveData.hero_level(id)
	_level.text = "%s %d" % [tr("LEVEL"), lv]
	_desc.text = tr(id + "_DESC")
	_special.text = tr(id + "_SP")
	var s := SaveData.stats(id)
	for k: String in _rows:
		var f: UpgradeFace = _rows[k]
		f.title = tr("UP_" + k)
		f.value = "%.1f" % float(s[k]) if k in ["speed", "pickup_radius"] else str(roundi(float(s[k])))
		f.level = SaveData.level_of(id, k)
		f.cost = SaveData.cost(id, k)
		f.can = f.cost >= 0 and SaveData.ember >= f.cost
		f.max_text = tr("MAX")
		f.queue_redraw()
	var ms: Array = GameData.heroes[id]["mastery"]
	for i in _mastery.size():
		var need := int(ms[i]["level"])
		var open := lv >= need
		_mastery[i].text = "%s %d: %s" % [tr("LEVEL"), need, tr("%s_M%d" % [id, need])]
		_mastery[i].add_theme_color_override("font_color", Color("2f8a45") if open else Color("a39382"))


## Gelistirme dugmesinin yuzu: ad, deger, seviye cubugu, fiyat.
class UpgradeFace:
	extends Control
	var title := ""
	var value := ""
	var level := 0
	var cost := 0
	var can := false
	var max_text := ""
	var pulse := 0.0
	var deny := 0.0

	func _process(dt: float) -> void:
		if pulse > 0.0 or deny > 0.0:
			pulse = maxf(pulse - dt * 3.0, 0.0)
			deny = maxf(deny - dt * 3.0, 0.0)
			queue_redraw()

	func _draw() -> void:
		var f := Hud.bold_font()
		var ink := Color("4a3228")
		var x := 26.0 + sin(deny * 30.0) * deny * 10.0
		if pulse > 0.0:
			draw_rect(Rect2(Vector2.ZERO, size), Color(1, 0.9, 0.4, pulse * 0.6))
		draw_string(f, Vector2(x, 50), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, ink)
		draw_string(f, Vector2(x, 92), value, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color("a8692c"))
		var n := int(GameData.heroes["upgrades"]["max"])
		var w := (size.x - 52.0) / n
		for i in n:
			draw_rect(Rect2(x + i * w, 104, w - 5, 11), Color("ffab2e") if i < level else Color("cdb98f"))
		var c := Vector2(size.x - 175, 22)
		draw_style_box(Hud.box(Color("4fae5a") if can else Color("a9a294"), 24, 10), Rect2(c, Vector2(150, 64)))
		var t := max_text if cost < 0 else str(cost)
		var tw := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 38 if cost >= 0 else 26).x
		draw_string(f, c + Vector2(75 - tw / 2, 46), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 38 if cost >= 0 else 26, Color.WHITE)
