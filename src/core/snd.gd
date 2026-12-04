extends Node
## Audio: pooled one-shot SFX with distance falloff, looping ambience beds and
## a three-layer adaptive music mixer (calm / sweep / alert).
## Registered as the autoload "Snd".

const MUSIC_DIR := "res://assets/audio/music/"
const SFX_DIR := "res://assets/audio/sfx/"
const POOL := 20

var listener := Vector2.ZERO
var _streams := {}
var _pool: Array = []
var _next := 0
var _amb := {}                 # name -> {player, target}
var _music := {}               # layer -> {player, target, name}
var _state := "calm"
var _duck := 0.0
var _last_played := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in ["Music", "SFX"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)
	for layer in ["calm", "sweep", "alert"]:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		p.volume_db = -60.0
		add_child(p)
		_music[layer] = {"player": p, "target": 0.0, "vol": 0.0, "name": ""}
	apply_volumes()


func apply_volumes() -> void:
	_set_bus("Master", int(G.settings["master"]))
	_set_bus("Music", int(G.settings["music"]))
	_set_bus("SFX", int(G.settings["sfx"]))


func _set_bus(bus: String, level: int) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i < 0:
		return
	AudioServer.set_bus_mute(i, level <= 0)
	AudioServer.set_bus_volume_db(i, linear_to_db(pow(level / 10.0, 1.6)))


func _stream(dir: String, name: String) -> AudioStream:
	var key := dir + name
	if _streams.has(key):
		return _streams[key]
	var s: AudioStream = null
	for ext in [".ogg", ".wav"]:
		if ResourceLoader.exists(key + ext):
			s = load(key + ext)
			break
	_streams[key] = s
	return s


func play(name: String, vol_db := 0.0, pitch := 1.0) -> void:
	var s := _stream(SFX_DIR, name)
	if s == null:
		return
	# avoid stacking the same sound many times in one frame
	var now := Time.get_ticks_msec()
	if _last_played.get(name, -1000) > now - 30:
		return
	_last_played[name] = now
	var p: AudioStreamPlayer = _pool[_next]
	_next = (_next + 1) % POOL
	p.stream = s
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.play()


## Positional one-shot: linear falloff by distance to the listener (the player).
func play_at(name: String, pos: Vector2, max_dist := 20.0, vol_db := 0.0, pitch := 1.0) -> void:
	var d := pos.distance_to(listener)
	if d >= max_dist:
		return
	var a := 1.0 - d / max_dist
	play(name, vol_db + linear_to_db(maxf(a * a, 0.001)), pitch)


## Looping ambience bed. vol 0..1; 0 fades it out.
func ambience(name: String, vol: float) -> void:
	if not _amb.has(name):
		var s := _stream(SFX_DIR, name)
		if s == null:
			return
		if s is AudioStreamOggVorbis:
			s.loop = true
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		p.stream = s
		p.volume_db = -60.0
		add_child(p)
		_amb[name] = {"player": p, "target": 0.0, "vol": 0.0}
	_amb[name]["target"] = vol
	var pl: AudioStreamPlayer = _amb[name]["player"]
	if vol > 0.0 and not pl.playing:
		pl.play()


func stop_ambience() -> void:
	for k in _amb:
		_amb[k]["target"] = 0.0


## Set the calm-layer track (and optional sweep/alert tracks) and start it.
func music(calm: String, sweep := "sweep", alert := "alert") -> void:
	_set_layer("calm", calm)
	_set_layer("sweep", sweep)
	_set_layer("alert", alert)
	music_state("calm")


func _set_layer(layer: String, name: String) -> void:
	var m: Dictionary = _music[layer]
	if m["name"] == name:
		return
	m["name"] = name
	var p: AudioStreamPlayer = m["player"]
	p.stop()
	var s := _stream(MUSIC_DIR, name) if name != "" else null
	if s is AudioStreamOggVorbis:
		s.loop = true
	p.stream = s
	m["vol"] = 0.0
	p.volume_db = -60.0


func music_state(state: String) -> void:
	_state = state
	for layer in _music:
		var m: Dictionary = _music[layer]
		m["target"] = 1.0 if layer == state else 0.0
		var p: AudioStreamPlayer = m["player"]
		if layer == state and p.stream != null and not p.playing:
			p.play()


func stop_music() -> void:
	for layer in _music:
		_music[layer]["target"] = 0.0
	_state = ""


## Briefly lower the music (dialogue, stingers).
func duck(amount: float) -> void:
	_duck = amount


func _process(delta: float) -> void:
	for layer in _music:
		var m: Dictionary = _music[layer]
		var p: AudioStreamPlayer = m["player"]
		var speed := 1.6 if m["target"] > m["vol"] else 0.7
		if layer == "alert" and m["target"] > 0.0:
			speed = 6.0
		m["vol"] = move_toward(m["vol"], m["target"], delta * speed)
		var v: float = m["vol"] * (1.0 - _duck * 0.6)
		p.volume_db = linear_to_db(maxf(v, 0.0005))
		if m["vol"] <= 0.0 and p.playing and layer != "calm":
			p.stop()
	for k in _amb:
		var a: Dictionary = _amb[k]
		a["vol"] = move_toward(a["vol"], a["target"], delta * 0.8)
		var pl: AudioStreamPlayer = a["player"]
		pl.volume_db = linear_to_db(maxf(a["vol"], 0.0005))
		if a["vol"] <= 0.0 and pl.playing and a["target"] <= 0.0:
			pl.stop()
