class_name Intro
extends Node3D
## Acilis sahnesi: gece, yuruyen kil ordusu, yanan fener ve logo.
## Oyun her acildiginda bir kez oynar; dokununca gecilir. Sonunda logo menudeki yerine oturur.

const A := 2.7          # ordu gorunur
const B := 5.0          # fener yanar
const C := 6.4          # logo iner
const END := 8.0
const FAR := Vector3(400, 0, 0)   # menu sahnesinden uzakta kurulur

static var _done := false

var _t := 0.0
var _cam: Camera3D
var _old_cam: Camera3D
var _env: Environment
var _mats: Array[ShaderMaterial] = []
var _pools: Array[InstPool] = []
var _heroes: Array[HeroModel] = []
var _glow: MeshInstance3D
var _embers: InstPool
var _ui: CanvasLayer
var _logo: TextureRect
var _text: Label
var _skip: Label
var _fade: ColorRect
var _bars: Array[ColorRect] = []
var _step := 0
var _lit := 0.0
var _ground: ShaderMaterial
var _leaving := false
var _lamp := 5.0        # kuledeki alevin yuksekligi


static func wanted() -> bool:
	if _done or not SaveData.enabled:
		return false
	_done = true
	return true


static func logo() -> TextureRect:
	var r := TextureRect.new()
	r.texture = load("res://assets/ui/logo_%s.png" % ("tr" if TranslationServer.get_locale().begins_with("tr") else "en"))
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Menudeki yeri; giris de ayni yere iner.
static func logo_rect(view: Vector2, safe_top: float) -> Rect2:
	var w := minf(view.x * 0.7, 760.0)
	return Rect2((view.x - w) / 2, safe_top + 92, w, w * 0.614)


func _ready() -> void:
	position = FAR
	var menu := get_parent() as Menu
	_old_cam = get_viewport().get_camera_3d()
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color("141433")
	_cam = Camera3D.new()
	_cam.fov = 40.0
	_cam.near = 0.3
	_cam.far = 90.0
	_cam.environment = _env
	add_child(_cam)
	_cam.make_current()
	_world()
	_ui = CanvasLayer.new()
	_ui.layer = 50
	add_child(_ui)
	var v := get_viewport().get_visible_rect().size
	for i in 2:
		var bar := ColorRect.new()
		bar.color = Color("0b0916")
		bar.size = Vector2(v.x, v.y * 0.13)
		bar.position.y = 0.0 if i == 0 else v.y * 0.87
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ui.add_child(bar)
		_bars.append(bar)
	_text = UiKit.text("", 60, Color("fff0cf"), 16)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.position = Vector2(60, v.y * 0.775)
	_text.size = Vector2(v.x - 120, 200)
	_ui.add_child(_text)
	var skip := UiKit.text(tr("IN_SKIP"), 32, Color(1, 1, 1, 0.6))
	skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skip.position = Vector2(0, v.y * 0.915)
	skip.size = Vector2(v.x, 50)
	_ui.add_child(skip)
	_skip = skip
	_logo = logo()
	_logo.visible = false
	_ui.add_child(_logo)
	_fade = ColorRect.new()
	_fade.color = Color("0b0916")
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	_ui.add_child(_fade)
	menu.ui.visible = false
	menu.set_process(false)   # menu arkada beklesin


func _mat(id := "toon_material") -> ShaderMaterial:
	var m := (load("res://models/%s.tres" % id) as ShaderMaterial).duplicate() as ShaderMaterial
	_mats.append(m)
	return m


