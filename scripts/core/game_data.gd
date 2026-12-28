extends Node
## JSON verilerini ve dil metinlerini yukler. Her yerden GameData ile erisilir.

var heroes: Dictionary
var enemies: Dictionary
var towers: Dictionary
var levels: Dictionary
var powers: Dictionary
var items: Dictionary
var talents: Dictionary
var modes: Dictionary
var show_fps := false


func _ready() -> void:
	heroes = _load("heroes")
	enemies = _load("enemies")
	towers = _load("towers")
	levels = _load("levels")
	powers = _load("powers")
	items = _load("items")
	talents = _load("talents")
	modes = _load("modes")
	var strings := _load("strings")
	for lang: String in strings:
		var t := Translation.new()
		t.locale = lang
		for key: String in strings[lang]:
			t.add_message(key, strings[lang][key])
		TranslationServer.add_translation(t)
	TranslationServer.set_locale("tr" if OS.get_locale_language() == "tr" else "en")


func _load(id: String) -> Dictionary:
	var path := "res://data/%s.json" % id
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed
	push_error("JSON okunamadi: " + path)
	return {}


var _scenes := {}


func model(id: String) -> Node3D:
	if not _scenes.has(id):
		_scenes[id] = load("res://models/%s.tscn" % id)
	return (_scenes[id] as PackedScene).instantiate()


## Renkleri yumusatir: k = 0 oldugu gibi, 1 = gri. Yuklemede bir kez yapilir,
## her karede maliyeti yoktur. Isikli parcalar (silah, tas) daha az solar.
func soften(cols: PackedColorArray, k: float) -> PackedColorArray:
	for i in cols.size():
		var c := cols[i]
		var f := k if c.a > 0.6 else k * 0.45
		var g := c.r * 0.30 + c.g * 0.59 + c.b * 0.11
		var m := 1.0 - 0.1 * f
		cols[i] = Color(lerpf(c.r, g * 1.02, f) * m, lerpf(c.g, g, f) * m, lerpf(c.b, g * 0.97, f) * m, c.a)
	return cols


func soft_mesh(src: Mesh, k: float) -> Mesh:
	var a := src.surface_get_arrays(0)
	a[Mesh.ARRAY_COLOR] = soften(a[Mesh.ARRAY_COLOR], k)
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	out.surface_set_material(0, src.surface_get_material(0))
	return out


## Savasta cok sayida cizilen dusmanin hafif kopyasi (tools/import_units.gd uretir).
func crowd_mesh(id: String, light: bool, kind := "lite") -> Mesh:
	var p := "res://models/%s_%s.res" % [id, kind]
	return load(p) if light and ResourceLoader.exists(p) else model_mesh(id)


## Kalabalik nesneler (dusman, altin, ok) MultiMesh ile cizilir:
## model sahnesindeki ilk MeshInstance3D'nin mesh'i kullanilir.
func model_mesh(id: String) -> Mesh:
	var root := model(id)
	var found: Mesh = null
	var list: Array[Node] = [root]
	list.append_array(root.find_children("*", "MeshInstance3D", true, false))
	for n in list:
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			found = mi.mesh
			break
	root.free()
	return found
