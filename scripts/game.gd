extends Node3D

const RunRules := preload("res://scripts/run_rules.gd")
const TrackScript := preload("res://scripts/track.gd")
const PlayerScript := preload("res://scripts/player.gd")
const HudScript := preload("res://scripts/hud.gd")
const AudioScript := preload("res://scripts/audio.gd")

var rules = RunRules.new()
var run: Dictionary
var track
var player
var camera: Camera3D
var hud
var audio
var state := "title"
var seed_value := 17


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	run = rules.new_run(seed_value)
	_build_world()
	_build_track()
	_build_player()
	_build_camera()
	_build_hud()
	_build_audio()
	player.reset_to_start()
	hud.show_title()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if state == "running":
			_pause_run()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed("pause"):
		if state == "running":
			_pause_run()
		elif state == "paused":
			_resume_run()
		get_viewport().set_input_as_handled()
	elif state == "paused" and event.is_action_pressed("start_run"):
		_resume_run()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if state == "paused":
		return
	if state == "title" and Input.is_action_just_pressed("start_run"):
		_begin_run()
	elif state == "dead" and Input.is_action_just_pressed("restart"):
		get_tree().reload_current_scene()
		return

	if track:
		track.ensure_around(float(run.distance))
		track.spin_coins(delta)
	_follow_camera(delta)
	_update_motion_audio()
	if state == "running":
		hud.show_running(int(run.score), int(run.coins), float(run.distance))


func _begin_run() -> void:
	state = "running"
	player.start_running()
	if audio:
		audio.play_start()


func _pause_run() -> void:
	if state != "running":
		return
	state = "paused"
	get_tree().paused = true
	if audio:
		audio.set_running(false)
	if hud:
		hud.show_paused(int(run.score), int(run.coins), float(run.distance))


func _resume_run() -> void:
	if state != "paused":
		return
	state = "running"
	get_tree().paused = false
	if hud:
		hud.show_running(int(run.score), int(run.coins), float(run.distance))


func _on_player_died(reason: String) -> void:
	state = "dead"
	if audio:
		if reason == "fall":
			audio.play_fall()
		else:
			audio.play_hit()
	hud.show_dead(reason, int(run.score), int(run.coins), float(run.distance))


func _build_world() -> void:
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	var sky := Sky.new()
	var sky_mat := PanoramaSkyMaterial.new()
	sky_mat.panorama = load("res://assets/hdri/qwantani_sunset_puresky_2k.hdr")
	sky.sky_material = sky_mat
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.48
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_exposure = 0.78
	environment.glow_enabled = true
	environment.glow_intensity = 0.22
	environment.glow_bloom = 0.04
	environment.ssao_enabled = false
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.78, 0.52, 0.34)
	environment.fog_density = 0.0032
	environment.fog_sky_affect = 0.12
	env.environment = environment
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.78, 0.55)
	sun.light_energy = 1.65
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 42.0
	sun.rotation_degrees = Vector3(-28.0, 148.0, 0.0)
	add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.55, 0.68, 0.9)
	fill.light_energy = 0.28
	fill.rotation_degrees = Vector3(-50.0, -30.0, 0.0)
	add_child(fill)


func _build_track() -> void:
	track = TrackScript.new()
	track.name = "Track"
	track.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(track)
	track.setup(rules, seed_value)


func _build_player() -> void:
	player = PlayerScript.new()
	player.name = "Player"
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(player)
	player.setup(rules, run)
	player.died.connect(_on_player_died)
	player.coin_collected.connect(_on_coin_collected)
	player.jumped.connect(_on_jumped)
	player.landed.connect(_on_landed)
	player.slid.connect(_on_slid)
	player.lane_changed.connect(_on_lane_changed)


func _build_camera() -> void:
	camera = Camera3D.new()
	camera.fov = 62.0
	camera.current = true
	camera.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(camera)
	camera.global_position = Vector3(0.2, 4.4, -13.0)
	camera.look_at(Vector3(0.0, 1.5, 6.2))


func _build_hud() -> void:
	hud = HudScript.new()
	add_child(hud)


func _build_audio() -> void:
	audio = AudioScript.new()
	audio.name = "Audio"
	audio.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(audio)


func _update_motion_audio() -> void:
	if audio == null or player == null:
		return
	var stepping: bool = state == "running" and player.playing and player.is_on_floor() and not player.sliding
	audio.set_running(stepping, rules.speed_for(float(run.distance)))


func _on_coin_collected() -> void:
	if audio:
		audio.play_coin()


func _on_jumped() -> void:
	if audio:
		audio.play_jump()


func _on_landed() -> void:
	if audio and state == "running":
		audio.play_land()


func _on_slid() -> void:
	if audio:
		audio.play_slide()


func _on_lane_changed() -> void:
	if audio:
		audio.play_lane()


func _follow_camera(delta: float) -> void:
	if player == null:
		return
	var target: Vector3 = player.global_position + Vector3(0.0, 2.45, 5.6)
	if state == "title":
		target = Vector3(0.2, 4.4, -13.0)
	camera.global_position = camera.global_position.lerp(target, 1.0 - exp(-delta * 4.5))
	var look: Vector3 = player.global_position + Vector3(0.0, 1.2, -7.5)
	if state == "title":
		look = Vector3(0.0, 1.5, 6.2)
	camera.look_at(look)
