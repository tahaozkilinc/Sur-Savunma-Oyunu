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
var _bump := 0.0
var _hurt := 0.0
var _touch := -1
var _origin := Vector2.ZERO
var _knob := Vector2.ZERO
var _fps: Label
var _pause: Control
var _shown := -1
var _wave_shown := -1
var special: SpecialButton
var _xp: XpBar
var _picking := false
var _boss: BossBar
var _count: Label          # kirilan asker sayaci
var _count_bump := 0.0
var _streak: Label         # "50 KIRILDI!"
var _streak_t := 9.0
var _tip: Tip
static var _told := false  # "Nasil oynanir" karti bu acilista gosterildi mi
var _run := 0              # ara vermeden kirilan asker
var _run_gap := 0.0

const STREAKS := [10, 25, 50, 75, 100, 150, 200, 250, 300, 400, 500]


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
	var p := UiKit.button("II", Color("2a4068"), 46, Vector2(104, 100))
	p.position = Vector2(28, top)
	p.pressed.connect(func() -> void: _set_pause(true))
	_root.add_child(p)
	_xp = XpBar.new()
	_xp.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_xp.position = Vector2(-190, top + 70)
	_root.add_child(_xp)
	_boss = BossBar.new()
	_boss.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss.position = Vector2(-330, top + 128)
	_boss.visible = false
	_root.add_child(_boss)
	var skull := Icon.make("skull", 52)
	skull.position = Vector2(34, top + 116)
	skull.size = Vector2(52, 52)
	_root.add_child(skull)
	_count = label("0", 50)
	_count.position = Vector2(96, top + 106)
	_count.pivot_offset = Vector2(0, 36)
	_root.add_child(_count)
	_streak = label("", 78)
	_streak.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_streak.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_streak.position.y = top + 210
	_streak.modulate.a = 0.0
	_streak.visible = false
	_root.add_child(_streak)
	_tip = Tip.new()
	_tip.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_tip.position = Vector2(-470, top + 262)
	_root.add_child(_tip)
	special = SpecialButton.new()
	_root.add_child(special)
	_fps = label("", 34)
	_fps.position = Vector2(32, top + 176)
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
	return UiKit.button(t, col, 52, Vector2(620, 126))


func prewarm() -> void:
	_draw.queue_redraw()


func gold_bump() -> void:
	_bump = 1.0


## Asker kirildi: sayac ziplar, seri uzadikca buyuk yazi cikar.
func killed() -> void:
	_count_bump = 1.0
	_run = _run + 1 if _run_gap < 1.4 else 1
	_run_gap = 0.0
	if _run in STREAKS:
		var k := STREAKS.find(_run)
		_streak.text = "%d %s" % [_run, tr("STREAK")]
		_streak.add_theme_color_override("font_color", Color("fff3d2").lerp(Color("ff8a2b"), minf(k / 5.0, 1.0)))
		_streak_t = 0.0
		Sfx.play("merge", -4.0, 0.85 + 0.06 * minf(k, 6))


func _tick_kills(dt: float) -> void:
	_run_gap += dt
	_count.text = str(b.kills)
	_count_bump = maxf(_count_bump - dt * 6.0, 0.0)
	_count.scale = Vector2.ONE * (1.0 + 0.22 * _count_bump)
	_streak.visible = _streak_t < 1.3
	if _streak.visible:
		_streak_t += dt
		_streak.pivot_offset = _streak.size * 0.5
		_streak.scale = Vector2.ONE * (1.0 + 0.9 * pow(maxf(1.0 - _streak_t / 0.18, 0.0), 2.0))
		_streak.modulate.a = clampf((1.3 - _streak_t) * 3.0, 0.0, 1.0)


func hurt_flash() -> void:
	_hurt = 1.0


