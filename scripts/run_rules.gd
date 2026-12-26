extends RefCounted

const LANE_X := [-1.15, 0.0, 1.15]
const FALL_Y := -2.0
const SPEED_START := 9.0
const SPEED_CAP := 18.0
const SPEED_GAIN := 0.02
const SEGMENT_LENGTH := 16.0
const COIN_SCORE := 10
const BARRIER_CLEAR_HEIGHT := 0.7


func new_run(seed: int) -> Dictionary:
	return {
		"seed": seed,
		"lane": 1,
		"alive": true,
		"coins": 0,
		"score": 0,
		"distance": 0.0,
	}


func move_lane(run: Dictionary, direction: int) -> void:
	if not run.alive:
		return
	run.lane = clampi(int(run.lane) + direction, 0, 2)


func lane_x(lane: int) -> float:
	return LANE_X[clampi(lane, 0, 2)]


func collect_coin(run: Dictionary) -> void:
	if not run.alive:
		return
	run.coins = int(run.coins) + 1
	_refresh_score(run)


func add_distance(run: Dictionary, meters: float) -> void:
	if not run.alive:
		return
	run.distance = float(run.distance) + meters
	_refresh_score(run)


func hit_obstacle(run: Dictionary) -> void:
	run.alive = false


func check_fall(run: Dictionary, y: float) -> void:
	if y < FALL_Y:
		run.alive = false


func collides(kind: String, sliding: bool, jumping: bool, height: float) -> bool:
	if kind == "overhead":
		return not sliding
	if kind == "barrier":
		return not (jumping and height >= BARRIER_CLEAR_HEIGHT)
	if kind == "gap":
		return not jumping
	return true


func speed_for(distance: float) -> float:
	return minf(SPEED_CAP, SPEED_START + distance * SPEED_GAIN)


func segment_for(seed: int, index: int) -> Dictionary:
	var segment := {
		"index": index,
		"kind": "straight",
		"length": SEGMENT_LENGTH,
		"hazards": [],
		"coins": [],
	}
	if index < 3:
		segment.coins = _coin_line(1, 4.0)
		return segment

	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d" % [seed, index])
	var roll := rng.randi_range(0, 5)
	if roll == 0:
		segment.kind = "gap"
		segment.hazards = [{"kind": "gap", "lane": 1, "z": 8.0}]
		segment.coins = [{"lane": 1, "z": 8.0}]
	elif roll == 1:
		segment.kind = "barrier"
		var lane := rng.randi_range(0, 2)
		segment.hazards = [{"kind": "barrier", "lane": lane, "z": 9.0}]
		segment.coins = _coin_line((lane + 1) % 3, 3.0)
	elif roll == 2:
		segment.kind = "overhead"
		var lane := rng.randi_range(0, 2)
		segment.hazards = [{"kind": "overhead", "lane": lane, "z": 9.0}]
		segment.coins = _coin_line(lane, 3.0)
	elif roll == 3:
		segment.kind = "mixed"
		var barrier_lane := rng.randi_range(0, 2)
		var overhead_lane := (barrier_lane + 1) % 3
		segment.hazards = [
			{"kind": "barrier", "lane": barrier_lane, "z": 6.0},
			{"kind": "overhead", "lane": overhead_lane, "z": 11.0},
		]
		segment.coins = _coin_line((barrier_lane + 2) % 3, 4.0)
	else:
		segment.kind = "straight"
		segment.coins = _coin_line(rng.randi_range(0, 2), 3.0)
	return segment


func _coin_line(lane: int, start_z: float) -> Array:
	var coins: Array = []
	for i in range(4):
		coins.append({"lane": lane, "z": start_z + float(i) * 2.2})
	return coins


func _refresh_score(run: Dictionary) -> void:
	run.score = int(run.distance) + int(run.coins) * COIN_SCORE
