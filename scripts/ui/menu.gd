class_name Menu
extends Node3D
## Ana menu: savas, kahraman, ekipman, yetenek ve ayarlar sekmeleri.

const SPACING := 7.0
const NAV_H := 176.0
const TABS := [["items", "armor", "TAB_ITEMS"], ["hero", "helm", "TAB_HERO"], ["home", "swords", "TAB_HOME"], ["talents", "tree", "TAB_TALENTS"], ["modes", "trophy", "TAB_MODES"]]

var tab := "home"
var _index := 0
var _order: Array
var _heroes: Array[HeroModel] = []
var _cam: Camera3D
var _cam_x := 0.0
var _band := Vector2(0.2, 0.6)
var _boost := 0.0      # gelistirme aninda kahraman ziplar, kivilcimlar cogalir
var _grown := ""
var _sky: ShaderMaterial
var _embers: InstPool
var _drag := false
var _drag_from := Vector2.ZERO
var _t := 0.0
var _root: Control
var mark: TextureRect  # ana ekrandaki logo
var ui: CanvasLayer    # giris sahnesi oynarken gizlenir
var _top: Control
var _page: Control
var _nav: Control
var _sheet_top := 0.0
var _picked := ""      # ekipman sayfasinda secili parca
var _trying := false   # canta esyasina dokununca kahramanin ustunde denenir
var _vp: SubViewport   # arayuz buraya cizilir; yalnizca degisince yenilenir
var _view: TextureRect
var _shine: ColorRect
var _go: Button
var _awake := 0.0
var _pages := {}       # kurulmus sayfalar; sekme degisince yeniden kurulmaz
var _host: Control     # o an kurulan sayfa
var _idle := 0
var _popup: Control
var _dressing: Array[Node] = []
var _dressed := ""
var _tint := Color.BLACK
var _spark := Color.WHITE
var _env: Environment
var _ground: MeshInstance3D


func _ready() -> void:
	_order = GameData.heroes["order"]
	_index = maxi(_order.find(SaveData.hero), 0)
	_cam_x = _index * SPACING
	Stage.pick = {"mode": "campaign", "n": SaveData.last, "hard": false}
	_stage()
	_dress(Stage.region_of(SaveData.last))
	_vp = SubViewport.new()
	_vp.disable_3d = true
	_vp.transparent_bg = true
	_vp.size_2d_override_stretch = true
	add_child(_vp)
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vp.add_child(_root)
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = layer
	_view = TextureRect.new()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view.texture = _vp.get_texture()
	var pm := CanvasItemMaterial.new()
	pm.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_view.material = pm
	layer.add_child(_view)
	_shine = ColorRect.new()
	_shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/shine.gdshader")
	_shine.material = sm
	layer.add_child(_shine)
	get_viewport().size_changed.connect(_resize, CONNECT_DEFERRED)
	add_child(Quality.new())
	Sfx.music("menu")
	_resize()
	_band = _want_band()
	if Intro.wanted():
		add_child(Intro.new())


func _exit_tree() -> void:
	get_viewport().disable_3d = false


func _resize() -> void:
	var v := get_viewport().get_visible_rect().size
	var px := Vector2(DisplayServer.window_get_size())
	if px.x < 1.0 or px.x > v.x:
		px = v
	_vp.size = Vector2i(px.round())
	_vp.size_2d_override = Vector2i(v.round())
	_root.size = v
	rebuild()


## Arayuz dokusunu bir sure her karede yenile (dokunma, gecis, kaydirma).
func _wake(sec := 0.5) -> void:
	_awake = maxf(_awake, sec)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS


# ------------------------------------------------------------- 3D sahne
func _stage() -> void:
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color("7fcb62")
	_env = we.environment
	add_child(we)
	var sky := MeshInstance3D.new()
	var sq := QuadMesh.new()
	sq.size = Vector2(90, 60)
	sky.mesh = sq
	sky.position = Vector3(7, 8, -26)
	_sky = ShaderMaterial.new()
	_sky.shader = load("res://shaders/menu_sky.gdshader")
	sky.material_override = _sky
	add_child(sky)
	for i in _order.size():
		var x := i * SPACING
		var pod := MeshInstance3D.new()
		pod.mesh = _plaza(Color(GameData.heroes[_order[i]]["color"]))
		pod.position.x = x
		pod.material_override = load("res://models/toon_material.tres")
		add_child(pod)
		var h := HeroModel.create(GameData.heroes[_order[i]]["model"])
		h.position.x = x
		add_child(h)
		_heroes.append(h)
	_ground = MeshInstance3D.new()
	add_child(_ground)
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	var em := ShaderMaterial.new()
	em.shader = load("res://shaders/glow.gdshader")
	q.material = em
	_embers = InstPool.create(self, q, 26, true)
	_cam = Camera3D.new()
	_cam.near = 0.5
	_cam.far = 60.0
	_cam.fov = 40.0
	add_child(_cam)


## Menu sahnesi secili bolumun bolgesine burunur.
func _dress(region: String) -> void:
	if region == _dressed:
		return
	_dressed = region
	for n in _dressing:
		n.queue_free()
	_dressing.clear()
	var look: Dictionary = GameData.levels["regions"][region]
	_ground.mesh = _land(look)
	_ground.material_override = load("res://models/toon_material.tres")
	_sky.set_shader_parameter("land", World._v3(look["menu_ground"]))
	_env.background_color = Color(look["menu_ground"])
	_sky.set_shader_parameter("low", World._v3(look["menu_sky"][0]))
	_sky.set_shader_parameter("high", World._v3(look["menu_sky"][1]))
	_spark = Color(look["ember"])
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var leaf := (load("res://models/toon_material.tres") as ShaderMaterial).duplicate() as ShaderMaterial
	leaf.set_shader_parameter("sway", 0.02)
	leaf.set_shader_parameter("tint", World._v3(look["leaf"]))
	leaf.set_shader_parameter("cap", float(look["cap"]))
	var solid := leaf.duplicate() as ShaderMaterial
	solid.set_shader_parameter("sway", 0.0)
	solid.set_shader_parameter("tint", Vector3.ONE)
	var trees: Dictionary = look["trees"]
	var sum := 0.0
	for id: String in trees:
		sum += float(trees[id])
	# Agaclar surun arkasinda, otlar ve calilar onunde; yol ve meydan bos kalir.
	for id: String in trees.keys() + ["bush", "grass", "flower_1", "rock"]:
		var big := id.begins_with("tree")
		var n: int = maxi(roundi(24.0 * float(trees[id]) / sum), 1) if big else {"bush": 16, "grass": 46, "flower_1": 26, "rock": 7}[id]
		var pool := InstPool.create(self, GameData.model_mesh(id), n)
		pool.material_override = leaf
		_dressing.append(pool)
		pool.begin()
		for i in n:
			var p := Vector3(rng.randf_range(-8, 22), 0, rng.randf_range(-19, -11.5) if big else rng.randf_range(-6.2, 0.5))
			if big:
				# Kahramanin arkasi acik kalsin: fener ve evler gorunsun.
				var mid := fposmod(p.x + SPACING * 0.5, SPACING) - SPACING * 0.5
				if absf(mid) < 2.4:
					p.x += 2.6 * (1.0 if mid >= 0.0 else -1.0) - mid * 0.4
			if not big:
				var side := fposmod(p.x + SPACING * 0.5, SPACING) - SPACING * 0.5
				if absf(side) < (2.9 if p.z > -2.6 else 1.4):
					p.x += 3.0 * (1.0 if side >= 0.0 else -1.0) - side
			p.y = _land_y(p.x, p.z)
			pool.add(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.35) * (1.0 if big else 0.8)), p))
		pool.end()
	# Kale: boydan boya sur, her kahramanin arkasinda kapi, arada kuleler ve fener.
	var put := func(id: String, x: float, z: float, yaw: float, sc: float) -> void:
		var t := GameData.model(id)
		t.position = Vector3(x, _land_y(x, z), z)
		t.rotation.y = yaw
		t.scale = Vector3.ONE * sc
		for m: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false):
			m.material_override = solid
		add_child(t)
		_dressing.append(t)
	var seg := (GameData.model_mesh("wall_segment") as Mesh).get_aabb().size.x
	for i in 3:
		var x := i * SPACING
		put.call("gate", x, WALL_Z, 0.0, 1.0)
		var kinds := ["arrow_tower_4", "bomb_tower_4", "frost_tower_4"]
		for s: float in [-1.0, 1.0]:
			put.call(kinds[(i + int(s > 0)) % 3], x + s * 2.75, WALL_Z - 0.9, 0.0, 0.92)
			put.call("lamp_post", x + s * 1.75, WALL_Z + 2.6, PI / 2 * s, 0.9)
		put.call("lantern_tower" if i == 1 else "cottage_%d" % (1 + i / 2), x + [-1.5, 1.4, 1.7][i], WALL_Z - 7.0, [0.4, 0.0, -0.4][i], 1.0)
		put.call("flag", x - 2.2, -1.5, 0.3, 0.75)
		put.call(["hay", "barrel", "hay"][i], x + 2.4, -1.2, 0.6, 0.8)
	var x0 := -10.5
	while x0 < 25.0:
		var side := fposmod(x0 + SPACING * 0.5, SPACING) - SPACING * 0.5
		if absf(side) > seg * 0.5 + 1.6:
			put.call("wall_segment", x0, WALL_Z, 0.0, 1.0)
		x0 += seg * 0.5


