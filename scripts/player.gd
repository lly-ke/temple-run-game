extends CharacterBody3D

signal died(reason: String)
signal coin_collected
signal jumped
signal landed
signal slid
signal lane_changed

const LANE_SPEED := 14.0
const JUMP_VELOCITY := 8.2
const GRAVITY := 26.0
const SLIDE_TIME := 0.72

var rules
var run: Dictionary
var sliding := false
var slide_left := 0.0
var model: Node3D
var anim: AnimationPlayer
var stand_shape: CollisionShape3D
var slide_shape: CollisionShape3D
var playing := false
var queued_lane := 0
var queued_jump := false
var queued_slide := false


func setup(run_rules, run_state: Dictionary) -> void:
	rules = run_rules
	run = run_state
	floor_snap_length = 0.2
	_build_body()
	_load_model()


func start_running() -> void:
	playing = true
	_play("Man_Run", true)


func queue_lane(direction: int) -> void:
	queued_lane = direction


func queue_jump() -> void:
	queued_jump = true


func queue_slide() -> void:
	queued_slide = true


func reset_to_start() -> void:
	playing = false
	sliding = false
	slide_left = 0.0
	velocity = Vector3.ZERO
	global_position = Vector3(0.0, 0.05, -1.6)
	_set_slide_collision(false)
	_play("Man_Idle", true)


func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	if rules == null or not run.alive:
		return
	if not playing:
		_play("Man_Idle", true)
		return

	var lane_before := int(run.lane)
	var lane_step := queued_lane
	queued_lane = 0
	if Input.is_action_just_pressed("lane_left"):
		lane_step = -1
	if Input.is_action_just_pressed("lane_right"):
		lane_step = 1
	if lane_step != 0:
		rules.move_lane(run, lane_step)
	if int(run.lane) != lane_before:
		lane_changed.emit()

	var on_floor := is_on_floor()
	var want_jump := queued_jump or Input.is_action_just_pressed("jump")
	var want_slide := queued_slide or Input.is_action_just_pressed("slide")
	queued_jump = false
	queued_slide = false
	if on_floor and want_jump and not sliding:
		velocity.y = JUMP_VELOCITY
		_play("Man_RunningJump", false)
		jumped.emit()
	elif on_floor and want_slide and velocity.y <= 0.1:
		sliding = true
		slide_left = SLIDE_TIME
		_set_slide_collision(true)
		_play("Man_Roll", false)
		slid.emit()

	if sliding:
		slide_left -= delta
		if slide_left <= 0.0:
			sliding = false
			_set_slide_collision(false)

	var was_airborne := not on_floor
	if not on_floor:
		velocity.y -= GRAVITY * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

	var speed: float = rules.speed_for(float(run.distance))
	var target_x: float = rules.lane_x(int(run.lane))
	var dx := target_x - global_position.x
	velocity.x = clampf(dx * 10.0, -LANE_SPEED, LANE_SPEED)
	velocity.z = -speed
	move_and_slide()
	if was_airborne and is_on_floor():
		landed.emit()

	rules.add_distance(run, speed * delta)
	rules.check_fall(run, global_position.y)
	if not run.alive:
		playing = false
		_play("Man_Death", false)
		died.emit("fall")
		return

	_update_animation(on_floor)
	_check_hazards()


func collect_coin() -> void:
	if not run.alive:
		return
	rules.collect_coin(run)
	coin_collected.emit()


func _check_hazards() -> void:
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		var collider := collision.get_collider()
		if collider == null:
			continue
		if collider.is_in_group("hazard"):
			_fail_hazard(collider)
			return
	for area in $HazardSense.get_overlapping_areas():
		if area.is_in_group("hazard"):
			_fail_hazard(area)
			return
		if area.is_in_group("coin") and not area.get_meta("taken", false):
			area.set_meta("taken", true)
			area.visible = false
			area.monitoring = false
			collect_coin()


func _fail_hazard(node: Node) -> void:
	var kind := str(node.get_meta("kind", "barrier"))
	var jumping := not is_on_floor()
	if rules.collides(kind, sliding, jumping, global_position.y):
		rules.hit_obstacle(run)
		playing = false
		_play("Man_Death", false)
		died.emit("hit")


func _update_animation(on_floor: bool) -> void:
	if sliding or not on_floor:
		return
	_play("Man_Run", true)


func _build_body() -> void:
	stand_shape = CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28
	capsule.height = 1.55
	stand_shape.shape = capsule
	stand_shape.position = Vector3(0.0, 0.82, 0.0)
	add_child(stand_shape)

	slide_shape = CollisionShape3D.new()
	var slide_capsule := CapsuleShape3D.new()
	slide_capsule.radius = 0.28
	slide_capsule.height = 0.7
	slide_shape.shape = slide_capsule
	slide_shape.position = Vector3(0.0, 0.38, 0.0)
	slide_shape.disabled = true
	add_child(slide_shape)

	var sense := Area3D.new()
	sense.name = "HazardSense"
	sense.monitoring = true
	sense.monitorable = false
	var sense_shape := CollisionShape3D.new()
	var sense_box := BoxShape3D.new()
	sense_box.size = Vector3(0.55, 1.5, 0.55)
	sense_shape.shape = sense_box
	sense_shape.position = Vector3(0.0, 0.8, 0.0)
	sense.add_child(sense_shape)
	add_child(sense)


func _set_slide_collision(enabled: bool) -> void:
	stand_shape.disabled = enabled
	slide_shape.disabled = not enabled
	var sense_shape := $HazardSense.get_child(0) as CollisionShape3D
	var box := sense_shape.shape as BoxShape3D
	if enabled:
		box.size = Vector3(0.55, 0.7, 0.7)
		sense_shape.position = Vector3(0.0, 0.38, 0.0)
	else:
		box.size = Vector3(0.55, 1.5, 0.55)
		sense_shape.position = Vector3(0.0, 0.8, 0.0)


func _load_model() -> void:
	var packed := load("res://assets/character/runner.glb") as PackedScene
	model = packed.instantiate()
	model.scale = Vector3.ONE * 0.364
	model.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	add_child(model)
	_strip_helpers(model)
	anim = _find_anim(model)
	if anim:
		for clip in ["Man_Run", "Man_Idle", "Man_Walk"]:
			if anim.has_animation(clip):
				anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_play("Man_Idle", true)


func _strip_helpers(node: Node) -> void:
	for child in node.get_children():
		if str(child.name).contains("Icosphere"):
			child.queue_free()
		else:
			_strip_helpers(child)


func _find_anim(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := _find_anim(child)
		if found:
			return found
	return null


func _play(clip: String, loop: bool) -> void:
	if anim == null or not anim.has_animation(clip):
		return
	if anim.current_animation == clip and anim.is_playing():
		return
	anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	anim.play(clip)
