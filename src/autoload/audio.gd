extends Node
## Audio manager: bus setup, music crossfade, ambience, pooled SFX voices
## with per-sound anti-spam cooldowns and slight pitch variance.

const SFX_VOICES := 12
const XFADE := 1.4

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _music_active: AudioStreamPlayer
var _current_track := ""
var _ambient_player: AudioStreamPlayer
var _current_ambient := ""
var _sfx: Array[AudioStreamPlayer] = []
var _sfx_next := 0
var _last_played: Dictionary = {}

var music_volume := 0.8
var sfx_volume := 0.9


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_buses()
	_music_a = _mk_player("Music")
	_music_b = _mk_player("Music")
	_music_active = _music_a
	_ambient_player = _mk_player("Ambient")
	for i in SFX_VOICES:
		_sfx.append(_mk_player("SFX"))


func _mk_player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


func _setup_buses() -> void:
	for bus_name in ["Music", "Ambient", "SFX"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")
	apply_volumes()


func apply_volumes() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"),
		linear_to_db(clampf(music_volume, 0.0001, 1.0)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Ambient"),
		linear_to_db(clampf(music_volume * 0.9, 0.0001, 1.0)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"),
		linear_to_db(clampf(sfx_volume, 0.0001, 1.0)))
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), music_volume <= 0.001)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("SFX"), sfx_volume <= 0.001)


func play(name: String, vol_db: float = 0.0, jitter: bool = true) -> void:
	var stream := Assets.sound(name)
	if stream == null:
		return
	var now := Time.get_ticks_msec()
	if _last_played.has(name) and now - int(_last_played[name]) < 60:
		return
	_last_played[name] = now
	var p := _sfx[_sfx_next]
	_sfx_next = (_sfx_next + 1) % SFX_VOICES
	p.stop()
	p.stream = stream
	p.volume_db = vol_db
	p.pitch_scale = randf_range(0.95, 1.05) if jitter else 1.0
	p.play()


func music(track: String) -> void:
	if track == _current_track:
		return
	_current_track = track
	var from := _music_active
	var to := _music_b if _music_active == _music_a else _music_a
	_music_active = to
	if track == "":
		_fade(from, -60.0, true)
		return
	to.stream = Assets.sound("mus_" + track)
	to.volume_db = -50.0
	to.play()
	_fade(to, 0.0, false)
	if from.playing:
		_fade(from, -50.0, true)


func ambient(name: String) -> void:
	if name == _current_ambient:
		return
	_current_ambient = name
	if name == "":
		_ambient_player.stop()
		return
	_ambient_player.stream = Assets.sound("amb_" + name)
	_ambient_player.volume_db = -8.0
	_ambient_player.play()


func _fade(p: AudioStreamPlayer, to_db: float, stop_after: bool) -> void:
	var tw := create_tween()
	tw.tween_property(p, "volume_db", to_db, XFADE)
	if stop_after:
		tw.tween_callback(p.stop)