const WALL_Z := -6.4


static func _land_y(x: float, z: float) -> float:
	return -0.32 + smoothstep(-8.0, -17.0, z) * (1.2 + 0.8 * sin(x * 0.35)) + smoothstep(1.0, 6.0, z) * -0.6


## Menu zemini: cimen, kapidan meydana inen yol; uzaklastikca gokyuzune karisir.
func _land(look: Dictionary) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := Color(look["menu_ground"]).darkened(0.12)
	var road := Color(look["road"][0]).lerp(Color(look["road"][1]), 0.45).darkened(0.04)
	var far := Color(look["menu_sky"][0])
	var at := func(ix: int, iz: int) -> void:
		var x := -14.0 + ix * 0.5
		var z := 11.0 - iz * 0.5
		var side := fposmod(x + SPACING * 0.5, SPACING) - SPACING * 0.5
		var n := sin(x * 1.9 + z * 0.7) * sin(z * 1.7 - x * 0.6)
		var c := base.lerp(base.darkened(0.16), smoothstep(-0.1, 0.5, n))
		c = c.lerp(road.lerp(road.darkened(0.12), smoothstep(0.0, 0.5, n)), smoothstep(1.35, 0.85, absf(side) + 0.18 * n) * smoothstep(-9.0, -6.5, z))
		c = c.lerp(far, smoothstep(-9.0, -24.0, z) * 0.35)
		st.set_color(Color(c, 1.0))
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(x, _land_y(x, z), z))
	for iz in 66:
		for ix in 84:
			for q: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				at.call(ix + q.x, iz + q.y)
	return st.commit()


## Kahramanin durdugu tas meydan: ic ice dizilmis kaldirim taslari ve kahraman renginde mozaik.
static func _plaza(col: Color) -> Mesh:
	var k := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	k.lathe(MeshKit.at(0, 0, 0), [Vector2(2.25, -0.5), Vector2(2.2, -0.22), Vector2(2.05, -0.12), Vector2(0, -0.12)], 36, Color("8b7f78"))
	for ring: Array in [[1.9, 20, 0.52, 0.30], [1.45, 15, 0.52, 0.34]]:
		for i in int(ring[1]):
			var a := TAU * i / float(ring[1])
			var c := Color("c4b8a8").lerp(Color("a99c90"), rng.randf())
			k.box(MeshKit.at(sin(a) * ring[0], -0.11 + rng.randf_range(0, 0.025), cos(a) * ring[0], Vector3(0, rad_to_deg(a), 0)), Vector3(ring[2], 0.2, ring[3]), c, 0.05)
	k.lathe(MeshKit.at(0, 0, 0), [Vector2(1.2, -0.12), Vector2(1.18, 0.0), Vector2(0, 0.0)], 32, Color("d8ccba"))
	k.lathe(MeshKit.at(0, 0, 0), [Vector2(1.1, 0.0), Vector2(1.1, 0.014), Vector2(0.96, 0.014), Vector2(0.96, 0.0)], 32, col)
	for i in 8:
		k.box(MeshKit.at(sin(i * PI / 4) * 0.74, 0.0, cos(i * PI / 4) * 0.74, Vector3(0, i * 45 + 45, 0)), Vector3(0.24, 0.03, 0.24), Color("e9b03c"), 0.01)
	return k.build(0.1)


## Kahramanin sigacagi dikey aralik (ekran orani).
func _want_band() -> Vector2:
	var vh := get_viewport().get_visible_rect().size.y
	if tab == "home":
		return Vector2(0.24, 0.665)
	return Vector2(170.0 / vh, maxf(_sheet_top / vh, 0.3))


func _process(dt: float) -> void:
	_t += dt
	if _awake > 0.0:
		_awake -= dt
		_idle = 0
		if _awake <= 0.0:
			_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	else:
		_idle += 1
		if _idle > 12:
			_idle = 0
			_prebuild()
	if tab == "map":
		return   # harita tum ekrani kapatir, 3D cizilmez
	var e := 1.0 - exp(-9.0 * dt)
	_cam_x = lerpf(_cam_x, _index * SPACING, e)
	_band = _band.lerp(_want_band(), e)
	var span := (3.9 if tab == "home" else 3.3) / (_band.y - _band.x)
	_cam.rotation = Vector3(-0.17, 0, 0)
	_cam.position = Vector3(_cam_x, 1.3, 0) + _cam.basis.z * span / (2.0 * tan(deg_to_rad(20.0))) - _cam.basis.y * (0.5 - (_band.x + _band.y) * 0.5) * span
	for i in _heroes.size():
		var on := absf(i * SPACING - _cam_x) < 5.5
		if on != _heroes[i].visible or _heroes[i].process_mode == PROCESS_MODE_INHERIT != on:
			_heroes[i].visible = on
			_heroes[i].process_mode = PROCESS_MODE_INHERIT if on else PROCESS_MODE_DISABLED
		if not on:
			continue
		_heroes[i].dress(_outfit(), SaveData.hero_level(_order[i]), SaveData.upgrades.get(_order[i], {}))
		_heroes[i].set_run(0.0, dt)
		var pop := _boost if i == _index else 0.0
		_heroes[i].rotation.y = -0.25 + sin(_t * 0.6) * 0.18 + (smoothstep(0.0, 1.0, pop) * TAU if pop > 0.0 else 0.0)
		_heroes[i].scale = Vector3.ONE * (1.0 + 0.16 * sin(minf(pop * 1.0, 1.0) * PI))
		_heroes[i].mat.set_shader_parameter("flash", pop * pop * 0.5)
	_boost = maxf(_boost - dt * 1.5, 0.0)
	var col := Color(GameData.heroes[_order[_index]]["color"])
	if col != _tint:
		_tint = col
		_sky.set_shader_parameter("tint", Vector3(col.r, col.g, col.b))
	_embers.begin()
	for i in 26:
		var f := fmod(_t * (0.1 + 0.05 * fmod(i * 0.37, 1.0)) + i * 0.619, 1.0)
		var p := Vector3(_cam_x + sin(i * 2.4) * 3.2 + sin(_t + i) * 0.3, -0.5 + f * 5.5, cos(i * 1.7) * 1.8 - 0.6)
		var n := _embers.add(Transform3D(Basis.from_scale(Vector3.ONE * (0.13 + 0.3 * _boost) * sin(f * PI) + Vector3.ONE * 0.001), p))
		_embers.multimesh.set_instance_color(n, _spark if i % 3 else col.lightened(0.3))
	_embers.end()


## Takili esyalar; ekipman sayfasinda secilen parca uzerinde denenir.
func _outfit() -> Dictionary:
	if tab != "items" or _picked == "" or not _trying:
		return SaveData.equip
	var eq := SaveData.equip.duplicate()
	eq[SaveData.slot_of(_picked)] = _picked
	return eq


