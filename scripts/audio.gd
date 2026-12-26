extends Node

const PATHS := {
	"footsteps": "res://assets/audio/footsteps_stones.wav",
	"coin": "res://assets/audio/coin.wav",
	"jump": "res://assets/audio/jump.wav",
	"land": "res://assets/audio/land.wav",
	"slide": "res://assets/audio/slide.wav",
	"lane": "res://assets/audio/lane.wav",
	"hit": "res://assets/audio/hit.wav",
	"fall": "res://assets/audio/fall.wav",
	"start": "res://assets/audio/start.wav",
	"wind": "res://assets/audio/ambience_wind.wav",
	"water": "res://assets/audio/ambience_water.wav",
}

var streams := {}
var one_shots: Array[AudioStreamPlayer] = []
var next_shot := 0
var footsteps: AudioStreamPlayer
var wind: AudioStreamPlayer
var water: AudioStreamPlayer
var running := false


func _ready() -> void:
	for key in PATHS.keys():
		streams[key] = _load_stream(PATHS[key], key in ["footsteps", "wind", "water"])
	for i in 6:
		one_shots.append(_make_player(0.0))
	footsteps = _make_player(-9.0)
	footsteps.stream = streams.footsteps
	wind = _make_player(-16.0)
	wind.stream = streams.wind
	water = _make_player(-15.0)
	water.stream = streams.water
	start_ambience()


func play_start() -> void:
	_play("start", -5.0)


func play_coin() -> void:
	_play("coin", -4.0, randf_range(0.96, 1.08))


func play_jump() -> void:
	_play("jump", -6.0)


func play_land() -> void:
	_play("land", -5.0, randf_range(0.94, 1.04))


func play_slide() -> void:
	_play("slide", -6.0)


func play_lane() -> void:
	_play("lane", -8.0, randf_range(0.95, 1.05))


func play_hit() -> void:
	stop_motion()
	_play("hit", -3.0)


func play_fall() -> void:
	stop_motion()
	_play("fall", -4.0)


func set_running(active: bool, speed: float = 9.0) -> void:
	running = active
	if footsteps == null:
		return
	if active:
		footsteps.pitch_scale = clampf(speed / 9.0, 0.92, 1.28)
		if not footsteps.playing:
			footsteps.play()
	elif footsteps.playing:
		footsteps.stop()


func start_ambience() -> void:
	if wind and not wind.playing:
		wind.play()
	if water and not water.playing:
		water.play()


func stop_motion() -> void:
	set_running(false)


func _play(key: String, volume_db: float, pitch: float = 1.0) -> void:
	if not streams.has(key) or one_shots.is_empty():
		return
	var player := one_shots[next_shot]
	next_shot = (next_shot + 1) % one_shots.size()
	player.stream = streams[key]
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()


func _make_player(volume_db: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.volume_db = volume_db
	add_child(player)
	return player


func _load_stream(path: String, loop: bool) -> AudioStream:
	var stream := load(path) as AudioStream
	if loop and stream is AudioStreamWAV:
		var wav := (stream as AudioStreamWAV).duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
		return wav
	return stream
