extends SceneTree

var failures := 0

const REQUIRED := [
	"res://assets/audio/footsteps_stones.wav",
	"res://assets/audio/coin.wav",
	"res://assets/audio/jump.wav",
	"res://assets/audio/land.wav",
	"res://assets/audio/slide.wav",
	"res://assets/audio/lane.wav",
	"res://assets/audio/hit.wav",
	"res://assets/audio/fall.wav",
	"res://assets/audio/start.wav",
	"res://assets/audio/ambience_wind.wav",
	"res://assets/audio/ambience_water.wav",
]


func _init() -> void:
	_test_required_sounds_exist_and_load()
	_test_audio_script_exposes_playback()
	if failures == 0:
		print("AUDIO_TESTS_PASSED")
		quit(0)
	else:
		print("AUDIO_TESTS_FAILED ", failures)
		quit(1)


func _test_required_sounds_exist_and_load() -> void:
	for path in REQUIRED:
		if not ResourceLoader.exists(path):
			_fail("missing " + path)
			continue
		var stream = load(path)
		if stream == null or not (stream is AudioStream):
			_fail("could not load " + path)
		elif stream.get_length() <= 0.05:
			_fail("too short " + path)


func _test_audio_script_exposes_playback() -> void:
	var script = load("res://scripts/audio.gd")
	if script == null:
		_fail("audio.gd is missing")
		return
	var audio = script.new()
	for method in ["play_start", "play_coin", "play_jump", "play_land", "play_slide", "play_lane", "play_hit", "play_fall", "set_running", "start_ambience", "stop_motion"]:
		if not audio.has_method(method):
			_fail("audio.gd missing " + method)
	audio.free()


func _fail(message: String) -> void:
	failures += 1
	print("FAIL ", message)