func _world() -> void:
	var solid := _mat()
	var leaf := _mat()
	leaf.set_shader_parameter("sway", 0.02)
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(160, 160)
	g.mesh = pm
	_ground = ShaderMaterial.new()
	_ground.shader = load("res://shaders/intro_ground.gdshader")
	g.material_override = _ground
	add_child(g)
	# Fener kulesi, sur ve agaclar.
	var tower := GameData.model("lantern_tower")
	tower.scale = Vector3.ONE * 0.95
	add_child(tower)
	var box: AABB = GameData.model_mesh("lantern_tower").get_aabb()
	_lamp = box.end.y * 0.95 * 0.74
	for i in range(-4, 5):
		var w := GameData.model("wall_segment")
		w.position = Vector3(i * 2.6, 0, 2.6)
		if absi(i) > 0:
			add_child(w)
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if m != g:
			m.material_override = solid
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for id: String in ["tree_pine", "tree_round"]:
		var p := InstPool.create(self, GameData.model_mesh(id), 26)
		p.material_override = leaf
		p.begin()
		for i in 26:
			var side := -1.0 if i % 2 else 1.0
			p.add(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(1.0, 1.7)), Vector3(side * rng.randf_range(7.0, 20.0), 0, rng.randf_range(-12, 34))))
		p.end()
	for id: String in ["clay_soldier", "clay_shield", "clay_brute"]:
		var p := InstPool.create(self, GameData.soft_mesh(GameData.crowd_mesh(id, true), 0.12), 60, false, true)
		p.material_override = solid
		_pools.append(p)
	for i in 3:
		var h := HeroModel.create(["mage", "warrior", "ranger"][i], true)
		h.position = Vector3((i - 1) * 1.7, 0, 5.2 + (0.7 if i == 1 else 0.0))
		h.scale = Vector3.ONE * 0.95
		add_child(h)
		h.dress({})
		_heroes.append(h)
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	var gm := ShaderMaterial.new()
	gm.shader = load("res://shaders/glow.gdshader")
	q.material = gm
	_embers = InstPool.create(self, q, 60, true)
	_glow = MeshInstance3D.new()
	_glow.mesh = q.duplicate()
	(_glow.mesh as QuadMesh).material = gm.duplicate()
	add_child(_glow)


