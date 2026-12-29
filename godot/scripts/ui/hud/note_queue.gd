class_name NoteQueue
extends RefCounted
## Small notices waiting for their turn at the bottom of the screen. Those that arrive together
## are shown most important first.

const SHOWN_FOR = 3.5

var _waiting: Array[Dictionary] = []
var _shown: String = ""
var _left: float = 0.0


## Add a notice. Lower priorities come first.
func add(text: String, priority: int) -> void:
	var place: int = _waiting.size()
	while place > 0 and _waiting[place - 1]["priority"] > priority:
		place -= 1
	_waiting.insert(place, { "text": text, "priority": priority })


## The notice to show now, or nothing.
func update(delta: float) -> String:
	_left -= delta
	if _left <= 0.0:
		_shown = ""
		if not _waiting.is_empty():
			_shown = _waiting.pop_front()["text"]
			_left = SHOWN_FOR
	return _shown
