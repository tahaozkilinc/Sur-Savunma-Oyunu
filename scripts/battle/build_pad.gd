class_name BuildPad
extends Node3D
## Yerdeki fiyatli alan. Uzerinde durunca altin akar, dolunca insa olur.
## Kurulan kulenin yakinina gelince altin kuleye akar, dolunca kule yukselir.

const HALF := 1.05
const REACH := 3.4        # kuleye bu kadar yaklasmak yeter
const REACH_ARCHER := 1.6 # okcu yeri kahramanin evine yakin: yanlislikla akmasin

var b: Battle
var cfg: Dictionary
var type := ""
var built := 0          # kule seviyesi ya da okcu sayisi
var paid := 0
var active := false
var tower: Tower
var _stand := 0.0
var _flow := 0.0
var _appear := 0.0
var _t := 0.0
var _pulse := 0.0
var _label: Label3D
var _coin: Node3D
var _icon: Node3D
var _fill: MeshInstance3D
var _frame: Node3D


func _ready() -> void:
	type = cfg["type"]
	position = Vector3(cfg["x"], b.world.height(cfg["x"], cfg["z"]), cfg["z"])
	_frame = Node3D.new()
	add_child(_frame)
	_quad(_frame, Vector2(HALF * 2, HALF * 2), Vector3(0, 0.07, 0), Color(0.1, 0.3, 0.16, 0.55))
	_fill = _quad(_frame, Vector2(HALF * 2, HALF * 2), Vector3(0, 0.08, 0), Color(1, 0.83, 0.25, 0.6))
	for i in 4:
		var side := Node3D.new()
		side.rotation.y = i * PI / 2
		_frame.add_child(side)
		for s: float in [-1.0, 1.0]:
			_quad(side, Vector2(0.55, 0.12), Vector3(s * (HALF - 0.22), 0.09, HALF), Color(1, 1, 1, 0.95))
		_quad(side, Vector2(0.4, 0.12), Vector3(0, 0.09, HALF), Color(1, 1, 1, 0.95))
	_label = Label3D.new()
	_label.font = Hud.bold_font()
	_label.font_size = 120
	_label.pixel_size = 0.0075
	_label.outline_size = 30
	_label.outline_modulate = Color("2a3b2c")
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.render_priority = 5
	_label.outline_render_priority = 4
	_frame.add_child(_label)
	_coin = GameData.model("coin")
	_coin.scale = Vector3.ONE * 1.5
	_frame.add_child(_coin)
	_refresh()
	visible = false


