extends GutTest
## Painted films: the data is sound, everything on the screen is there when it is needed, and it ends by itself.

var film: FilmPanel
var over: int = 0


func before_each() -> void:
	over = 0
	film = FilmPanel.new()
	film.ended.connect(func() -> void: over += 1)
	add_child_autofree(film)
	film.start("opening")
	film.set_process(false)


func test_the_data_is_sound() -> void:
	assert_eq(DataCheck.films("f", StyleData.films()), PackedStringArray())
	assert_eq(float(StyleData.films()["opening"]["seconds"]), 60.0)
	assert_almost_eq(film._voice.stream.get_length(), 60.5, 1.5, "the music is as long as the picture")


func test_every_shot_is_read_before_it_is_seen() -> void:
	film._voice.stop()
	var most: int = 0
	while film.visible and film.clock < 70.0:
		film._process(0.05)
		var read: int = 0
		for shot: Dictionary in film._shots:
			if shot["node"] == null:
				continue
			read += 1
			if (shot["node"] as Node2D).visible:
				var due: int = (shot["about"]["layers"] as Array).size()
				if (shot["layers"] as Array).size() < due and film.clock < 59.9:
					fail_test("a picture is late at %.2f" % film.clock)
		most = maxi(most, read)
	assert_eq(over, 1, "it ends once, by itself")
	assert_between(film.clock, 60.0, 60.2)
	assert_lt(most, 5, "what is over leaves the memory")


func test_skipping_ends_it_once() -> void:
	film.cancel()
	film.cancel()
	assert_eq(over, 1)
	assert_false(film.open())


func test_values_between_two_moments() -> void:
	assert_eq(FilmPanel.at_time([[0, 10], [2, 20]], 1.0)[0], 15.0)
	assert_eq(FilmPanel.at_time([[0, 10], [2, 20]], 9.0)[0], 20.0)
	assert_eq(FilmPanel.at_time([[1, 10], [2, 20]], 0.0)[0], 10.0)
	assert_eq(FilmPanel.at_time([[0, 10], [4, 20]], 1.0, true)[0], 12.5)