func _input(ev: InputEvent) -> void:
	if Shop.busy:
		return
	if not (ev is InputEventScreenTouch or ev is InputEventScreenDrag or ev is InputEventMouse):
		return
	if not (ev is InputEventMouseMotion) or (ev as InputEventMouseMotion).button_mask != 0:
		_wake(1.4 if tab in ["map", "items"] else 0.5)
	_vp.push_input(ev, true)
	if _popup == null and tab != "map" and not _vp.is_input_handled():
		_swipe(ev)


func _swipe(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch or (ev is InputEventMouseButton and ev.device != InputEvent.DEVICE_ID_EMULATION):
		_drag = ev.pressed
		_drag_from = ev.position
	elif _drag and (ev is InputEventScreenDrag or (ev is InputEventMouseMotion and ev.device != InputEvent.DEVICE_ID_EMULATION)):
		var dx: float = ev.position.x - _drag_from.x
		if absf(dx) > 120.0:
			_drag = false
			select(_index - int(signf(dx)))


# ------------------------------------------------------------- islemler
func select(i: int) -> void:
	i = clampi(i, 0, _order.size() - 1)
	if i == _index:
		return
	_index = i
	_heroes[i].special()
	Sfx.play("swing")
	SaveData.hero = _order[i]
	SaveData.store()
	rebuild()


func open(id: String) -> void:
	tab = id
	_show()
	if _page and id != "map":
		_page.position.y += 60
		_page.modulate.a = 0.0
		var tw := _page.create_tween().set_parallel()
		tw.tween_property(_page, "position:y", _page.position.y - 60, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_page, "modulate:a", 1.0, 0.1)


func play(mode := "campaign", hard := false) -> void:
	Stage.pick = {"mode": mode, "n": SaveData.last, "hard": hard}
	SaveData.store()
	get_tree().change_scene_to_file.call_deferred("res://scenes/battle.tscn")


# ------------------------------------------------------------- arayuz
## Deger degisince tum sayfalar gecersiz olur; gorunen hemen, digerleri bos anda kurulur.
func rebuild() -> void:
	for id: String in _pages:
		(_pages[id] as Node).queue_free()
	_pages.clear()
	_show()


func _show() -> void:
	if not _pages.has(tab):
		_build(tab)
	for id: String in _pages:
		(_pages[id] as Control).visible = id == tab
	_page = _pages[tab].get_meta("page")
	_sheet_top = _pages[tab].get_meta("top", 0.0)
	for c in [_top, _nav]:
		if c:
			(c as Node).queue_free()
	_top = _layer()
	_root.add_child(_top)
	_host = _top
	_top_bar()
	_nav = _layer()
	_root.add_child(_nav)
	_host = _nav
	_nav_bar()
	if _popup:
		_root.move_child(_popup, -1)
	get_viewport().disable_3d = tab == "map"
	_place_shine.call_deferred()
	_wake(0.4)


func _layer() -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _build(id: String) -> void:
	_host = _layer()
	_root.add_child(_host)
	_page = null
	_sheet_top = 0.0
	match id:
		"home": _home()
		"hero": _hero_page()
		"items": _items_page()
		"talents": _talents_page()
		"modes": _modes_page()
		"map": _map_page()
	_host.set_meta("page", _page)
	_host.set_meta("top", _sheet_top)
	_pages[id] = _host


## Bos anda siradaki sayfayi hazirlar; sekmeye basinca bekleme olmaz.
func _prebuild() -> void:
	for id: String in ["hero", "items", "talents", "modes", "map"]:
		if not _pages.has(id):
			var keep := [_page, _sheet_top]
			_build(id)
			(_pages[id] as Control).visible = false
			_page = keep[0]
			_sheet_top = keep[1]
			return


func _place_shine() -> void:
	_shine.visible = tab == "home" and _popup == null and is_instance_valid(_go)
	if _shine.visible:
		var r := _go.get_global_rect()
		_shine.position = r.position + Vector2(8, 8)
		_shine.size = r.size - Vector2(16, 24)


func _safe() -> Vector2:
	if not OS.has_feature("mobile"):
		return Vector2(24, 0)
	var k := get_viewport().get_visible_rect().size.y / maxf(DisplayServer.window_get_size().y, 1)
	var r := DisplayServer.get_display_safe_area()
	return Vector2(24 + r.position.y * k, maxf(DisplayServer.window_get_size().y - r.end.y, 0) * k)


func _top_bar() -> void:
	var y := _safe().x
	var a := SaveData.account()
	var lv := AccountBar.new()
	lv.level = a["level"]
	lv.ratio = float(a["xp"]) / float(a["need"])
	lv.position = Vector2(28, y)
	lv.size = Vector2(400, 104)
	lv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_host.add_child(lv)
	var gb := UiKit.button("", Color("35507d"), 40, Vector2(104, 104))
	gb.position = Vector2(_root.size.x - 132, y)
	gb.size = Vector2(104, 104)
	var gi := Icon.make("gear", 60)
	gi.position = Vector2(22, 18)
	gi.size = Vector2(60, 60)
	gb.add_child(gi)
	gb.pressed.connect(_settings, CONNECT_DEFERRED)
	_host.add_child(gb)
	var eb := UiKit.card(Color("2a4068"), 40, 9)
	eb.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	eb.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	eb.position = Vector2(-150, y + 6)
	eb.offset_right = -150
	(eb.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_top = 6
	(eb.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_bottom = 8
	_host.add_child(eb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	eb.add_child(row)
	var ic := Hud.EmberIcon.new()
	ic.custom_minimum_size = Vector2(64, 64)
	row.add_child(ic)
	row.add_child(UiKit.text(str(SaveData.ember), 54, Color.WHITE, 12))


func _nav_bar() -> void:
	var bottom := _safe().y
	var bar := Panel.new()
	var s := UiKit.style(UiKit.NAVY, 0, 0, UiKit.GOLD)
	s.set_border_width_all(0)
	s.border_width_top = 5
	s.corner_radius_top_left = 40
	s.corner_radius_top_right = 40
	bar.add_theme_stylebox_override("panel", s)
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	bar.offset_top = -NAV_H - bottom
	_host.add_child(bar)
	var w := _root.size.x if _root.size.x > 0 else 1080.0
	var unit := (w - 24.0) / TABS.size()
	for i in TABS.size():
		var id: String = TABS[i][0]
		var on := id == tab or (id == "home" and tab == "map")
		var bt := Button.new()
		bt.flat = true
		bt.focus_mode = Control.FOCUS_NONE
		for st: String in ["normal", "hover", "pressed"]:
			bt.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		bt.position = Vector2(12 + unit * i, 0)
		bt.size = Vector2(unit, NAV_H)
		bar.add_child(bt)
		if on:
			# Secili sekme cubuktan tasan altin madalyondur.
			var md := UiKit.card(UiKit.YELLOW, 66, 12)
			md.mouse_filter = Control.MOUSE_FILTER_IGNORE
			md.position = Vector2(unit / 2 - 68, -42)
			md.size = Vector2(136, 136)
			bt.add_child(md)
		var px := 92 if on else 76
		var ic := Icon.make(TABS[i][1], px, Color.WHITE if on else Color("b9cbe8"))
		ic.position = Vector2(unit / 2 - px / 2.0, -24 if on else 20)
		ic.size = ic.custom_minimum_size
		bt.add_child(ic)
		var l := UiKit.text(tr(TABS[i][2]), 34 if on else 30, Color("ffd66b") if on else Color("b9cbe8"), 8)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(0, 108)
		l.size = Vector2(unit, 50)
		bt.add_child(l)
		if not on and _has_news(id):
			var dot := NewsDot.new()
			dot.position = Vector2(unit / 2 + 42, 26)
			bt.add_child(dot)
		bt.pressed.connect(Sfx.play.bind("tap"))
		bt.pressed.connect(open.bind(id), CONNECT_DEFERRED)


## Sekmede yapilabilecek bir sey varsa kirmizi nokta.
func _has_news(id: String) -> bool:
	match id:
		"talents": return SaveData.points() > 0 and not SaveData.mastered()
		"modes":
			for m: String in ["daily", "bosses"]:
				if SaveData.mode_open(m) and SaveData.first_today(m):
					return true
		"items":
			for k: String in SaveData.items:
				if SaveData.can_merge(k):
					return true
		"hero":
			for k: String in GameData.heroes["upgrades"]["order"]:
				var c := SaveData.cost(_order[_index], k)
				if c >= 0 and c <= SaveData.ember:
					return true
	return false


func _home() -> void:
	var id: String = _order[_index]
	var col := Color(GameData.heroes[id]["color"])
	var logo := Intro.logo()
	mark = logo
	logo.visible = not Intro.on
	var lr := Intro.logo_rect(_root.size, _safe().x)
	logo.position = lr.position
	logo.size = lr.size
	_host.add_child(logo)
	var mid := _root.size.y * 0.53
	for s: int in [-1, 1]:
		if _index + s < 0 or _index + s >= _order.size():
			continue
		var ar := UiKit.button("", Color("35507d"), 40, Vector2(104, 104))
		ar.position = Vector2(26 if s < 0 else _root.size.x - 130, mid)
		ar.size = Vector2(104, 104)
		var ic := Icon.make("left" if s < 0 else "right", 52)
		ic.position = Vector2(26, 22)
		ic.size = Vector2(52, 52)
		ar.add_child(ic)
		ar.pressed.connect(func() -> void: select(_index + s), CONNECT_DEFERRED)
		_host.add_child(ar)
	var side_y := _safe().x + 400
	_side("gift", "SIDE_GIFT", Color("e8573f"), side_y, SaveData.first_today("gift"), _gift)
	if Shop.open():
		_side("chest", "SIDE_SHOP", Color("e0a01f"), side_y, Shop.ads_left("ember") > 0, _shop, true)
	if SaveData.mode_open("daily"):
		_side("sun", "SIDE_DAILY", Color(GameData.modes["daily"]["color"]), side_y + 190, SaveData.first_today("daily"), play.bind("daily"))
	var v := VBoxContainer.new()
	v.position = Vector2(60, 0)
	v.size = Vector2(_root.size.x - 120, _root.size.y - NAV_H - 64 - _safe().y)
	v.add_theme_constant_override("separation", 20)
	v.alignment = BoxContainer.ALIGNMENT_END
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_host.add_child(v)
	_page = v
	v.add_child(_name_plate(id, col))
	var card := UiKit.royal(40, 10)
	(card.get_theme_stylebox("panel") as StyleBoxFlat).set_content_margin_all(20)
	(card.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_bottom = 28
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(card)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 16)
	card.add_child(cv)
	var road := StageRoad.new()
	road.n = SaveData.last
	road.custom_minimum_size.y = 236
	road.opened.connect(open.bind("map"), CONNECT_DEFERRED)
	cv.add_child(road)
	_go = UiKit.button(tr("BATTLE"), Color("f0492f"), 88, Vector2(0, 176))
	_go.pressed.connect(play)
	cv.add_child(_go)


## Kahramanin adi, seviyesi ve gucu; dokununca kahraman sayfasi acilir.
func _name_plate(id: String, col: Color) -> Control:
	var bt := UiKit.button("", UiKit.NAVY, 40, Vector2(660, 132))
	bt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for st: String in ["normal", "hover", "pressed"]:
		bt.add_theme_stylebox_override(st, UiKit.style(Color(UiKit.NAVY, 0.94), 44, 9, UiKit.GOLD))
	bt.pressed.connect(open.bind("hero"), CONNECT_DEFERRED)
	(bt.get_node("Parlak") as Control).visible = false
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 20
	row.offset_right = -30
	row.offset_bottom = -8
	row.add_theme_constant_override("separation", 22)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bt.add_child(row)
	row.add_child(UiKit.badge({"warrior": "sword", "mage": "orb", "ranger": "bow"}[id], 92, col))
	var tx := VBoxContainer.new()
	tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tx.alignment = BoxContainer.ALIGNMENT_CENTER
	tx.add_theme_constant_override("separation", -10)
	tx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(tx)
	tx.add_child(UiKit.text(tr(id + "_NAME"), 48, Color.WHITE))
	tx.add_child(UiKit.text("%s %d" % [tr("LEVEL"), SaveData.hero_level(id)], 34, col.lightened(0.45)))
	var pw := VBoxContainer.new()
	pw.alignment = BoxContainer.ALIGNMENT_CENTER
	pw.add_theme_constant_override("separation", -10)
	pw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pw)
	var all := SaveData.power(id)
	var gear := all - SaveData.power(id, {})
	var a := UiKit.text("%s %d" % [tr("POWER"), all], 48, Color("ffd66b"))
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pw.add_child(a)
	if gear > 0:
		var g := UiKit.text("%s +%d" % [tr("TAB_ITEMS"), gear], 30, Color("9fe08a"))
		g.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		pw.add_child(g)
	return bt


func _center(c: Control) -> Control:
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return c


## Ana ekranin sag kenarindaki kare dugme.
func _side(icon: String, label: String, col: Color, y: float, news: bool, f: Callable, left := false) -> void:
	var bt := UiKit.button("", col, 40, Vector2(132, 132))
	bt.position = Vector2(28 if left else _root.size.x - 160, y)
	bt.size = Vector2(132, 132)
	var ic := Icon.make(icon, 82)
	ic.position = Vector2(25, 20)
	ic.size = Vector2(82, 82)
	bt.add_child(ic)
	bt.pressed.connect(f, CONNECT_DEFERRED)
	_host.add_child(bt)
	var l := UiKit.text(tr(label), 30, Color.WHITE, 12)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(-54, 128)
	l.size = Vector2(240, 40)
	l.clip_text = false
	bt.add_child(l)
	if news:
		var dot := NewsDot.new()
		dot.position = Vector2(122, 12)
		bt.add_child(dot)


# ------------------------------------------------------------- acilir pencereler
func _open_popup(title: String) -> VBoxContainer:
	_close_popup()
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.06, 0.14, 0.66)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	_popup = dim
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and not ev.pressed:
			_close_popup.call_deferred())
	var c := CenterContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(c)
	var p := UiKit.card(UiKit.PAPER, 52, 16)
	(p.get_theme_stylebox("panel") as StyleBoxFlat).set_content_margin_all(48)
	p.custom_minimum_size.x = 860
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 26)
	p.add_child(v)
	v.add_child(UiKit.wrap(UiKit.text(title, 62), true))
	_place_shine()
	_wake()
	return v


