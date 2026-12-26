extends SceneTree

var failures := 0
var audio: Node
var frames := 0


func _init() -> void:
	audio = load("res://scripts/audio.gd").new()
	root.add_child(audio)


func _process(_delta: float) -> bool:
	frames += 1
	if frames < 3:
		return false
	_check_streams()
	_check_playback()
	if failures == 0:
		print("AUDIO_PLAYBACK_PASSED")
		quit(0)
	else:
		print("AUDIO_PLAYBACK_FAILED ", failures)
		quit(1)
	return true


func _check_streams() -> void:
	for key in ["footsteps", "coin", "jump", "land", "slide", "lane", "hit", "fall", "start", "wind", "water"]:
		var stream = audio.streams.get(key)
		if stream == null:
			_fail("stream missing " + key)
		elif stream.get_length() <= 0.05:
			_fail("stream too short " + key)
	for key in ["footsteps", "wind", "water"]:
		var stream = audio.streams.get(key)
		if stream is AudioStreamWAV:
			if stream.loop_mode != AudioStreamWAV.LOOP_FORWARD:
				_fail(key + " is not looping")
			if stream.loop_end <= stream.loop_begin:
				_fail(key + " loop range is empty")
		else:
			_fail(key + " is not a wav stream")


func _check_playback() -> void:
	if not audio.wind.playing or not audio.water.playing:
		_fail("ambience is not playing")
	audio.play_coin()
	audio.play_jump()
	audio.play_land()
	audio.play_slide()
	audio.play_lane()
	audio.play_start()
	var heard := 0
	for player in audio.one_shots:
		if player.playing and player.stream != null:
			heard += 1
	if heard < 4:
		_fail("one-shot players did not start")
	audio.set_running(true, 12.0)
	if not audio.footsteps.playing:
		_fail("footsteps did not start")
	audio.play_hit()
	if audio.footsteps.playing:
		_fail("hit did not stop footsteps")
	if not _any_shot_playing():
		_fail("hit sound did not play")
	audio.play_fall()
	if not _any_shot_playing():
		_fail("fall sound did not play")


func _any_shot_playing() -> bool:
	for player in audio.one_shots:
		if player.playing:
			return true
	return false


func _fail(message: String) -> void:
	failures += 1
	print("FAIL ", message)