func _input(ev: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	var tap := (ev is InputEventScreenTouch or ev is InputEventMouseButton or ev is InputEventKey) and ev.is_pressed()
	if tap and _t > 0.4 and not _leaving:
		_leave()


func _process(dt: float) -> void:
	_t += minf(dt, 0.05)   # yuklenirken takilan kare sahneyi atlatmasin
	if not _leaving:
		_fade.color.a = maxf(1.0 - _t / 0.7, absf(_t - A) < 0.25 and 1.0 - absf(_t - A) / 0.25 or 0.0)
		_script()
	_lit = move_toward(_lit, 1.0 if _t > B - 0.9 else 0.0, dt * 1.6)
	_paint()
	_camera()
	_army()
	for i in 3:
		_heroes[i].set_run(0.0, dt)


## Metin, ses ve logo sirasi.
func _script() -> void:
	if _step == 0 and _t > 0.5:
		_step = 1
		_say("IN1")
		Sfx.play("horn")
	elif _step == 1 and _t > A:
		_step = 2
		_say("IN2")
	elif _step == 2 and _t > B - 0.9:
		_step = 3
		Sfx.play("upgrade")
		for h in _heroes:
			h.special()
	elif _step == 3 and _t > B + 0.35:
		_step = 4
		_say("")
		_drop()
	elif _step == 4 and _t > END:
		_leave()


func _say(key: String) -> void:
	var tw := create_tween()
	tw.tween_property(_text, "modulate:a", 0.0, 0.15)
	tw.tween_callback(func() -> void: _text.text = tr(key) if key else "")
	tw.tween_property(_text, "modulate:a", 1.0, 0.35)


func _drop() -> void:
	var v := get_viewport().get_visible_rect().size
	var w := v.x * 0.94
	_logo.visible = true
	_logo.size = Vector2(w, w * 0.614)
	_logo.position = Vector2((v.x - w) / 2, v.y * 0.13)
	_logo.pivot_offset = _logo.size / 2
	_logo.scale = Vector2.ONE * 2.6
	_logo.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(_logo, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_logo, "modulate:a", 1.0, 0.18)
	tw.tween_callback(Sfx.play.bind("boom")).set_delay(0.22)
	tw.tween_property(_skip, "modulate:a", 0.0, 0.3)
	for i in 2:
		tw.tween_property(_bars[i], "position:y", -v.y * 0.14 if i == 0 else v.y, 0.4).set_ease(Tween.EASE_IN)


## Perde kapanir, menu acilir, logo menudeki yerine ucar.
func _leave() -> void:
	_leaving = true
	var menu := get_parent() as Menu
	var v := get_viewport().get_visible_rect().size
	var to := logo_rect(v, menu._safe().x)
	if not _logo.visible:
		_logo.visible = true
		_logo.position = to.position
		_logo.size = to.size
		_logo.modulate.a = 0.0
	_ui.move_child(_logo, -1)
	var tw := create_tween()
	tw.tween_property(_fade, "color", Color("fff1c9"), 0.28)
	tw.parallel().tween_property(_text, "modulate:a", 0.0, 0.2)
	tw.parallel().tween_property(_skip, "modulate:a", 0.0, 0.2)
	tw.tween_callback(func() -> void:
		set_process(false)
		visible = false
		for b in _bars:
			b.queue_free()
		_old_cam.make_current()
		menu.ui.visible = true
		menu._wake(0.6)
		menu.set_process(true))
	tw.tween_property(_fade, "color:a", 0.0, 0.45)
	tw.parallel().tween_property(_logo, "position", to.position, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_logo, "size", to.size, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_logo, "modulate:a", 1.0, 0.3)
	tw.tween_callback(queue_free)


## Gece -> fener isigi. Tum renkler tek bir _lit degerinden gelir.
func _paint() -> void:
	var k := smoothstep(0.0, 1.0, _lit)
	var col := Vector3(0.30, 0.34, 0.62).lerp(Vector3(1.0, 0.95, 0.86), k)
	for m in _mats:
		m.set_shader_parameter("tint", col)
	_ground.set_shader_parameter("lit", k)
	_env.background_color = Color("141433").lerp(Color("ffb465"), k)
	var flick := 1.0 + sin(_t * 13.0) * 0.04 + sin(_t * 7.3) * 0.05
	_glow.visible = _t > A
	_glow.position = Vector3(0, _lamp, 0.8)
	_glow.scale = Vector3.ONE * (1.6 + k * 6.5) * flick
	for h in _heroes:
		h.visible = _t > A - 0.2
		h.mat.set_shader_parameter("tint", col)
	_embers.begin()
	for i in 60:
		var f := fmod(_t * (0.22 + 0.13 * fmod(i * 0.37, 1.0)) + i * 0.619, 1.0)
		var a := i * 2.4
		var r := 0.6 + f * (2.0 + k * 5.0)
		var s := sin(f * PI) * (0.06 + 0.16 * k)
		var n := _embers.add(Transform3D(Basis.from_scale(Vector3.ONE * maxf(s, 0.001)), Vector3(cos(a) * r, _lamp - 1.2 + f * 6.0, 1.2 + sin(a) * r)))
		_embers.multimesh.set_instance_color(n, Color("ffb23e") if i % 3 else Color("ff6a2a"))
	_embers.end()


func _camera() -> void:
	if _t < A:
		# Yerden, ordunun onunde geri cekilen kamera.
		var k := _t / A
		_cam.position = Vector3(-2.2 + k * 1.8, 1.7 + k * 1.5, 13.0 - k * 2.0)
		_cam.look_at(FAR + Vector3(0.2, -0.2, 26.0))
	else:
		var k := 1.0 - exp(-(_t - A) * 0.75)
		_cam.position = Vector3(5.0 - k * 5.0, 1.2 + k * 1.6, 15.0 + k * 6.0)
		_cam.look_at(FAR + Vector3(0, 2.6 + k * 1.2, 0))
		if _t > B + 0.55 and _t < B + 0.85:
			_cam.h_offset = randf_range(-0.07, 0.07)
			_cam.v_offset = randf_range(-0.07, 0.07)
		else:
			_cam.h_offset = 0.0
			_cam.v_offset = 0.0


## Ordu kameraya dogru yurur; ikinci planda gorunmez.
func _army() -> void:
	for p in _pools:
		p.visible = _t < A
		p.begin()
	if _t < A:
		for i in 64:
			var row := i / 8
			var col := i % 8
			var kind := 2 if i in [19, 36, 45] else (1 if (i * 7) % 5 == 0 else 0)
			var pos := Vector3((col - 3.5) * 1.35 + sin(i * 5.1) * 0.22, 0, 23.0 + row * 1.7 + cos(i * 3.3) * 0.25 - _t * 1.35)
			var n := _pools[kind].add(Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * (0.95 if kind == 2 else 1.0)), pos))
			_pools[kind].multimesh.set_instance_custom_data(n, Color(0.0, fmod(_t * 7.0 + i * 1.7, TAU), 0.0, 1.0))
	for p in _pools:
		p.end()
