extends GutTest
## Checks the order of songs.

const NAMES: Array[String] = ["a", "b", "c", "d", "e"]


func test_every_song_plays_before_one_repeats() -> void:
	var songs := SongList.new(NAMES)
	var heard: Array[String] = [songs.current()]
	for _number: int in 4:
		heard.append(songs.next())
	heard.sort()
	assert_eq(heard, NAMES)


func test_never_the_same_twice_running() -> void:
	var songs := SongList.new(NAMES)
	var last: String = songs.current()
	for _number: int in 200:
		var now: String = songs.next()
		assert_ne(now, last)
		last = now


func test_previous_goes_back() -> void:
	var songs := SongList.new(NAMES)
	var first: String = songs.current()
	var second: String = songs.next()
	songs.next()
	assert_eq(songs.previous(), second)
	assert_eq(songs.previous(), first)
	assert_eq(songs.previous(), first, "there is nothing before the first")


func test_performance_of_skipping() -> void:
	var songs := SongList.new(NAMES)
	var work: Callable = func() -> void:
		for _number: int in 1000:
			songs.next()
	assert_lt(Fixtures.time_ms(work), 15.0, "a thousand songs")