func wave_started() -> void:
	Sfx.play("horn")
	_wave.pivot_offset = _wave.size / 2
	_wave.scale = Vector2.ONE * 1.6
	create_tween().tween_property(_wave, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func tick(dt: float) -> void:
	_tick_kills(dt)
	if b.gold != _shown:
		_shown = b.gold
		_gold.text = str(b.gold)
	_bump = maxf(_bump - dt * 5.0, 0.0)
	if _gold_box.scale.x != 1.0 + _bump * 0.1:
		_gold_box.pivot_offset = _gold_box.size * Vector2(1, 0.5)
		_gold_box.scale = Vector2.ONE * (1.0 + _bump * 0.1)
	special.position = _root.size - Vector2(158, 230)
	special.tick(b.hero, dt)
	_xp.tick(b)
	_boss.tick(b.enemies.boss)
	_tip.show_tip(b.guide.tip if b.guide else "", b.hero.id, dt)
	_streak.position.y = _tip.position.y + (190.0 if _tip.visible else -52.0)
	_hurt = maxf(_hurt - dt * 2.5, 0.0)
	if b.wave != _wave_shown:
		_wave_shown = b.wave
		_wave.text = "" if b.wave < 1 else ("%s %d" % [tr("WAVE"), b.wave] if b.level["mode"] == "endless" else "%s %d/%d" % [tr("WAVE"), b.wave, b.wave_count()])
	if GameData.show_fps:
		# "is": oyunun islemci suresi. FPS dusuk, is kucukse sorun ekran kartidir.
		_fps.text = "%d FPS  is %.1f ms  %d%%  %d cizim" % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			int(Quality.STEPS[Quality.step] * 100), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]
	elif _fps.text != "":
		_fps.text = ""
	_draw.queue_redraw()


func _unhandled_input(ev: InputEvent) -> void:
	if get_tree().paused or b.bot or b.over:
		return
	if ev is InputEventScreenTouch:
		var t := ev as InputEventScreenTouch
		if t.pressed and special.hit(t.position):
			special.fire(b.hero)
		elif t.pressed and _touch < 0:
			_press(t.index, t.position)
		elif not t.pressed and t.index == _touch:
			_release()
	elif ev is InputEventScreenDrag and (ev as InputEventScreenDrag).index == _touch:
		_drag((ev as InputEventScreenDrag).position)
	elif ev is InputEventKey and ev.pressed and not ev.echo and (ev as InputEventKey).keycode == KEY_SPACE:
		special.fire(b.hero)
	elif ev is InputEventMouseButton and ev.device != InputEvent.DEVICE_ID_EMULATION:
		var m := ev as InputEventMouseButton
		if m.button_index == MOUSE_BUTTON_LEFT:
			if m.pressed and special.hit(m.position):
				special.fire(b.hero)
			elif m.pressed:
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
	const R := 92.0
	# Parmak halkanin disina cikinca halka parmagi izler, yon degistirmek kolay kalir.
	if v.length() > R:
		_origin = p - v.normalized() * R
		v = p - _origin
	# Kisa bir kaydirma tam hiza yeter; olu bolge kucuk.
	b.hero.move = v.normalized() * clampf((v.length() - 6.0) / 42.0, 0.35, 1.0) if v.length() > 10.0 else Vector2.ZERO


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
	var s := UiKit.style(UiKit.PAPER, 56, 18)
	s.set_content_margin_all(52)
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
	if on and (b.over or _pause or _picking):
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
		["SETTINGS", Color("4b86cf"), _settings],
		["RESTART", Color("d98a3a"), _restart],
		["HEROES", Color("8a5fd0"), _to_menu],
	]
	for it: Array in items:
		var bt := button(tr(it[0]), it[1])
		bt.pressed.connect(it[2], CONNECT_DEFERRED)
		v.add_child(bt)


func _settings() -> void:
	_pause.queue_free()
	var v := _panel()
	_pause = v.get_meta("dim")
	_title(v, tr("SETTINGS"))
	UiKit.setting_rows(v, b.song)
	var how := button(tr("HOW"), Color("4b86cf"))
	how.pressed.connect(_how, CONNECT_DEFERRED)
	v.add_child(how)
	var bt := button(tr("BACK"), UiKit.YELLOW)
	bt.pressed.connect(func() -> void:
		_set_pause(false)
		_set_pause(true), CONNECT_DEFERRED)
	v.add_child(bt)