func _close_popup() -> void:
	if _popup:
		_popup.queue_free()
		_popup = null
	_place_shine()
	_wake()


func _settings() -> void:
	var v := _open_popup(tr("SETTINGS"))
	UiKit.setting_rows(v, func() -> String: return "menu")
	var hw := UiKit.button(tr("HOW"), Color("4b86cf"), 48, Vector2(0, 124))
	hw.pressed.connect(func() -> void:
		var h := _open_popup(tr("HOW"))
		UiKit.how_rows(h, SaveData.hero)
		var ok := UiKit.button(tr("BACK"), UiKit.YELLOW, 52, Vector2(0, 130))
		ok.pressed.connect(_settings, CONNECT_DEFERRED)
		h.add_child(ok), CONNECT_DEFERRED)
	v.add_child(hw)
	var pb := UiKit.button(tr("PRIVACY"), Color("35507d"), 48, Vector2(0, 124))
	pb.pressed.connect(_privacy, CONNECT_DEFERRED)
	v.add_child(pb)
	var cl := UiKit.button(tr("GO_ON"), UiKit.YELLOW, 52, Vector2(0, 130))
	cl.pressed.connect(_close_popup, CONNECT_DEFERRED)
	v.add_child(cl)
	v.add_child(UiKit.wrap(UiKit.text("%s %s" % [tr("VERSION"), ProjectSettings.get_setting("application/config/version")], 30, Color("a08a78")), true))


func _privacy() -> void:
	var v := _open_popup(tr("PRIVACY"))
	v.add_child(UiKit.wrap(UiKit.text(tr("PRIVACY_TEXT"), 42, Color("6b5346")), true))
	v.add_child(UiKit.wrap(UiKit.text(FileAccess.get_file_as_string("res://assets/audio/LISANS.txt").strip_edges(), 19, Color("a08a78")), true))
	var cl := UiKit.button(tr("GO_ON"), UiKit.YELLOW, 52, Vector2(0, 130))
	cl.pressed.connect(_close_popup, CONNECT_DEFERRED)
	v.add_child(cl)


