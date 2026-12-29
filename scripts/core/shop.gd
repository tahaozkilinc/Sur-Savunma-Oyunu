extends CanvasLayer
## Odullu reklam ve satin alma YER TUTUCULARI. Gercek reklam ya da odeme yoktur.
## Gercek SDK baglanirken yalnizca _ad_begin() ve _pay() degisir; oyunun geri kalani ayni kalir.
## Urunler, odul miktarlari ve gunluk sinirlar data/shop.json icindedir.

var busy := false          # pencere acikken arkadaki menu dokunma almaz
var cfg: Dictionary
var _box: Control


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/shop.json"))


## Yer tutucu kapaliysa ve SDK yoksa dugmeler hic gorunmez.
func open() -> bool:
	return bool(cfg["sandbox"]) and not OS.has_feature("mobile")


func ads_left(place: String) -> int:
	return maxi(int(cfg["ads"][place]["per_day"]) - SaveData.ads_seen(place), 0) if open() else 0


## done(true): odul hak edildi. done(false): oyuncu vazgecti.
func watch(place: String, done: Callable) -> void:
	if busy or ads_left(place) <= 0:
		done.call(false)
		return
	var finish := func(ok: bool) -> void:
		if ok:
			SaveData.count_ad(place)
		done.call(ok)
	if SaveData.owned.has("no_ads"):
		finish.call(true)   # reklamsiz paket: odul beklemeden gelir
		return
	_ad_begin(finish)


func can_buy(p: Dictionary) -> bool:
	return open() and not (p.get("once", false) and SaveData.owned.has(p["id"]))


func buy(p: Dictionary, done: Callable) -> void:
	if busy or not can_buy(p):
		return
	_pay(p, func(ok: bool) -> void:
		if ok:
			done.call(SaveData.receive_product(p)))


func price(p: Dictionary) -> String:
	return p["price"]["tr" if TranslationServer.get_locale().begins_with("tr") else "en"]


# ------------------------------------------------------------- yer tutucu pencereler
func _ad_begin(finish: Callable) -> void:
	var v := _window(tr("AD_TITLE"), tr("AD_NOTE"))
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 44)
	bar.add_theme_stylebox_override("background", Hud.box(UiKit.INK, 22))
	bar.add_theme_stylebox_override("fill", Hud.box(Color("ffc02e"), 22))
	v.add_child(bar)
	var take := UiKit.button(tr("AD_WAIT"), Color("a99c88"), 52, Vector2(0, 132))
	take.disabled = true
	v.add_child(take)
	var skip := UiKit.button(tr("AD_SKIP"), Color("35507d"), 40, Vector2(0, 104))
	v.add_child(skip)
	take.pressed.connect(_end.bind(finish, true), CONNECT_DEFERRED)
	skip.pressed.connect(_end.bind(finish, false), CONNECT_DEFERRED)
	var tw := bar.create_tween()
	tw.tween_property(bar, "value", 100.0, float(cfg["ad_seconds"]))
	tw.tween_callback(func() -> void:
		take.disabled = false
		take.text = tr("AD_TAKE")
		UiKit.paint(take, UiKit.GREEN)
		skip.visible = false)


func _pay(p: Dictionary, finish: Callable) -> void:
	var v := _window(tr("B_" + p["id"]), tr("PAY_NOTE"))
	var ok := UiKit.button(tr("PAY_TEST") % price(p), UiKit.GREEN, 48, Vector2(0, 132))
	ok.pressed.connect(_end.bind(finish, true), CONNECT_DEFERRED)
	v.add_child(ok)
	var no := UiKit.button(tr("CANCEL"), Color("35507d"), 44, Vector2(0, 112))
	no.pressed.connect(_end.bind(finish, false), CONNECT_DEFERRED)
	v.add_child(no)


func _end(finish: Callable, ok: bool) -> void:
	if not busy:
		return
	busy = false
	_box.queue_free()
	_box = null
	finish.call(ok)


func _window(title: String, note: String) -> VBoxContainer:
	busy = true
	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.06, 0.12, 0.88)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_box = dim
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(c)
	var p := UiKit.card(UiKit.PAPER, 52, 16)
	p.custom_minimum_size.x = 860
	c.add_child(p)
	var m := MarginContainer.new()
	for s: String in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + s, 26)
	p.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 26)
	m.add_child(v)
	v.add_child(UiKit.wrap(UiKit.text(title, 60), true))
	v.add_child(UiKit.wrap(UiKit.text(note, 38, Color("8a6a4f")), true))
	return v
