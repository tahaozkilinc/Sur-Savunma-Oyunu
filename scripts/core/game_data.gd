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
