extends GutTest


func _filled(times: Array[float], kept: int = 300) -> FrameStats:
	var stats: FrameStats = FrameStats.new(kept)
	for ms: float in times:
		stats.add(ms)
	return stats


func test_sums() -> void:
	var stats: FrameStats = _filled([10.0, 20.0, 30.0, 40.0])
	assert_almost_eq(stats.average(), 25.0, 0.001)
	assert_almost_eq(stats.fps(), 40.0, 0.001)
	assert_eq(stats.worst(), 40.0)
	assert_eq(stats.percentile(0.5), 20.0)
	assert_eq(stats.percentile(1.0), 40.0)
	assert_eq(stats.late_share(), 0.5)


func test_old_frames_drop_out() -> void:
	var stats: FrameStats = _filled([900.0, 1.0, 2.0, 3.0], 3)
	assert_eq(stats.count(), 3)
	assert_eq(stats.worst(), 3.0)
	stats.add(4.0)
	assert_eq(Array(stats.recent(10)), [2.0, 3.0, 4.0])
	assert_eq(Array(stats.recent(2)), [3.0, 4.0])


func test_holds_60() -> void:
	assert_false(FrameStats.new().holds_60(), "no frames prove nothing")
	var smooth: Array[float] = []
	smooth.resize(200)
	smooth.fill(16.7)
	assert_true(_filled(smooth).holds_60())
	smooth[0] = 33.4
	assert_true(_filled(smooth).holds_60(), "one missed frame in 200 is allowed")
	for i: int in 5:
		smooth[i] = 33.4
	assert_false(_filled(smooth).holds_60())
	smooth.fill(20.0)
	assert_false(_filled(smooth).holds_60(), "a steady 50 fps is not 60")