## Dusen esyanin tanitimi: resmi, adi, kademesi ve ne ise yaradigi.
func loot_banner(key: String) -> void:
	var col := Color(GameData.items["colors"][SaveData.rarity(key)])
	var p := UiKit.card(UiKit.PAPER, 36, 9)
	(p.get_theme_stylebox("panel") as StyleBoxFlat).border_color = col.darkened(0.25)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_root.add_child(line)
	line.add_child(p)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(row)
	row.add_child(UiKit.item(key, 170, b.hero.id))
	var tx := VBoxContainer.new()
	tx.alignment = BoxContainer.ALIGNMENT_CENTER
	tx.custom_minimum_size.x = 420
	tx.add_theme_constant_override("separation", -4)
	tx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(tx)
	tx.add_child(UiKit.text(tr("LOOT"), 34, Color("8a6a4f")))
	tx.add_child(UiKit.text(UiKit.item_name(key, b.hero.id), 52))
	tx.add_child(UiKit.text(UiKit.item_grade(key), 36, col.darkened(0.3)))
	tx.add_child(UiKit.text(UiKit.describe(SaveData.item_cfg(key), SaveData.item_scale(key)), 34, Color("2f8a45")))
	var y := _xp.position.y + 230
	line.position.y = y - 60
	line.modulate.a = 0.0
	var tw := line.create_tween()
	tw.tween_property(line, "modulate:a", 1.0, 0.15)
	tw.parallel().tween_property(line, "position:y", y, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.4)
	tw.tween_property(line, "modulate:a", 0.0, 0.3)
	tw.tween_callback(line.queue_free)


func _to_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file.call_deferred("res://scenes/menu.tscn")


func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene.call_deferred()


func show_result(won: bool, stars: int, gain: Dictionary) -> void:
	_release()
	special.visible = false
	await get_tree().create_timer(1.6).timeout
	var v := _panel()
	var row := StarRow.new()
	row.stars = stars
	row.custom_minimum_size = Vector2(760, 210)
	var endless: bool = b.level["mode"] == "endless"
	if stars > 0:
		v.add_child(row)
	_title(v, tr("ENDLESS_OVER") % maxi(b.wave - 1, 0) if endless else tr("WIN" if won else "LOSE"))
	if gain["record"]:
		_title(v, tr("NEW_BEST"), 50)
	_title(v, "%d:%02d   |   %s %d   |   %s %d%%" % [int(b.time) / 60, int(b.time) % 60,
		tr("STAT_KILLS"), b.kills, tr("STAT_WALL"), roundi(b.wall.hp / b.wall.max_hp * 100)], 38)
	var rw := HBoxContainer.new()
	rw.alignment = BoxContainer.ALIGNMENT_CENTER
	rw.add_theme_constant_override("separation", 22)
	v.add_child(rw)
	var ei := EmberIcon.new()
	ei.custom_minimum_size = Vector2(96, 96)
	_reward(rw, ei, "+%d" % gain["ember"], Color("ff8a2b"))
	if int(gain["points"]) > 0:
		_reward(rw, UiKit.badge("tree", 96, UiKit.PURPLE), "+%d" % gain["points"], UiKit.PURPLE)
	for k: String in gain["loot"]:
		var col := Color(GameData.items["colors"][SaveData.rarity(k)])
		_reward(rw, UiKit.item(k, 150, b.hero.id), "%s\n%s" % [UiKit.item_name(k, b.hero.id), UiKit.item_grade(k)], col.darkened(0.3))
	if int(gain["ember"]) > 0 and Shop.ads_left("double") > 0:
		var db := button(tr("AD_DOUBLE") % int(gain["ember"]), UiKit.PURPLE)
		db.pressed.connect(func() -> void:
			Shop.watch("double", func(ok: bool) -> void:
				if ok:
					SaveData.add_ember(int(gain["ember"]))
					Sfx.play("buy")
					db.disabled = true
					db.text = tr("AD_DOUBLED") % (int(gain["ember"]) * 2)
					UiKit.paint(db, Color("a99c88"))))
		v.add_child(db)
	if Stage.pick["mode"] == "campaign" and won and not Stage.pick["hard"] and int(Stage.pick["n"]) < Stage.count():
		var nb := button(tr("NEXT_STAGE"), UiKit.YELLOW)
		nb.pressed.connect(func() -> void:
			Stage.pick["n"] = int(Stage.pick["n"]) + 1
			SaveData.last = Stage.pick["n"]
			SaveData.store()
			_restart())
		v.add_child(nb)
	var bt := button(tr("AGAIN"), UiKit.GREEN)
	bt.pressed.connect(_restart)
	v.add_child(bt)
	var hb := button(tr("HEROES"), Color("4b86cf"))
	hb.pressed.connect(_to_menu)
	v.add_child(hb)