## Magaza: izle kazan ve paketler. Hepsi yer tutucu (scripts/core/shop.gd).
func _shop() -> void:
	var v := _open_popup(tr("SHOP"))
	v.add_theme_constant_override("separation", 16)
	v.add_child(UiKit.wrap(UiKit.text(tr("SHOP_NOTE"), 30, Color("b0563c")), true))
	for place: String in ["ember", "item"]:
		var left := Shop.ads_left(place)
		var c: Dictionary = Shop.cfg["ads"][place]
		var what := "+%d %s" % [int(c.get("ember", 0)), tr("EMBER")] if c.has("ember") else tr("AD_ITEM")
		_offer(v, "flame" if c.has("ember") else "gift", Color("4b86cf"), what, tr("AD_LEFT") % left, tr("WATCH"), left > 0, func() -> void:
			Shop.watch(place, func(ok: bool) -> void:
				if ok:
					_reward(tr("SHOP"), SaveData.ad_reward(place))))
	for p: Dictionary in Shop.cfg["products"]:
		var on := Shop.can_buy(p)
		_offer(v, p["icon"], Color(p["color"]), tr("B_" + p["id"]), tr("BD_" + p["id"]), Shop.price(p) if on else tr("OWNED"), on, func() -> void:
			Shop.buy(p, func(g: Dictionary) -> void:
				Sfx.play("buy")
				if int(g["ember"]) > 0 or not (g["loot"] as Array).is_empty():
					_reward(tr("SHOP"), g)
				else:
					rebuild()
					_shop()))
	var cl := UiKit.button(tr("GO_ON"), UiKit.YELLOW, 48, Vector2(0, 112))
	cl.pressed.connect(_close_popup, CONNECT_DEFERRED)
	v.add_child(cl)


func _offer(v: VBoxContainer, icon: String, col: Color, title: String, note: String, action: String, on: bool, f: Callable) -> void:
	var card := UiKit.card(UiKit.SAND, 30, 6)
	v.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	card.add_child(row)
	row.add_child(_center(UiKit.badge(icon, 96, col)))
	var tx := VBoxContainer.new()
	tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tx.alignment = BoxContainer.ALIGNMENT_CENTER
	tx.add_theme_constant_override("separation", -4)
	row.add_child(tx)
	tx.add_child(UiKit.wrap(UiKit.text(title, 38)))
	tx.add_child(UiKit.wrap(UiKit.text(note, 30, Color("7a5f55"))))
	var bt := UiKit.button(action, UiKit.GREEN if on else Color("a99c88"), 34, Vector2(216, 96))
	bt.disabled = not on
	bt.pressed.connect(f, CONNECT_DEFERRED)
	row.add_child(_center(bt))


func _gift() -> void:
	var g := SaveData.take_gift()
	if g.is_empty():
		var v := _open_popup(tr("GIFT"))
		v.add_child(UiKit.wrap(UiKit.text(tr("DONE_TODAY"), 42, Color("8a6a4f")), true))
		var cl := UiKit.button(tr("GO_ON"), UiKit.YELLOW, 52, Vector2(0, 130))
		cl.pressed.connect(_close_popup, CONNECT_DEFERRED)
		v.add_child(cl)
		return
	_reward(tr("GIFT"), g)


func _reward(title: String, g: Dictionary) -> void:
	rebuild()
	Sfx.play("level")
	_heroes[_index].special()
	var v := _open_popup(title)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 40)
	v.add_child(row)
	var ei := Hud.EmberIcon.new()
	ei.custom_minimum_size = Vector2(150, 150)
	_reward_cell(row, ei, "+%d" % g["ember"], Color("e06a1b"))
	for k: String in g["loot"]:
		_reward_cell(row, UiKit.item(k, 190), "%s (%s)" % [UiKit.item_name(k), UiKit.item_grade(k)], _item_color(k).darkened(0.3))
	var cl := UiKit.button(tr("TAKE"), UiKit.YELLOW, 56, Vector2(0, 140))
	cl.pressed.connect(_close_popup, CONNECT_DEFERRED)
	v.add_child(cl)


func _reward_cell(row: HBoxContainer, icon: Control, t: String, col: Color) -> void:
	var c := VBoxContainer.new()
	c.custom_minimum_size.x = 300
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	c.add_child(icon)
	c.add_child(UiKit.wrap(UiKit.text(t, 40, col), true))
	row.add_child(c)


# ------------------------------------------------------------- modlar
func _modes_page() -> void:
	var v := _sheet(1010)
	for id: String in ["daily", "endless", "bosses"]:
		var m: Dictionary = GameData.modes[id]
		var on := SaveData.mode_open(id)
		var col := Color(m["color"])
		var bt := UiKit.button("", col.lightened(0.62) if on else Color("cfc3ae"), 40)
		bt.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(bt)
		var row := HBoxContainer.new()
		row.set_anchors_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 28
		row.offset_right = -28
		row.offset_bottom = -8
		row.add_theme_constant_override("separation", 28)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bt.add_child(row)
		row.add_child(UiKit.badge(m["icon"] if on else "lock", 176, col if on else Color("9a8f80")))
		var tx := VBoxContainer.new()
		tx.alignment = BoxContainer.ALIGNMENT_CENTER
		tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tx.add_theme_constant_override("separation", 0)
		tx.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(tx)
		tx.add_child(UiKit.text(tr("M_" + id), 52))
		tx.add_child(UiKit.wrap(UiKit.text(tr("MD_" + id), 32, Color("6b5346"))))
		var note := tr("UNLOCK_AT") % int(m["unlock"])
		var nc := Color("8a6a4f")
		if on:
			note = "%s: %d" % [tr("BEST"), int(SaveData.best.get(id, 0))]
			if m.has("bonus"):
				note = tr("REWARD_READY") if SaveData.first_today(id) else tr("DONE_TODAY")
				nc = Color("2f8a45") if SaveData.first_today(id) else nc
		tx.add_child(UiKit.text(note, 34, nc))
		if on:
			bt.pressed.connect(play.bind(id))


# ------------------------------------------------------------- harita
func _map_page() -> void:
	var bg := ColorRect.new()
	bg.color = Color("1f3050")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_host.add_child(bg)
	var sc := ScrollContainer.new()
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_host.add_child(sc)
	_page = sc
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_PASS
	sc.add_child(col)
	var ids: Array = (GameData.levels["regions"] as Dictionary).keys()
	var target := 0.0
	var h := StageMap.HEAD + StageMap.STEP * int(GameData.levels["region_size"])
	var pad_top := 150.0
	var pad_bottom := 660.0 + _safe().y
	for i in range(ids.size() - 1, -1, -1):
		var m := StageMap.new()
		m.region = ids[i]
		m.first = i * int(GameData.levels["region_size"]) + 1
		m.top = pad_top if i == ids.size() - 1 else 0.0
		m.bottom = pad_bottom if i == 0 else 0.0
		m.custom_minimum_size = Vector2(_root.size.x, h + m.top + m.bottom)
		m.picked.connect(_pick_stage, CONNECT_DEFERRED)
		m.chest.connect(func(k: int) -> void:
			var g := SaveData.open_chest(m.region, k)
			if not g.is_empty():
				_reward(tr("CHEST"), g), CONNECT_DEFERRED)
		col.add_child(m)
	var n := SaveData.last
	target = pad_top + h * ids.size() - (StageMap.HEAD * ((n - 1) / 10 + 1) + StageMap.STEP * (n - 0.5)) - _root.size.y * 0.42
	(func() -> void:
		if is_instance_valid(sc):
			sc.scroll_vertical = int(target)
			_wake(0.2)).call_deferred()
	_stage_card(n)


func _pick_stage(n: int) -> void:
	SaveData.last = n
	SaveData.store()
	_dress(Stage.region_of(n))
	var pos: int = (_page as ScrollContainer).scroll_vertical if tab == "map" else 0
	rebuild()
	var sc := _page as ScrollContainer
	(func() -> void:
		if is_instance_valid(sc):
			sc.scroll_vertical = pos).call_deferred()


