class_name GameSettings
extends RefCounted
## The player's choices from the menu, best laps and last track, kept in the user folder.

const DEFAULT_PATH = "user://settings.cfg"
const DIFFICULTIES: Array[String] = [
	"Easiest", "Easy", "Intermediate", "Hard", "Hardest"
]
const HANDLING_MODES: Array[String] = ["arcade", "simcade", "sim"]
const MAX_OPPONENTS = 14
const MAX_LAPS = 25

var car: String = "fiero_v8"
var paint: int = 0
var opponents: int = MAX_OPPONENTS
var difficulty: int = 0
var laps: int = 5
var gamepad: bool = false
var handling: String = "arcade"
var metric: bool = false
var open_class: bool = false
var cockpit_view: bool = false
var track: String = "ra"

var _path: String
var _best_laps: Dictionary[String, float] = {}


## Uses the file at `path`; nothing is read until load_saved.
func _init(path: String = DEFAULT_PATH) -> void:
	_path = path


## Read the saved choices; anything missing or out of range falls back to something valid.
func load_saved() -> void:
	var file := ConfigFile.new()
	if file.load(_path) != OK:
		return
	for key: String in _saved_names():
		var value: Variant = file.get_value("setup", key, get(key))
		if typeof(value) == typeof(get(key)):
			set(key, value)
	opponents = clampi(opponents, 0, MAX_OPPONENTS)
	difficulty = clampi(difficulty, 0, DIFFICULTIES.size() - 1)
	laps = clampi(laps, 1, MAX_LAPS)
	if handling not in HANDLING_MODES:
		handling = "arcade"
	if file.has_section("best_laps"):
		for track_id: String in file.get_section_keys("best_laps"):
			_best_laps[track_id] = float(file.get_value("best_laps", track_id))


## Write every choice and best lap.
func save() -> void:
	var file := ConfigFile.new()
	for key: String in _saved_names():
		file.set_value("setup", key, get(key))
	for track_id: String in _best_laps:
		file.set_value("best_laps", track_id, _best_laps[track_id])
	file.save(_path)


## The handling in effect: the tyre models need analog controls, so keys always mean Arcade.
func active_handling() -> String:
	return handling if gamepad else "arcade"


## The best lap on a track in seconds, or -1 if none is set.
func best_lap(track_id: String) -> float:
	return _best_laps.get(track_id, -1.0)


## Keep a lap time if it beats the best one; true if it did.
func offer_best_lap(track_id: String, seconds: float) -> bool:
	var best: float = best_lap(track_id)
	if best >= 0.0 and seconds >= best:
		return false
	_best_laps[track_id] = seconds
	return true


## The settings that are written to the file.
func _saved_names() -> PackedStringArray:
	return [
		"car",
		"paint",
		"opponents",
		"difficulty",
		"laps",
		"gamepad",
		"handling",
		"metric",
		"open_class",
		"cockpit_view",
		"track",
	]