## Sur yikilmak uzere: reklam izleyip bir kez devam etme hakki.
func show_revive(done: Callable) -> void:
	_release()
	_picking = true
	get_tree().paused = true
	Sfx.play("warn")
	var v := _panel()
	_title(v, tr("REVIVE"), 64)
	_title(v, tr("REVIVE_NOTE"), 38)
	var close := func(ok: bool) -> void:
		_picking = false
		get_tree().paused = false
		(v.get_meta("dim") as Node).queue_free()
		done.call(ok)
	var yes := button(tr("REVIVE_YES"), UiKit.GREEN)
	yes.pressed.connect(func() -> void:
		Shop.watch("revive", func(ok: bool) -> void:
			if ok:
				close.call(true)))
	v.add_child(yes)
	var no := button(tr("REVIVE_NO"), Color("35507d"))
	no.pressed.connect(close.bind(false))
	v.add_child(no)


func _reward(row: HBoxContainer, icon: Control, t: String, col: Color) -> void:
	var c := VBoxContainer.new()
	c.custom_minimum_size.x = 210
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	c.add_child(icon)
	c.add_child(UiKit.wrap(UiKit.text(t, 34, col), true))
	row.add_child(c)


## Seviye atlayinca uc guc karti. Oyun secim yapilana kadar durur.
func show_powers(list: Array[String]) -> void:
	_release()
	_picking = true
	get_tree().paused = true
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.06, 0.14, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(cc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 28)
	cc.add_child(v)
	var t := UiKit.text("%s %d!" % [tr("LEVEL"), b.xp_level - b._pending_picks], 84, Color("ffd23e"), 22)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var t2 := UiKit.text(tr("PICK"), 50, Color.WHITE, 14)
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t2)
	Sfx.play("level")
	var born := Time.get_ticks_msec()
	for i in list.size():
		var id := list[i]
		var p: Dictionary = GameData.powers["list"][id]
		var have := int(b.powers.get(id, 0))
		var col: Color = b.hero.color if p.has("hero") else Color(["e8573f", "4b86cf", "3aa66a"][i % 3])
		var bt := UiKit.button("", UiKit.PAPER, 40, Vector2(920, 236))
		v.add_child(bt)
		var row := HBoxContainer.new()
		row.set_anchors_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 34
		row.offset_right = -34
		row.offset_bottom = -8
		row.add_theme_constant_override("separation", 32)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bt.add_child(row)
		row.add_child(UiKit.badge(p["icon"], 164, col))
		var tx := VBoxContainer.new()
		tx.alignment = BoxContainer.ALIGNMENT_CENTER
		tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tx.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(tx)
		tx.add_child(UiKit.text(tr("P_" + id), 54))
		tx.add_child(UiKit.wrap(UiKit.text(tr("D_" + id), 38, Color("7a5f55"))))
		if not p.has("wall_heal") and not p.has("extra"):
			# Dolu kutular eldeki seviye; yanip sonen kutu bu secimle gelecek.
			var pp := UiKit.Pips.new(int(p["max"]), have, col)
			pp.next = true
			pp.custom_minimum_size = Vector2(46 * int(p["max"]), 20)
			pp.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			pp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var pr := HBoxContainer.new()
			pr.add_theme_constant_override("separation", 20)
			pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tx.add_child(pr)
			pr.add_child(pp)
			pr.add_child(UiKit.text(tr("NEW") if have == 0 else "%s %d > %d" % [tr("LEVEL"), have, have + 1], 32, Color("e8573f") if have == 0 else Color("2f8a45")))
		bt.modulate.a = 0.0
		var tw := bt.create_tween()
		tw.tween_interval(0.08 * i)
		tw.tween_property(bt, "modulate:a", 1.0, 0.15)
		bt.pressed.connect(func() -> void:
			# Oynarken yanlislikla dokunma secim sayilmasin.
			if not _picking or Time.get_ticks_msec() - born < 450:
				return
			_picking = false
			Sfx.play("pick")
			dim.queue_free()
			get_tree().paused = false
			b.take_power(id))


