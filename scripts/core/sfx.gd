extends Node
## Ses ve muzik. Her yerden Sfx.play("coin") ile calinir.
## Ses seviyesi, perde oynamasi ve siklik siniri data/sounds.json icindedir.

var _list: Dictionary
var _streams := {}
var _last := {}                          # ses -> son calinma (ms)
var _voices: Array[AudioStreamPlayer] = []
var _kept := {}                          # kesilmemesi gereken calarlar
var _music: AudioStreamPlayer
var _song := ""
var _fade: Tween
var _db := -13.0
var _mute := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/sounds.json"))
	_list = cfg["list"]
	_db = float(cfg["music_db"])
	_mute = DisplayServer.get_name() == "headless"
	if _mute:
		return
	for id: String in _list:
		_streams[id] = load("res://assets/audio/%s.wav" % id)
	for i in int(cfg["voices"]):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voices.append(p)
	_music = AudioStreamPlayer.new()
	add_child(_music)


func play(id: String, db := 0.0, pitch := 1.0) -> void:
	if _mute or not SaveData.sound:
		return
	var c: Dictionary = _list[id]
	var now := Time.get_ticks_msec()
	if now - int(_last.get(id, -9999)) < float(c.get("gap", 0.03)) * 1000.0:
		return
	var keep: bool = c.get("keep", false)
	var free: AudioStreamPlayer = null
	for p in _voices:
		if not p.playing:
			free = p
			break
		if keep and free == null and not _kept.get(p, false):
			free = p   # onemli ses, siradan birinin yerini alir
	if free == null:
		return
	_last[id] = now
	_kept[free] = keep
	var v := float(c.get("vary", 0.0))
	free.stream = _streams[id]
	free.volume_db = float(c["db"]) + db
	free.pitch_scale = pitch * randf_range(1.0 - v, 1.0 + v)
	free.play()


## Calan parca degisiyorsa yumusakca gecer; "" susturur.
func music(id: String) -> void:
	if _mute or not SaveData.music:
		id = ""
	if id == _song or _music == null:
		return
	_song = id
	if _fade:
		_fade.kill()
	_fade = create_tween()
	if _music.playing:
		_fade.tween_property(_music, "volume_db", -45.0, 0.5)
	_fade.tween_callback(func() -> void:
		_music.stop()
		if id == "":
			return
		var s: AudioStreamOggVorbis = load("res://assets/audio/music_%s.ogg" % id)
		s.loop = true
		_music.stream = s
		_music.volume_db = _db
		_music.play())


func _notification(what: int) -> void:
	# Telefonda uygulama arkaya gidince sussun. Tarayicida bunu web/index.html yapar.
	if not OS.has_feature("mobile"):
		return
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_RESUMED:
		AudioServer.set_bus_mute(0, what == NOTIFICATION_APPLICATION_PAUSED)
