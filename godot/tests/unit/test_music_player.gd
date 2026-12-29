extends GutTest
## Checks the menu's music.

var _music: MusicPlayer


func before_each() -> void:
	_music = add_child_autofree(MusicPlayer.new())


func test_every_song_has_its_file() -> void:
	for tune: Dictionary in JsonFile.read(MusicPlayer.LIST_PATH)["tunes"]:
		assert_true(ResourceLoader.exists(MusicPlayer.FOLDER.path_join(tune["file"])))


func test_resuming_starts_and_names_the_song() -> void:
	watch_signals(_music)
	_music.resume()
	assert_true(_music.playing)
	assert_signal_emitted_with_parameters(_music, "song_changed", [_music.title()])


func test_skipping_changes_the_song() -> void:
	_music.resume()
	var first: String = _music.title()
	_music.skip(1)
	assert_ne(_music.title(), first)
	_music.skip(-1)
	assert_eq(_music.title(), first)


func test_pausing_fades_out_and_holds() -> void:
	_music.resume()
	_music.pause_music()
	await wait_seconds(MusicPlayer.FADE_OUT + 0.2)
	assert_true(_music.stream_paused)
	assert_almost_eq(_music.volume_db, MusicPlayer.SILENT_DB, 0.1)


func test_performance_of_skipping() -> void:
	_music.resume()
	assert_lt(Fixtures.time_ms(_music.skip.bind(1)), 100.0, "loading one song")
