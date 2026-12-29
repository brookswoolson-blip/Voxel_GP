class_name MusicPlayer
extends AudioStreamPlayer
## Plays the songs while a menu is open. It fades out for a race and later carries on from where
## it stopped.

signal song_changed(title: String)

const LIST_PATH = "res://data/music.json"
const FOLDER = "res://assets/audio/music"
const LOUDNESS_DB = -8.0
const SILENT_DB = -50.0
const FADE_IN = 1.5
const FADE_OUT = 0.5

var _songs: SongList
var _files: Dictionary[String, String] = {}
var _fade: Tween


## Reads the list of songs and shuffles them.
func _init() -> void:
	name = "MusicPlayer"
	SoundBus.ensure(SoundBus.MUSIC)
	bus = SoundBus.MUSIC
	for tune: Dictionary in JsonFile.read(LIST_PATH)["tunes"]:
		_files[tune["name"]] = tune["file"]
	var names: Array[String] = []
	names.assign(_files.keys())
	_songs = SongList.new(names)
	volume_db = SILENT_DB
	finished.connect(skip.bind(1))


## The song that is playing or would play next.
func title() -> String:
	return _songs.current()


## Fade in, carrying on where the music stopped.
func resume() -> void:
	if stream == null:
		_load_song()
	if not playing:
		play()
	stream_paused = false
	_fade_to(LOUDNESS_DB, FADE_IN)
	song_changed.emit(title())


## Fade out and hold the place.
func pause_music() -> void:
	_fade_to(SILENT_DB, FADE_OUT)
	_fade.tween_callback(set_stream_paused.bind(true))


## Go to the next song (1) or the one before (-1).
func skip(steps: int) -> void:
	if steps > 0:
		_songs.next()
	else:
		_songs.previous()
	_load_song()
	play()
	song_changed.emit(title())


## Load the current song.
func _load_song() -> void:
	stream = load(FOLDER.path_join(_files[_songs.current()]))


## Move the volume over some seconds.
func _fade_to(volume: float, seconds: float) -> void:
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(self, "volume_db", volume, seconds)