## Haritanin altinda secili bolumun karti.
func _stage_card(n: int) -> void:
	var p := UiKit.card(UiKit.PAPER, 48, 8)
	(p.get_theme_stylebox("panel") as StyleBoxFlat).set_content_margin_all(28)
	p.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.offset_left = 14
	p.offset_right = -14
	p.offset_bottom = -NAV_H - 44 - _safe().y
	p.offset_top = p.offset_bottom - 10
	_host.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	p.add_child(v)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	var tx := VBoxContainer.new()
	tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tx.add_theme_constant_override("separation", -4)
	row.add_child(tx)
	tx.add_child(UiKit.text("%s %d" % [tr("STAGE"), n], 36, Color("8a6a4f")))
	tx.add_child(UiKit.text(tr("L%d" % n), 56))
	var cfg: Dictionary = GameData.levels["campaign"][n - 1]
	var kinds: Array = (cfg["enemies"] as Dictionary).keys()
	kinds.append(cfg["boss"])
	for id: String in kinds.slice(maxi(kinds.size() - 4, 0)):
		var bd := UiKit.card(Color("c9b48c"), 28, 6)
		(bd.get_theme_stylebox("panel") as StyleBoxFlat).set_content_margin_all(6)
		bd.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bd.add_child(ModelView.make(id, 108))
		row.add_child(bd)
	var br := HBoxContainer.new()
	br.add_theme_constant_override("separation", 16)
	v.add_child(br)
	var go := UiKit.button(tr("BATTLE"), UiKit.YELLOW, 66, Vector2(0, 150))
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.pressed.connect(play)
	br.add_child(go)
	if SaveData.beaten(n):
		var hs := int(SaveData.stars.get("level_%02dh" % n, 0))
		var hb := UiKit.button("%s %d/3" % [tr("HARD"), hs], Color("c23a48"), 46, Vector2(330, 150))
		hb.pressed.connect(play.bind("campaign", true))
		br.add_child(hb)


## Alttan acilan sayfa. h: sayfa yuksekligi.
func _sheet(h: float) -> VBoxContainer:
	var vh := get_viewport().get_visible_rect().size.y
	h = minf(h, vh - NAV_H - 420)
	var p := UiKit.card(UiKit.PAPER, 48, 6)
	p.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	p.offset_left = 14
	p.offset_right = -14
	p.offset_bottom = -NAV_H - 44 - _safe().y
	p.offset_top = p.offset_bottom - h
	(p.get_theme_stylebox("panel") as StyleBoxFlat).set_content_margin_all(28)
	_host.add_child(p)
	_page = p
	_sheet_top = vh + p.offset_top
	# Satir kaydiran yazilar ilk olcumde cok uzun cikar; panel sonra kendiliginden kisalmaz.
	var fit := func() -> void: p.size.y = h
	p.minimum_size_changed.connect(fit, CONNECT_DEFERRED)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	return v


func _hero_page() -> void:
	var id: String = _order[_index]
	var v := _sheet(1140)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 14)
	v.add_child(tabs)
	for i in _order.size():
		var t := UiKit.button(tr(_order[i] + "_NAME"), Color(GameData.heroes[_order[i]]["color"]) if i == _index else Color("b9ab95"), 42, Vector2(0, 100))
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.pressed.connect(select.bind(i), CONNECT_DEFERRED)
		tabs.add_child(t)
	var lv := SaveData.hero_level(id)
	var tier := HeroModel.tier(lv)
	var col := Color(GameData.heroes[id]["color"])
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 40)
	head.add_child(UiKit.text("%s %d" % [tr("LEVEL"), lv], 58))
	head.add_child(UiKit.text("%s %d" % [tr("POWER"), SaveData.power(id)], 58, Color("d9761a")))
	v.add_child(head)
	# Yol: dort kiyafet. Siradakine ne kadar kaldigi cubukta gorunur.
	var road := OutfitRoad.new()
	road.level = lv
	road.color = col
	road.custom_minimum_size.y = 118
	v.add_child(road)
	var next := tr("ALL_MASTERY")
	for m: Dictionary in GameData.heroes[id]["mastery"]:
		if lv < int(m["level"]):
			next = "%s %d: %s" % [tr("LEVEL"), int(m["level"]), tr("NEW_LOOK") + " + " + tr("%s_M%d" % [id, int(m["level"])])]
			break
	var nl := UiKit.wrap(UiKit.text(next, 32, Color("2f8a45")), true)
	nl.custom_minimum_size.y = 50
	nl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	v.add_child(nl)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	v.add_child(grid)
	var s := SaveData.stats(id)
	for k: String in GameData.heroes["upgrades"]["order"]:
		grid.add_child(_stat_card(id, k, float(s[k]), tier))
	_grown = ""


## Bir ozellik: su anki deger, bir sonraki deger, fiyat. Karta dokununca guclenir.
func _stat_card(id: String, k: String, now: float, tier: int) -> Button:
	var cost := SaveData.cost(id, k)
	var can := cost >= 0 and SaveData.ember >= cost
	var have := SaveData.level_of(id, k)
	var col: Color = {"hp": Color("e8573f"), "damage": Color("f08a2c"), "speed": Color("3f9fe0"), "pickup_radius": Color("9a5cf0")}[k]
	var bt := UiKit.button("", Color("fff0c4") if can else UiKit.SAND, 40, Vector2(0, 306))
	bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bt.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 20
	v.offset_right = -20
	v.offset_top = 14
	v.offset_bottom = -22
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bt.add_child(v)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(row)
	var bg := UiKit.badge({"hp": "heart", "damage": "sword", "speed": "boot", "pickup_radius": "magnet"}[k], 104, col)
	row.add_child(bg)
	var tx := VBoxContainer.new()
	tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tx.alignment = BoxContainer.ALIGNMENT_CENTER
	tx.add_theme_constant_override("separation", -6)
	tx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(tx)
	tx.add_child(UiKit.text(tr("UP_" + k), 42))
	var per := float(GameData.heroes["upgrades"]["per_level"][k])
	var then := now * (1.0 + per * (have + 1)) / (1.0 + per * have)
	var show := func(x: float) -> String: return "%.1f" % x if k in ["speed", "pickup_radius"] else str(roundi(x))
	var vals := HBoxContainer.new()
	vals.add_theme_constant_override("separation", 10)
	vals.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tx.add_child(vals)
	vals.add_child(UiKit.text(show.call(now), 42, Color("6b5346")))
	if cost >= 0:
		vals.add_child(_center(Icon.make("right", 26, Color("2f8a45"))))
		vals.add_child(UiKit.text(show.call(then), 42, Color("2f8a45")))
	v.add_child(UiKit.wrap(UiKit.text(tr("WHY_" + k), 27, Color("8a6a4f")), true))
	v.add_child(UiKit.Pips.new(int(GameData.heroes["upgrades"]["max"]), have, col))
	var pay := UiKit.card(UiKit.GREEN if can else Color("a99c88"), 24, 7)
	var ps := pay.get_theme_stylebox("panel") as StyleBoxFlat
	ps.content_margin_top = 0
	ps.content_margin_bottom = 5
	pay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(pay)
	var pr := HBoxContainer.new()
	pr.alignment = BoxContainer.ALIGNMENT_CENTER
	pr.add_theme_constant_override("separation", 10)
	pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pay.add_child(pr)
	if cost >= 0:
		var ic := Hud.EmberIcon.new()
		ic.custom_minimum_size = Vector2(46, 46)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pr.add_child(ic)
	pr.add_child(UiKit.text(str(cost) if cost >= 0 else tr("MAX"), 42, Color.WHITE, 12))
	if k == _grown:
		bg.pivot_offset = Vector2(52, 52)
		bg.scale = Vector2.ONE * 1.5
		bg.create_tween().tween_property(bg, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	bt.pressed.connect(func() -> void:
		if not SaveData.buy(id, k):
			return
		_grown = k
		var up := HeroModel.tier(SaveData.hero_level(id)) > tier
		_heroes[_index].special()
		_boost = 1.0 if up else 0.55
		Sfx.play("merge" if up else "upgrade")
		rebuild(), CONNECT_DEFERRED)
	return bt


## Dort kiyafetli gelisim yolu.
class OutfitRoad extends Control:
	var level := 1
	var color := Color.WHITE

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var marks: Array[int] = [1, 5, 10, 15]
		resized.connect(func() -> void:
			for c in get_children():
				c.queue_free()
			for i in 4:
				var on := level >= marks[i]
				var b := UiKit.badge("helm" if on else "lock", 100, color if on else Color("b9ab95"))
				b.position = Vector2(_x(i) - 50, 8)
				add_child(b)
			queue_redraw())

	func _x(i: float) -> float:
		return 60.0 + (size.x - 120.0) * i / 3.0

	func _draw() -> void:
		var f := (level - 1) / 4.0 if level < 5 else 1.0 + (level - 5) / 5.0
		draw_line(Vector2(_x(0), 58), Vector2(_x(3), 58), UiKit.INK, 34)
		draw_line(Vector2(_x(0), 58), Vector2(_x(3), 58), Color("d9cbb0"), 22)
		draw_line(Vector2(_x(0), 58), Vector2(_x(minf(f, 3.0)), 58), Color("ffc53d"), 22)


func _item_color(key: String) -> Color:
	return Color(GameData.items["colors"][SaveData.rarity(key)])


func _items_page() -> void:
	var v := _sheet(1130)
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 14)
	v.add_child(slots)
	if not SaveData.items.has(_picked):
		_picked = ""
		_trying = false
		for s: String in SaveData.equip:
			_picked = SaveData.equip[s]
			break
		if _picked == "" and not SaveData.items.is_empty():
			_picked = SaveData.items.keys()[0]
	# Ustte: kahramanin uzerindekiler.
	for s: String in GameData.items["slots"]:
		slots.add_child(_slot_card(s))
	if _picked == "":
		var em := UiKit.wrap(UiKit.text(tr("NO_ITEMS"), 40, Color("8a6a4f")), true)
		em.size_flags_vertical = Control.SIZE_EXPAND_FILL
		em.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		v.add_child(em)
		return
	_item_info(v)
	var hl := UiKit.text(tr("BAG"), 34, Color("6b5346"))
	v.add_child(hl)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	sc.add_child(grid)
	var keys: Array = SaveData.items.keys()
	keys.sort_custom(func(a: String, c: String) -> bool: return SaveData.rarity(a) > SaveData.rarity(c) if SaveData.rarity(a) != SaveData.rarity(c) else a < c)
	for k: String in keys:
		grid.add_child(_bag_cell(k))