## Duraklatmadan acilan "Nasil oynanir" sayfasi.
func _how() -> void:
	_pause.queue_free()
	var v := _panel()
	_pause = v.get_meta("dim")
	_title(v, tr("HOW"))
	UiKit.how_rows(v, b.hero.id)
	var bt := button(tr("BACK"), UiKit.YELLOW)
	bt.pressed.connect(_settings, CONNECT_DEFERRED)
	v.add_child(bt)


## Ilk savas: once kisa anlatim karti, sonra adim adim ipuclari.
func _teach() -> void:
	b.guide.coach = true
	if _told:
		return
	_told = true
	_picking = true
	get_tree().paused = true
	var v := _panel()
	_title(v, tr("HOW"))
	UiKit.how_rows(v, b.hero.id)
	var go := button(tr("BATTLE"), UiKit.YELLOW)
	go.pressed.connect(func() -> void:
		_picking = false
		get_tree().paused = false
		(v.get_meta("dim") as Node).queue_free())
	v.add_child(go)


## Bolum basi: adi, varsa hikaye ve yeni gelen dusman ya da kule.
func intro() -> void:
	var lv := b.level
	if lv.has("tutorial") and not SaveData.beaten(1) and not "--bot" in " ".join(OS.get_cmdline_user_args()):
		_teach()
		return
	if lv.has("tutorial") or b.bot or "--bot" in " ".join(OS.get_cmdline_user_args()):
		return
	var n := int(lv["n"])
	var title := tr("M_" + lv["mode"])
	var fresh := ""
	var story := ""
	if lv["mode"] == "campaign":
		title = "%s %d: %s" % [tr("STAGE"), n, tr("L%d" % n)]
		if not Stage.pick["hard"] and not SaveData.beaten(n):
			fresh = GameData.levels["campaign"][n - 1].get("new", "")
			if (n - 1) % int(GameData.levels["region_size"]) == 0:
				story = tr("ST_" + lv["region"])
			elif fresh.begins_with("boss"):
				story = tr("ST_" + fresh)
	if story == "" and fresh == "" and (lv["rules"] as Array).is_empty():
		var c := UiKit.text(title, 62, Color.WHITE, 18)
		c.set_anchors_preset(Control.PRESET_CENTER_TOP)
		c.grow_horizontal = Control.GROW_DIRECTION_BOTH
		c.position.y = 330
		_root.add_child(c)
		var tw := c.create_tween()
		tw.tween_interval(2.0)
		tw.tween_property(c, "modulate:a", 0.0, 0.5)
		tw.tween_callback(c.queue_free)
		return
	_picking = true
	get_tree().paused = true
	var v := _panel()
	_title(v, title, 60)
	if story:
		var l := UiKit.wrap(UiKit.text(story, 40, Color("6b5346")), true)
		l.custom_minimum_size.x = 760
		v.add_child(l)
	if fresh:
		var card := UiKit.card(UiKit.SAND, 34, 8)
		v.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 26)
		card.add_child(row)
		row.add_child(ModelView.make("arrow_tower_1" if fresh == "road_tower" else fresh + ("_1" if fresh.ends_with("_tower") else ""), 230))
		var tx := VBoxContainer.new()
		tx.alignment = BoxContainer.ALIGNMENT_CENTER
		tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(tx)
		tx.add_child(UiKit.text(tr("NEW_TAG"), 34, Color("e8573f")))
		tx.add_child(UiKit.text(tr("N_" + fresh), 54))
		var d := tr("ND_" + fresh)
		if d != "" and d != "ND_" + fresh:
			tx.add_child(UiKit.wrap(UiKit.text(d, 36, Color("7a5f55"))))
	for r: String in lv["rules"]:
		var rw := HBoxContainer.new()
		rw.add_theme_constant_override("separation", 22)
		rw.add_child(UiKit.badge(GameData.modes["mutators"][r]["icon"], 104, UiKit.PURPLE))
		var t := UiKit.wrap(UiKit.text(tr("MU_" + r), 38))
		t.custom_minimum_size.x = 620
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rw.add_child(t)
		v.add_child(rw)
	var go := button(tr("BATTLE"), UiKit.YELLOW)
	go.pressed.connect(func() -> void:
		_picking = false
		get_tree().paused = false
		(v.get_meta("dim") as Node).queue_free())
	v.add_child(go)


