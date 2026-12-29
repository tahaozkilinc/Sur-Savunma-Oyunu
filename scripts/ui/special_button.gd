class_name SpecialButton
extends Control
## Ozel guc dugmesi. Dusmana vurdukca dolar, dolunca parlar, oyuncu basinca kullanilir.

const R := 104.0

var _k := -1
var _icon := ""
var _col := Color.WHITE
var _t := 0.0
var _no := 0.0
var _press := 0.0
var used := false


func tick(h: Hero, dt: float) -> void:
	_icon = {"warrior": "sword", "mage": "star", "ranger": "bow"}[h.id]
	_col = h.color
	var k := int(h.charge_ratio() * 36.0)
	if k != _k:
		if k == 36:
			_press = 1.0
		_k = k
		queue_redraw()
	_t += dt
	_no = maxf(_no - dt * 3.0, 0.0)
	_press = maxf(_press - dt * 3.5, 0.0)
	# Buyume ve sallanma donusumle yapilir, yeniden cizim gerekmez.
	scale = Vector2.ONE * (1.0 + (sin(_t * 6.0) * 0.045 + 0.05 if _k == 36 else 0.0) + _press * 0.2)
	rotation = sin(_no * 30.0) * _no * 0.12


func hit(p: Vector2) -> bool:
	return p.distance_to(position) < R * 1.25


func fire(h: Hero) -> void:
	if h.use_special():
		used = true
		_press = 1.0
	else:
		_no = 1.0


func _draw() -> void:
	if _k < 0:
		return
	var full := _k >= 36
	HudDraw.disc(self, Vector2(0, 8), R, Color(UiKit.INK, 0.5))
	HudDraw.disc(self, Vector2.ZERO, R, UiKit.INK)
	HudDraw.disc(self, Vector2.ZERO, R - 8, Color("2a4068"))
	if _k > 0:
		draw_arc(Vector2.ZERO, R - 17, -PI / 2, -PI / 2 + TAU * _k / 36.0, 48, Color("ffd23e") if full else Color.WHITE, 17, true)
	HudDraw.disc(self, Vector2.ZERO, R - 30, _col.lightened(0.08) if full else _col.darkened(0.5))
	Icon.paint(self, _icon, Vector2.ZERO, 46, Color.WHITE if full else Color(1, 1, 1, 0.55))
	if full and not used:
		# Ilk kullanima kadar gosteren ok.
		draw_colored_polygon(PackedVector2Array([Vector2(0, -R - 18), Vector2(-38, -R - 66), Vector2(38, -R - 66)]), UiKit.INK)
		draw_colored_polygon(PackedVector2Array([Vector2(0, -R - 28), Vector2(-24, -R - 59), Vector2(24, -R - 59)]), Color("ffd23e"))