func _art(key: String, box: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = UiKit.item_art(key)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.position = box.position
	t.size = box.size
	return t


## Ustteki uc yuva: ne takili, ne bos.
func _slot_card(s: String) -> Button:
	var key: String = SaveData.equip.get(s, "")
	var bt := UiKit.button("", _item_color(key).lightened(0.35) if key else Color("d9cbb0"), 34, Vector2(0, 236))
	bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var c := VBoxContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.offset_bottom = -12
	c.offset_left = 8
	c.offset_right = -8
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	c.add_theme_constant_override("separation", -4)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bt.add_child(c)
	c.add_child(UiKit.wrap(UiKit.text(tr(s), 30, Color("6b5346")), true))
	if key:
		var a := _art(key, Rect2())
		a.custom_minimum_size = Vector2(120, 116)
		c.add_child(a)
	else:
		var e := Icon.make({"weapon": "sword", "armor": "armor", "ring": "ring"}[s], 100, Color("b3a38a"))
		e.custom_minimum_size = Vector2(120, 116)
		c.add_child(e)
	c.add_child(UiKit.wrap(UiKit.text(UiKit.item_name(key) if key else tr("EMPTY"), 29, UiKit.INK if key else Color("9a8a74")), true))
	if key:
		bt.pressed.connect(func() -> void:
			_picked = key
			_trying = false
			rebuild(), CONNECT_DEFERRED)
	return bt


## Secili esya: resmi, adi, etkisi, guce katkisi ve dugmeleri.
func _item_info(v: VBoxContainer) -> void:
	var slot := SaveData.slot_of(_picked)
	var worn: bool = SaveData.equip.get(slot, "") == _picked
	var hero: String = _order[_index]
	var info := UiKit.card(UiKit.SAND, 30, 6)
	v.add_child(info)
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 14)
	info.add_child(iv)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	iv.add_child(row)
	row.add_child(UiKit.item(_picked, 176))
	var tx := VBoxContainer.new()
	tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tx.alignment = BoxContainer.ALIGNMENT_CENTER
	tx.add_theme_constant_override("separation", -4)
	row.add_child(tx)
	tx.add_child(UiKit.text(UiKit.item_name(_picked), 44))
	tx.add_child(UiKit.text("%s, %s" % [tr(slot), UiKit.item_grade(_picked).to_lower()], 30, _item_color(_picked).darkened(0.35)))
	tx.add_child(UiKit.wrap(UiKit.text(UiKit.describe(SaveData.item_cfg(_picked), SaveData.item_scale(_picked)), 32, Color("6b5346"))))
	var gain := 0
	if worn:
		var off := SaveData.equip.duplicate()
		off.erase(slot)
		gain = SaveData.power(hero) - SaveData.power(hero, off)
	else:
		gain = SaveData.power_gain(hero, _picked)
	var say := tr("GIVES") % gain if worn else tr("WOULD") % ["+" if gain >= 0 else "", gain]
	tx.add_child(UiKit.text(say, 36, Color("2f8a45") if gain >= 0 else Color("c8402c")))
	var br := HBoxContainer.new()
	br.add_theme_constant_override("separation", 14)
	iv.add_child(br)
	var wb := UiKit.button(tr("TAKE_OFF") if worn else tr("EQUIP"), Color("d9573f") if worn else UiKit.GREEN, 38, Vector2(0, 96))
	wb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wb.pressed.connect(func() -> void:
		if worn:
			SaveData.unwear(slot)
		else:
			SaveData.wear(_picked)
			_heroes[_index].special()
		_trying = false
		Sfx.play("equip")
		rebuild(), CONNECT_DEFERRED)
	br.add_child(wb)
	var ok := SaveData.can_merge(_picked)
	var top := SaveData.rarity(_picked) >= (GameData.items["scale"] as Array).size() - 1
	var mb := UiKit.button(tr("MAX") if top else "%s %d/%d" % [tr("MERGE"), mini(SaveData.merge_pool(_picked), 3), int(GameData.items["merge_count"])], UiKit.PURPLE if ok else Color("a99c88"), 38, Vector2(0, 96))
	mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mb.pressed.connect(func() -> void:
		var out := SaveData.merge(_picked)
		if out:
			_picked = out
			Sfx.play("merge")
			_heroes[_index].special()
			rebuild(), CONNECT_DEFERRED)
	br.add_child(mb)
	if SaveData.can_melt(_picked):
		var xb := UiKit.button("%s +%d" % [tr("MELT"), int(GameData.items["melt"][SaveData.rarity(_picked)])], Color("e8733f"), 38, Vector2(0, 96))
		xb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		xb.pressed.connect(func() -> void:
			if SaveData.melt(_picked) > 0:
				Sfx.play("coin")
				if not SaveData.items.has(_picked):
					_picked = ""
				rebuild(), CONNECT_DEFERRED)
		br.add_child(xb)
	iv.add_child(UiKit.wrap(UiKit.text(tr("MERGE_HINT"), 26, Color("8a6a4f")), true))


## Cantadaki esya: resmi, adedi, takiliysa yesil tik, guclendirecekse yesil ok.
func _bag_cell(k: String) -> Button:
	var bt := UiKit.button("", _item_color(k).lightened(0.12), 34, Vector2(150, 150))
	bt.mouse_filter = Control.MOUSE_FILTER_PASS
	if k == _picked:
		for st: String in ["normal", "hover"]:
			var sb := bt.get_theme_stylebox(st) as StyleBoxFlat
			sb.border_color = Color("ffd23e")
			sb.set_border_width_all(9)
	bt.add_child(_art(k, Rect2(16, 12, 118, 118)))
	if int(SaveData.items[k]) > 1:
		var n := UiKit.text("x%d" % SaveData.items[k], 34, Color.WHITE, 12)
		n.position = Vector2(92, 96)
		bt.add_child(n)
	var worn: bool = SaveData.equip.get(SaveData.slot_of(k), "") == k
	if worn or SaveData.power_gain(_order[_index], k) > 0:
		var m := Mark.new()
		m.worn = worn
		m.position = Vector2(26, 28)
		bt.add_child(m)
	bt.pressed.connect(func() -> void:
		_picked = k
		_trying = true
		rebuild(), CONNECT_DEFERRED)
	return bt


