extends SceneTree

var failures := 0


func _init() -> void:
	_test_new_run_starts_in_center_lane()
	_test_move_left_from_center_goes_to_left_lane()
	_test_move_left_stops_at_left_edge()
	_test_move_right_stops_at_right_edge()
	_test_lane_positions_are_fixed()
	_test_collecting_coin_adds_score()
	_test_distance_adds_score()
	_test_obstacle_hit_ends_run()
	_test_fall_ends_run()
	_test_slide_avoids_overhead_obstacle()
	_test_standing_hits_overhead_obstacle()
	_test_jump_avoids_low_barrier()
	_test_grounded_hits_low_barrier()
	_test_opening_segments_are_safe()
	_test_same_seed_repeats_track()
	_test_speed_rises_then_caps()
	_test_restart_clears_run()
	if failures == 0:
		print("ALL_TESTS_PASSED")
		quit(0)
	else:
		print("TESTS_FAILED ", failures)
		quit(1)


func _rules():
	var script := load("res://scripts/run_rules.gd")
	if script == null:
		_fail("run_rules.gd is missing")
		return null
	return script.new()


func _fail(message: String) -> void:
	failures += 1
	print("FAIL ", message)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _test_new_run_starts_in_center_lane() -> void:
	var rules = _rules()
	if rules == null:
		return
	var run = rules.new_run(7)
	_expect(run.lane == 1, "new run should start in the center lane")
	_expect(run.alive, "new run should start alive")


func _test_move_left_from_center_goes_to_left_lane() -> void:
	var rules = _rules()
	if rules == null:
		return
	var run = rules.new_run(7)
	rules.move_lane(run, -1)
	_expect(run.lane == 0, "moving left from center should enter the left lane")


func _test_move_left_stops_at_left_edge() -> void:
	var rules = _rules()
	if rules == null:
		return
	var run = rules.new_run(7)
	rules.move_lane(run, -1)
	rules.move_lane(run, -1)
	_expect(run.lane == 0, "moving left from the left lane should stay on the left lane")


func _test_move_right_stops_at_right_edge() -> void:
	var rules = _rules()
	if rules == null:
		return
	var run = rules.new_run(7)
	rules.move_lane(run, 1)
	rules.move_lane(run, 1)
	_expect(run.lane == 2, "moving right from the right lane should stay on the right lane")


func _test_lane_positions_are_fixed() -> void:
	var rules = _rules()
	if rules == null:
		return
	_expect(is_equal_approx(rules.lane_x(0), -1.15), "left lane x should be -1.15")
	_expect(is_equal_approx(rules.lane_x(1), 0.0), "center lane x should be 0")
	_expect(is_equal_approx(rules.lane_x(2), 1.15), "right lane x should be 1.15")


func _test_collecting_coin_adds_score() -> void:
	var rules = _rules()
	if rules == null:
		return
	var run = rules.new_run(7)
	rules.collect_coin(run)
	_expect(run.coins == 1, "collecting a coin should increase coin count to 1")
	_expect(run.score == 10, "collecting a coin should add 10 score")


func _test_distance_adds_score() -> void:
	var rules = _rules()
	if rules == null:
		return
	var run = rules.new_run(7)
	rules.add_distance(run, 12.4)
	_expect(run.distance == 12.4, "distance should accumulate")
	_expect(run.score == 12, "score should include whole meters traveled")


func _test_obstacle_hit_ends_run() -> void:
	var rules = _rules()
	if rules == null:
		return
	var run = rules.new_run(7)
	rules.hit_obstacle(run)
	_expect(not run.alive, "hitting an obstacle should end the run")


func _test_fall_ends_run() -> void:
	var rules = _rules()
	if rules == null:
		return
	var run = rules.new_run(7)
	rules.check_fall(run, -2.1)
	_expect(not run.alive, "falling below the track should end the run")
	var safe = rules.new_run(7)
	rules.check_fall(safe, 0.2)
	_expect(safe.alive, "standing on the track should keep the run alive")


func _test_slide_avoids_overhead_obstacle() -> void:
	var rules = _rules()
	if rules == null:
		return
	_expect(
		not rules.collides("overhead", true, false, 0.0),
		"sliding should pass under an overhead obstacle"
	)


func _test_standing_hits_overhead_obstacle() -> void:
	var rules = _rules()
	if rules == null:
		return
	_expect(
		rules.collides("overhead", false, false, 0.0),
		"standing should hit an overhead obstacle"
	)


func _test_jump_avoids_low_barrier() -> void:
	var rules = _rules()
	if rules == null:
		return
	_expect(
		not rules.collides("barrier", false, true, 0.9),
		"jumping high enough should clear a low barrier"
	)


func _test_grounded_hits_low_barrier() -> void:
	var rules = _rules()
	if rules == null:
		return
	_expect(
		rules.collides("barrier", false, false, 0.0),
		"running on the ground should hit a low barrier"
	)


func _test_opening_segments_are_safe() -> void:
	var rules = _rules()
	if rules == null:
		return
	for index in range(3):
		var segment = rules.segment_for(7, index)
		_expect(segment.kind == "straight", "opening segment %d should be straight" % index)
		_expect(segment.hazards.is_empty(), "opening segment %d should have no hazards" % index)


func _test_same_seed_repeats_track() -> void:
	var rules = _rules()
	if rules == null:
		return
	var a = rules.segment_for(19, 8)
	var b = rules.segment_for(19, 8)
	_expect(a.kind == b.kind, "the same seed and index should repeat the segment kind")
	_expect(a.hazards.size() == b.hazards.size(), "the same seed and index should repeat hazards")
	if a.hazards.size() > 0 and b.hazards.size() > 0:
		_expect(a.hazards[0].lane == b.hazards[0].lane, "the same seed should repeat hazard lanes")


func _test_speed_rises_then_caps() -> void:
	var rules = _rules()
	if rules == null:
		return
	var start_speed = rules.speed_for(0.0)
	var later_speed = rules.speed_for(180.0)
	var capped_speed = rules.speed_for(4000.0)
	_expect(later_speed > start_speed, "speed should rise after running farther")
	_expect(is_equal_approx(capped_speed, 18.0), "speed should cap at 18")
	_expect(capped_speed >= later_speed, "capped speed should not drop")


func _test_restart_clears_run() -> void:
	var rules = _rules()
	if rules == null:
		return
	var run = rules.new_run(7)
	rules.collect_coin(run)
	rules.add_distance(run, 30.0)
	rules.move_lane(run, 1)
	rules.hit_obstacle(run)
	var restarted = rules.new_run(7)
	_expect(restarted.alive, "restart should revive the run")
	_expect(restarted.coins == 0, "restart should clear coins")
	_expect(restarted.score == 0, "restart should clear score")
	_expect(restarted.distance == 0.0, "restart should clear distance")
	_expect(restarted.lane == 1, "restart should return to the center lane")
