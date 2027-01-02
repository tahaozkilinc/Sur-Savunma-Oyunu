extends Node
## Ses ve muzik. Her yerden Sfx.play("coin") ile calinir.
## Ses seviyesi, perde oynamasi ve siklik siniri data/sounds.json icindedir.
## Sesler art/sounds.py ile gercek kayitlardan kurulur; "n" bir sesin kac benzeri oldugudur.

var _list: Dictionary
var _streams := {}                       # ses -> benzerleri
var _used := {}                          # ses -> en son calinan benzer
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
		_streams[id] = []
		for i in int(_list[id].get("n", 1)):
			_streams[id].append(load("res://assets/audio/%s_%d.wav" % [id, i + 1]))
	if not OS.has_feature("web"):
		# Cok ses ust uste binince catirdamasin.
		var cap := AudioEffectHardLimiter.new()
		cap.ceiling_db = -0.8
		AudioServer.add_bus_effect(0, cap)
	for i in int(cfg["voices"]):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voices.append(p)
	_music = AudioStreamPlayer.new()
	add_child(_music)


func play(id: String, db := 0.0, pitch := 1.0) -> void:
	if _mute or SaveData.sound <= 0.0:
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
	var all: Array = _streams[id]
	var pick := randi() % all.size()
	if all.size() > 1 and pick == int(_used.get(id, -1)):
		pick = (pick + 1) % all.size()   # ayni kayit art arda calinmasin
	_used[id] = pick
	free.stream = all[pick]
	free.volume_db = float(c["db"]) + db + gain(SaveData.sound)
	free.pitch_scale = pitch * randf_range(1.0 - v, 1.0 + v)
	free.play()


## Ayar cubugundaki deger (0-1) -> desibel. 0.8 varsayilan karisimdir.
func gain(v: float) -> float:
	return linear_to_db(maxf(v * v, 0.0001) / 0.64)


## Cubuk surulurken calan parcanin sesini aninda degistirir. want: calmasi gereken parca.
func set_music(v: float, want: String) -> void:
	SaveData.music = v
	music(want)
	if v > 0.0 and _music and _music.playing and not (_fade and _fade.is_running()):
		_music.volume_db = _db + gain(v)


## Calan parca degisiyorsa yumusakca gecer; "" susturur.
func music(id: String) -> void:
	if _mute or SaveData.music <= 0.0:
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
		_music.volume_db = _db + gain(SaveData.music)
		_music.play())


func _notification(what: int) -> void:
	# Telefonda uygulama arkaya gidince sussun. Tarayicida bunu web/index.html yapar.
	if not OS.has_feature("mobile"):
		return
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_RESUMED:
		AudioServer.set_bus_mute(0, what == NOTIFICATION_APPLICATION_PAUSED)


## Kisa telefon titresimi (ayarlardan kapatilabilir).
func buzz(ms: int) -> void:
	if SaveData.shake and SaveData.enabled:
		Input.vibrate_handheld(ms)