## Ogreticinin tek cumlelik ipucu: simge ve yazi.
class Tip:
	extends PanelContainer
	const LOOK := {"move": ["boot", "4b86cf"], "fight": ["sword", "e8573f"], "coin": ["coin", "d98a3a"], "build": ["tower", "3aa66a"],
		"special": ["star", "8a5fd0"], "grow": ["tower", "3aa66a"], "repair": ["hammer", "e8573f"], "goal": ["wall", "4b86cf"]}
	var _id := ""
	var _row: HBoxContainer

	func _ready() -> void:
		add_theme_stylebox_override("panel", UiKit.style(UiKit.PAPER, 40, 10))
		custom_minimum_size = Vector2(940, 0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false
		_row = HBoxContainer.new()
		_row.add_theme_constant_override("separation", 26)
		_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_row)

	func show_tip(id: String, hero: String, dt: float) -> void:
		scale = scale.lerp(Vector2.ONE, 1.0 - exp(-14.0 * dt))
		if id == _id:
			return
		_id = id
		visible = id != ""
		if id == "":
			return
		for c in _row.get_children():
			_row.remove_child(c)
			c.queue_free()
		var icon: String = UiKit.HERO_ICON[hero] if id in ["special", "fight"] else LOOK[id][0]
		_row.add_child(UiKit.badge(icon, 112, Color(LOOK[id][1])))
		var l := UiKit.wrap(UiKit.text(tr("TIP_" + id), 44))
		l.custom_minimum_size.x = 740   # genislik belli olmazsa satir sayisi, kutu boyu yanlis cikar
		l.size = Vector2(740, 0)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_row.add_child(l)
		_fit.call_deferred()
		pivot_offset = Vector2(470, 70)
		scale = Vector2.ONE * 0.8
		Sfx.play("open", -8.0)

	func _fit() -> void:
		reset_size()


## Patronun ekranin ustundeki can cubugu.
class BossBar:
	extends Control
	var _k := -1
	var _id := ""

	func tick(e: EnemySystem.Enemy) -> void:
		visible = e != null
		if e == null:
			return
		var k := ceili(200.0 * maxf(e.hp, 0.0) / e.max_hp)
		if k != _k or _id != e.type:
			_k = k
			_id = e.type
			queue_redraw()

	func _draw() -> void:
		draw_style_box(Hud.box(UiKit.INK, 18), Rect2(0, 40, 660, 40))
		if _k > 3:
			draw_style_box(Hud.box(Color("e8412e"), 13), Rect2(6, 46, 648.0 * _k / 200.0, 28))
		var f := Hud.bold_font()
		var t := tr("N_" + _id)
		var o := Vector2(330 - f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x / 2, 34)
		draw_string_outline(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, 12, UiKit.INK)
		draw_string(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color("ffd9c2"))


class XpBar:
	extends Control
	var _k := -1
	var _lv := 1

	func tick(b: Battle) -> void:
		var k := int(100.0 * b.xp / b.xp_need())
		if k != _k or _lv != b.xp_level:
			_k = k
			_lv = b.xp_level
			queue_redraw()

	func _draw() -> void:
		draw_style_box(Hud.box(UiKit.INK, 20), Rect2(10, 2, 380, 46))
		draw_style_box(Hud.box(Color("4b3a70"), 15), Rect2(16, 8, 368, 34))
		if _k > 3:
			draw_style_box(Hud.box(Color("8f6bff"), 15), Rect2(16, 8, 368.0 * _k / 100.0, 34))
		var f := Hud.bold_font()
		var t := "%s %d" % [tr("LEVEL"), _lv]
		var o := Vector2(200 - f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x / 2, 37)
		draw_string_outline(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 10, UiKit.INK)
		draw_string(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color.WHITE)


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
		HudDraw.disc(self, c, r, Color("c9761a"))
		HudDraw.disc(self, c, r * 0.9, Color("ffc02e"))
		HudDraw.disc(self, c, r * 0.68, Color("f0a21f"))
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
