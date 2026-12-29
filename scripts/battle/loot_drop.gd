class_name LootDrop
extends Node3D
## Patrondan dusen esya: isik sutunu icinde yukselir, sonra kahramana ucar ve ekranda tanitilir.

const HOLD := 1.5

var b: Battle
var key := ""
var _t := 0.0
var _from := Vector3.ZERO
var _col := Color.WHITE
var _art: Sprite3D
var _ray: MeshInstance3D


func _ready() -> void:
	_col = Color(GameData.items["colors"][SaveData.rarity(key)]).lightened(0.25)
	_art = Sprite3D.new()
	_art.texture = UiKit.item_art(key)
	_art.pixel_size = 0.0115
	_art.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_art.no_depth_test = true
	_art.render_priority = 6
	add_child(_art)
	_ray = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.75
	c.bottom_radius = 0.5
	c.height = 7.0
	c.cap_top = false
	c.cap_bottom = false
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(_col, 0.35)
	c.material = m
	_ray.mesh = c
	_ray.position.y = 3.5
	_ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ray)
	b.hud.loot_banner(key)


func _process(dt: float) -> void:
	_t += dt
	if _t < HOLD:
		var up := minf(_t / 0.35, 1.0)
		_art.position = Vector3(0, 0.4 + 1.9 * sin(up * PI * 0.5) + 0.12 * sin(_t * 5.0), 0)
		_art.scale = Vector3.ONE * (up + 0.35 * sin(up * PI))
		_from = _art.global_position
		_ray.scale = Vector3(up, 1, up)
		return
	var k := (_t - HOLD) / 0.45
	if k >= 1.0:
		b.fx.spark(b.hero.position + Vector3.UP, 3.0)
		b.fx.wave(b.hero.position, 2.6, _col)
		Sfx.play("equip")
		queue_free()
		return
	_ray.visible = false
	_art.global_position = _from.lerp(b.hero.position + Vector3.UP, k * k) + Vector3.UP * sin(k * PI) * 1.2
	_art.scale = Vector3.ONE * lerpf(1.0, 0.35, k)
