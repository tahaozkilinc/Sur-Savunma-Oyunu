class_name Quality
extends Node
## Kare hizi duserse 3D cozunurlugunu kademeli azaltir. Arayuz hep net kalir.
## Dusurmek ise yaramiyorsa (ornegin telefon dusuk guc modunda 30 FPS'e kilitliyse) geri alir.

const STEPS: Array[float] = [1.0, 0.85, 0.7, 0.58]

static var step := 0
static var locked := false

static var _me: Quality

var _t := 0.0
var _n := 0
var _before := 0.0


func _ready() -> void:
	_me = self
	if SaveData.fast and not locked:
		step = 2
	_apply()


## Ayarlardan kalite degisince cagrilir.
static func reset() -> void:
	locked = false
	step = 2 if SaveData.fast else 0
	if is_instance_valid(_me):
		_me._before = 0.0
		_me._apply()


func _apply() -> void:
	var vp := get_viewport()
	vp.scaling_3d_scale = STEPS[step]
	vp.msaa_3d = Viewport.MSAA_2X if step < 2 else Viewport.MSAA_DISABLED
	if get_parent() is Battle:
		(get_parent() as Battle).world.set_detail(step < 2)


func _process(dt: float) -> void:
	if locked or not (OS.has_feature("web") or OS.has_feature("mobile")):
		return
	if dt > 0.25:
		return   # sekme degisimi gibi tekil bosluklar
	_t += dt
	_n += 1
	if _t < 2.0:
		return
	var fps := _n / _t
	_t = 0.0
	_n = 0
	if _before > 0.0 and fps < _before * 1.08:
		step -= 1
		locked = true
		_apply()
		return
	_before = 0.0
	if fps < 54.0 and step < STEPS.size() - 1:
		_before = fps
		step += 1
		_apply()