func _quad(parent: Node3D, size: Vector2, pos: Vector3, col: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = col
	sm.render_priority = int(pos.y * 100.0) - 7
	pm.material = sm
	m.mesh = pm
	m.position = pos
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


## Siradaki seviye icin fiyat; -1 = artik alinacak bir sey yok.
func cost() -> int:
	match type:
		"arrow_tower", "bomb_tower", "frost_tower":
			var l: Array = GameData.towers[type]["levels"]
			return int(l[built]["cost"]) if built < l.size() else -1
		"archer":
			var c: Array = GameData.towers["archer"]["costs"]
			return int(c[built]) if built < c.size() else -1
	return int(GameData.towers["repair"]["cost"])


## Kurulmus ve daha da gelisebilir: dugmesi HudDraw icinde cizilir.
func can_grow() -> bool:
	return active and built > 0 and type != "repair"


func reach() -> float:
	return REACH if is_tower() else REACH_ARCHER


func hero_near() -> bool:
	var d := b.hero.position - position
	return b.hero.alive and Vector2(d.x, d.z).length() < reach()


## Yakindaki kuleye altin akisi.
func _feed(dt: float) -> void:
	if not can_grow() or b.feeding != self:
		_stand = 0.0
		return
	_stand += dt
	_pulse -= dt
	if _pulse <= 0.0 and b.gold > 0:
		_pulse = 0.7
		b.fx.wave(position, reach(), Color(1.0, 0.85, 0.3))
	if _stand < 0.25 or b.gold <= 0:
		return
	var c := cost()
	_flow += dt * maxf(c / 1.3, 24.0)
	var n := mini(mini(int(_flow), b.gold), remaining())
	_flow -= int(_flow)
	if n <= 0:
		return
	paid += n
	b.gold -= n
	Sfx.play("coin", -5.0, 0.8 + 0.7 * float(paid) / c)
	var top := position + Vector3.UP * (2.2 if is_tower() else 1.0)
	b.coins.pay(b.hero.position + Vector3(randf_range(-0.3, 0.3), 1.2, randf_range(-0.3, 0.3)), top)
	if tower:
		tower.feed()
	if remaining() <= 0:
		b.upgrades += 1
		Sfx.buzz(50)
		_complete()


func _is_available() -> bool:
	if cost() < 0 or b.over:
		return false
	if type == "repair":
		# Birkac canlik cizik icin altin harcatma: onarimin en az yarisi ise yarasin.
		var use := b.wall.max_hp * float(GameData.towers["repair"]["heal"]) * float(b.mods["repair"])
		return not b.wall.broken and b.wall.max_hp - b.wall.hp >= (use * 0.5 if paid == 0 else 0.5)
	return b.wave > int(cfg.get("after_wave", 0))


func remaining() -> int:
	return maxi(cost() - paid, 0)


func _refresh() -> void:
	if _icon:
		_icon.queue_free()
		_icon = null
	var id := ""
	match type:
		"arrow_tower", "bomb_tower", "frost_tower": id = type + "_1"
		"archer": id = "archer"
		"repair": id = "hammer"
	if built == 0:
		_icon = GameData.model(id)
		_frame.add_child(_icon)
		if is_tower():
			# Kurulacak kulenin saydam onizlemesi.
			var g := ShaderMaterial.new()
			g.shader = load("res://shaders/ghost.gdshader")
			for m in _icon.find_children("*", "MeshInstance3D", true, false):
				(m as MeshInstance3D).material_override = g
				(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func is_tower() -> bool:
	return type.ends_with("_tower")


func center() -> Vector3:
	return position


func tick(dt: float) -> void:
	_t += dt
	var want := _is_available()
	if want != active:
		active = want
		if active:
			visible = true
			_stand = 0.0
	if built > 0:
		_frame.visible = false
		_feed(dt)
		return
	_appear = move_toward(_appear, 1.0 if active else 0.0, dt * 4.0)
	_frame.scale = Vector3.ONE * maxf(_appear, 0.01) * (1.0 + sin(_appear * PI) * 0.2)
	if _appear <= 0.0:
		_frame.visible = false
		return
	_frame.visible = true
	var c := maxi(cost(), 1)
	var on := active and b.hero.alive and _hero_on()
	_stand = _stand + dt if on else 0.0
	if _stand > 0.18 and b.gold > 0:
		_flow += dt * maxf(float(c) / 0.9, 18.0)
		var n := mini(mini(int(_flow), b.gold), remaining())
		_flow -= int(_flow)
		if n > 0:
			paid += n
			b.gold -= n
			Sfx.play("coin", -6.0, 0.8 + 0.4 * float(paid) / c)
			b.coins.pay(b.hero.position + Vector3.UP, center() + Vector3.UP * 0.1)
			if remaining() <= 0:
				_complete()
				return
	var k := clampf(float(paid) / c, 0.0, 1.0)
	_fill.scale = Vector3(maxf(k, 0.001), 1, maxf(k, 0.001))
	_label.text = str(remaining())
	_label.modulate = Color.WHITE if b.gold >= remaining() else Color("ffd9d0")
	var tall := is_tower()
	var low := HALF + 0.05
	_label.position = Vector3(0.3, 0.45, low)
	_coin.position = Vector3(-0.45, 0.45, low)
	_coin.rotation = Vector3(PI / 2 - 0.6, World.YAW, 0)
	if _icon:
		_icon.rotation.y = 0.0 if tall else (sin(_t * 1.6) * 0.5 + World.YAW)
		_icon.position.y = 0.05 if tall or type == "archer" else 0.3 + sin(_t * 3.0) * 0.12


func _hero_on() -> bool:
	var d := b.hero.position - center()
	return absf(d.x) < HALF + 0.35 and absf(d.z) < HALF + 0.35


func _complete() -> void:
	paid = 0
	_flow = 0.0
	_stand = -0.6
	b.world.shake(0.18)
	match type:
		"arrow_tower", "bomb_tower", "frost_tower":
			built += 1
			if tower == null:
				tower = Tower.new()
				tower.b = b
				tower.type = type
				b.world.solids.append(Vector3(position.x, position.z, 1.3))
				tower.position = position
				b.add_child(tower)
				b.towers.append(tower)
			tower.set_level(built)
			Sfx.play("build" if built == 1 else "upgrade", 0.0, 1.0 + 0.06 * (built - 1))
			b.fx.text(position + Vector3.UP * 4.2, tr("W%d" % built), Color("ffe08a"), 56)
			b.fx.wave(position, 3.2, Color("ffd23e"))
			b.fx.spark(position + Vector3.UP * 2.0, 4.0)
			b.fx.burst(position, Color("e8dcc0"), 14, 1.2)
			b.fx.puff(position + Vector3.UP * 0.3, 12, 2.2)
		"archer":
			var a := Archer.new()
			a.b = b
			a.position = position
			a.goal = Vector3([-1.9, 1.9, -3.0][built % 3], 0, -1.1)
			b.add_child(a)
			b.archers.append(a)
			built += 1
			Sfx.play("build", 0.0, 1.2)
			b.fx.spark(position + Vector3.UP, 2.0)
		"repair":
			Sfx.play("repair")
			b.wall.repair(float(GameData.towers["repair"]["heal"]) * float(b.mods["repair"]))
	_appear = 0.3
	_refresh()
