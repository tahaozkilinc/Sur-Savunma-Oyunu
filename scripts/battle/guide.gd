class_name Guide
extends Node3D
## Ogretici: ziplayan ok, ekranda surukleyen parmak ve 1. bolum ilk kez oynanirken
## o an ne yapilacagini soyleyen kisa ipucu (Hud.Tip gosterir).

var b: Battle
var target := Vector3.INF
var show_hand := false
var tip := ""              # data/strings.json TIP_<ad>
var coach := false
var _tip_t := 0.0
var _goal := 6.0
var _arrow: Node3D
var _t := 0.0


func _ready() -> void:
	_arrow = GameData.model("guide_arrow")
	_arrow.visible = false
	add_child(_arrow)


func tick(dt: float) -> void:
	_t += dt
	if coach:
		_tip_t += dt
		var next := _tip()
		if tip == "goal":
			_goal -= dt
		if next != tip and (_tip_t > 1.4 or tip == "" or b.over):
			tip = next
			_tip_t = 0.0
	target = _pick()
	show_hand = bool(b.level.get("tutorial", false)) and b.hero.traveled < 2.5 and not b.over
	_arrow.visible = target != Vector3.INF
	if _arrow.visible:
		_arrow.position = target + Vector3.UP * (0.4 + absf(sin(_t * 4.0)) * 0.6)
		_arrow.rotation = Vector3(-0.7, World.YAW, 0)


## Su an yapilacak tek is. Oyuncu yaptikca sira kendiliginden ilerler.
func _tip() -> String:
	if b.over or not b.hero.alive:
		return ""
	if b.hero.traveled < 2.5:
		return "move"
	for p in b.pads:
		if p.type == "repair" and p.active and b.wall.hp < b.wall.max_hp * 0.45 and b.gold >= p.remaining():
			return "repair"
	if not b.hud.special.used and b.hero.charge_ratio() >= 1.0 and b.enemies.nearest(b.hero.position, 5.0):
		return "special"
	if b.towers.is_empty():
		if b.enemies.alive_count() == 0:
			if b.pads[0].active and b.gold >= b.pads[0].remaining():
				return "build"
			return "coin" if b.coins.nearest_ground(b.hero.position) else ""
		return "fight" if b.kills < 5 else "coin"
	if b.upgrades == 0:
		for p in b.pads:
			if p.can_grow() and b.gold >= p.remaining():
				return "grow"
		return ""
	return "goal" if _goal > 0.0 else ""


func _pick() -> Vector3:
	if b.over or not b.level.get("tutorial", false) or not b.hero.alive:
		return Vector3.INF
	# Sur tehlikedeyken ve para varken tamiri goster.
	for p in b.pads:
		if p.type == "repair" and p.active and b.wall.hp < b.wall.max_hp * 0.45 and b.gold >= p.remaining():
			return p.center() + Vector3.UP * 1.6
	if b.towers.is_empty():
		var first := b.pads[0]
		if first.active and b.gold >= first.remaining() and b.enemies.alive_count() == 0:
			return first.center() + Vector3.UP * 3.0
		var e := b.enemies.nearest(b.hero.position, 60.0)
		if e and e.pos.distance_to(b.hero.position) > maxf(float(b.hero.stats["range"]), 5.0):
			return e.pos + Vector3.UP * e.height
		var c := b.coins.nearest_ground(b.hero.position)
		if c and b.enemies.alive_count() == 0:
			return c.p + Vector3.UP * 0.4
	elif b.upgrades == 0:
		for p in b.pads:
			if p.can_grow() and b.gold >= p.remaining():
				return p.position + Vector3.UP * 4.0
	return Vector3.INF
