extends Node3D

const RunRules := preload("res://scripts/run_rules.gd")
const TrackScript := preload("res://scripts/track.gd")
const PlayerScript := preload("res://scripts/player.gd")
const HudScript := preload("res://scripts/hud.gd")
const AudioScript := preload("res://scripts/audio.gd")
const SMALL_WINDOW_PIXELS := 1440 * 810
const LARGE_WINDOW_3D_PIXELS := 1920.0 * 1080.0
const RENDER_LOD := 7.0
const MIN_LARGE_WINDOW_SCALE := 0.5

var rules = RunRules.new()
var run: Dictionary
var track
var player
var camera: Camera3D
var hud
var audio
var state := "title"
var seed_value := 17
var _touch_active := false
var _touch_swiped := false
var _touch_start := Vector2.ZERO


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
	_set_audio_muted(false)
	hud.show_title()
	hud.set_touch_controls(OS.has_feature("web") or DisplayServer.is_touchscreen_available())
	hud.touch_pause.connect(_on_touch_pause)
	get_viewport().size_changed.connect(_fit_screen)
	_fit_screen()


func _fit_screen() -> void:
	var win := get_window().size
	var portrait := win.y > win.x
	var base := Vector2i(720, 1280) if portrait else Vector2i(1280, 720)
	if get_window().content_scale_size != base:
		get_window().content_scale_size = base
	if hud:
		hud.fit_to_view(get_viewport().get_visible_rect().size)
	_fit_render_scale()


func _fit_render_scale() -> void:
	var win := get_window().size
	var pixels := float(maxi(1, win.x * win.y))
	var scale := 1.0
	if pixels > float(SMALL_WINDOW_PIXELS):
		scale = clampf(sqrt(LARGE_WINDOW_3D_PIXELS / pixels), MIN_LARGE_WINDOW_SCALE, 1.0)
	var mode := Viewport.SCALING_3D_MODE_BILINEAR
	if scale < 0.999:
		mode = Viewport.SCALING_3D_MODE_FSR
	var viewport := get_viewport()
	if not is_equal_approx(viewport.scaling_3d_scale, scale):
		viewport.scaling_3d_scale = scale
	if viewport.scaling_3d_mode != mode:
		viewport.scaling_3d_mode = mode
	if not is_equal_approx(viewport.mesh_lod_threshold, RENDER_LOD):
		viewport.mesh_lod_threshold = RENDER_LOD


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if state == "running":
			_pause_run()
	elif what == NOTIFICATION_WM_SIZE_CHANGED:
		_fit_screen()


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
	elif event is InputEventScreenTouch:
		_handle_touch(event)
	elif event is InputEventScreenDrag:
		_handle_drag(event)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		_handle_pointer(event.position, event.pressed)
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_handle_pointer_drag(event.position)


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


func _handle_touch(event: InputEventScreenTouch) -> void:
	_handle_pointer(event.position, event.pressed)


func _handle_drag(event: InputEventScreenDrag) -> void:
	_handle_pointer_drag(event.position)


func _handle_pointer(pos: Vector2, pressed: bool) -> void:
	if pressed:
		_touch_active = true
		_touch_swiped = false
		_touch_start = pos
		return
	if not _touch_active:
		return
	_touch_active = false
	if _touch_swiped:
		return
	_handle_tap()


func _handle_pointer_drag(pos: Vector2) -> void:
	if not _touch_active or _touch_swiped or state != "running":
		return
	var delta := pos - _touch_start
	var threshold := maxf(48.0, get_viewport().get_visible_rect().size.x * 0.06)
	if delta.length() < threshold:
		return
	_touch_swiped = true
	if absf(delta.x) > absf(delta.y):
		_on_touch_lane(-1 if delta.x < 0.0 else 1)
	elif delta.y < 0.0:
		_on_touch_jump()
	else:
		_on_touch_slide()


func _handle_tap() -> void:
	if state == "title":
		_begin_run()
	elif state == "paused":
		_resume_run()
	elif state == "dead":
		get_tree().reload_current_scene()


func _on_touch_lane(direction: int) -> void:
	if state == "running" and player:
		player.queue_lane(direction)


func _on_touch_jump() -> void:
	if state == "running" and player:
		player.queue_jump()


func _on_touch_slide() -> void:
	if state == "running" and player:
		player.queue_slide()


func _on_touch_pause() -> void:
	if state == "running":
		_pause_run()
	elif state == "paused":
		_resume_run()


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
	_set_audio_muted(true)
	if hud:
		hud.show_paused(int(run.score), int(run.coins), float(run.distance))


func _resume_run() -> void:
	if state != "paused":
		return
	state = "running"
	get_tree().paused = false
	_set_audio_muted(false)
	if hud:
		hud.show_running(int(run.score), int(run.coins), float(run.distance))


func _set_audio_muted(muted: bool) -> void:
	var master := AudioServer.get_bus_index("Master")
	if master >= 0:
		AudioServer.set_bus_mute(master, muted)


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
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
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