## Yesil tik: takili. Sari ok: takarsan guclenirsin.
class Mark:
	extends Control
	var worn := false

	func _draw() -> void:
		HudDraw.disc(self, Vector2.ZERO, 24, UiKit.INK)
		HudDraw.disc(self, Vector2.ZERO, 19, Color("3fae52") if worn else Color("ffb21f"))
		if worn:
			Icon.paint(self, "check", Vector2.ZERO, 14)
		else:
			Icon._poly(self, Vector2.ZERO, 14.0, Color.WHITE, [0, -0.9, 0.85, 0.0, 0.32, 0.0, 0.32, 0.85, -0.32, 0.85, -0.32, 0.0, -0.85, 0.0])


func _talents_page() -> void:
	var v := _sheet(1240)
	var head := HBoxContainer.new()
	v.add_child(head)
	if SaveData.mastered():
		var su: Dictionary = GameData.talents["surplus"]
		var txt := "%s %d: %s" % [tr("SURPLUS"), SaveData.points(), UiKit.describe(su, SaveData.points())] if SaveData.points() > 0 else tr("SURPLUS_HINT")
		head.add_child(UiKit.wrap(UiKit.text(txt, 34, UiKit.PURPLE)))
	else:
		head.add_child(UiKit.wrap(UiKit.text("%s: %d" % [tr("POINTS"), SaveData.points()], 46, UiKit.PURPLE)))
	if not SaveData.talents.is_empty():
		var rb := UiKit.button(tr("RESET"), Color("a99c88"), 32, Vector2(330, 84))
		rb.pressed.connect(func() -> void:
			SaveData.reset_talents()
			rebuild(), CONNECT_DEFERRED)
		head.add_child(rb)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(cols)
	var brs: Array = GameData.talents["branches"]
	for b in brs.size():
		var col := Color(brs[b]["color"])
		var c := VBoxContainer.new()
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.add_theme_constant_override("separation", 10)
		cols.add_child(c)
		c.add_child(UiKit.wrap(UiKit.text(tr("B_" + brs[b]["id"]), 42, col.darkened(0.15)), true))
		for t in (brs[b]["nodes"] as Array).size():
			var n: Dictionary = brs[b]["nodes"][t]
			var have := int(SaveData.talents.get(n["id"], 0))
			var open_ := SaveData.is_open(b, t)
			var can := SaveData.can_learn(b, t)
			var bt := UiKit.button("", col.lightened(0.55) if can else (UiKit.SAND if open_ else Color("cfc3ae")), 30)
			bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bt.size_flags_vertical = Control.SIZE_EXPAND_FILL
			c.add_child(bt)
			var iv := VBoxContainer.new()
			iv.set_anchors_preset(Control.PRESET_FULL_RECT)
			iv.offset_left = 10
			iv.offset_right = -10
			iv.offset_bottom = -12
			iv.alignment = BoxContainer.ALIGNMENT_CENTER
			iv.add_theme_constant_override("separation", 2)
			iv.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bt.add_child(iv)
			iv.add_child(UiKit.badge(n["icon"] if open_ else "lock", 84, col if open_ else Color("9a8f80")))
			iv.add_child(UiKit.wrap(UiKit.text(tr(n["id"]), 31), true))
			var de := UiKit.wrap(UiKit.text(UiKit.describe(n, 1.0), 24, Color("7a5f55")), true)
			de.add_theme_constant_override("line_spacing", -6)
			iv.add_child(de)
			iv.add_child(UiKit.Pips.new(int(n["max"]), have, col))
			bt.pressed.connect(func() -> void:
				if SaveData.learn(b, t):
					_heroes[_index].attack()
					rebuild(), CONNECT_DEFERRED)


# ------------------------------------------------------------- kucuk cizimler
class NewsDot:
	extends Control
	func _draw() -> void:
		HudDraw.disc(self, Vector2.ZERO, 20, UiKit.INK)
		HudDraw.disc(self, Vector2.ZERO, 15, Color("ff4a3a"))


class AccountBar:
	extends Control
	var level := 1
	var ratio := 0.0

	func _draw() -> void:
		draw_style_box(Hud.box(UiKit.INK, 22), Rect2(56, 28, 300, 48))
		draw_style_box(Hud.box(Color("2a4068"), 16), Rect2(62, 34, 288, 36))
		if ratio > 0.02:
			draw_style_box(Hud.box(Color("7fd84f"), 16), Rect2(62, 34, 40 + 248 * ratio, 36))
		Icon.paint(self, "shield", Vector2(52, 54), 62, UiKit.INK)
		Icon.paint(self, "shield", Vector2(52, 53), 52, UiKit.PURPLE)
		var f := Hud.bold_font()
		var t := str(level)
		var o := Vector2(52 - f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x / 2, 67)
		draw_string_outline(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 48, 12, UiKit.INK)
		draw_string(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 48, Color.WHITE)


## Ana ekrandaki bolum yolu: secili bolum ortada, once ve sonrakiler yaninda. Dokununca harita.
class StageRoad:
	extends Control
	signal opened
	var n := 1

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed:
			Sfx.play("tap")
			opened.emit()

	func _draw() -> void:
		var f := Hud.bold_font()
		var reg := Stage.region_of(n)
		var t := "%s %d: %s" % [tr("STAGE"), n, tr("L%d" % n)]
		draw_string(f, Vector2(8, 44), t, HORIZONTAL_ALIGNMENT_LEFT, size.x - 260, 44, Color.WHITE)
		draw_string(f, Vector2(8, 44), tr(reg), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 16, 32, Color(GameData.levels["regions"][reg]["color"]).lightened(0.35))
		var y := 134.0
		var gap := size.x / 5.0
		var open := SaveData.unlocked()
		var total := Stage.count()
		var first := clampi(n - 2, 1, maxi(total - 4, 1))
		var x0 := gap * 0.5
		draw_line(Vector2(0, y), Vector2(size.x, y), Color("14213a"), 26)
		var done := clampf((mini(open, first + 4) - first + 0.5) * gap, 0.0, size.x) if open >= first else 0.0
		draw_line(Vector2(0, y), Vector2(done, y), UiKit.GOLD, 14)
		for i in 5:
			var k := first + i
			if k > total:
				break
			var c := Vector2(x0 + gap * i, y)
			var on := k == n
			var boss := (GameData.levels["campaign"][k - 1]["boss"] as String).begins_with("boss")
			var r := 58.0 if on else 42.0
			var stars := int(SaveData.stars.get("level_%02d" % k, 0))
			var col := Color("51648c")
			if k <= open:
				col = Color("f0492f") if boss else (UiKit.YELLOW if stars == 0 else UiKit.GREEN)
			HudDraw.disc(self, c + Vector2(0, 5), r + 7, Color("14213a"))
			HudDraw.disc(self, c, r + 6, Color.WHITE if on else Color("14213a"))
			HudDraw.disc(self, c, r, col)
			if k > open:
				Icon.paint(self, "lock", c, r * 0.5, Color("b9cbe8"))
			elif boss:
				Icon.paint(self, "skull", c + Vector2(0, -3), r * 0.6)
			else:
				var z := 60 if on else 44
				var w := f.get_string_size(str(k), HORIZONTAL_ALIGNMENT_LEFT, -1, z).x
				draw_string_outline(f, c + Vector2(-w / 2, z * 0.35), str(k), HORIZONTAL_ALIGNMENT_LEFT, -1, z, 12, UiKit.INK)
				draw_string(f, c + Vector2(-w / 2, z * 0.35), str(k), HORIZONTAL_ALIGNMENT_LEFT, -1, z)
			if k <= open:
				for q in 3:
					Icon.paint(self, "star", c + Vector2((q - 1) * 34, r + (26 if on else 24)), 17, Color("ffd23e") if q < stars else Color("51648c"))
