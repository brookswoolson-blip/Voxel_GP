class_name SongList
extends RefCounted
## The order the menu's songs play in: shuffled, with a way back to the ones already heard.

const MOST_REMEMBERED = 64

var _names: Array[String]
var _order: Array[String] = []
var _place: int = 0
var _heard: Array[String] = []


## Shuffles the songs for the first round.
func _init(names: Array[String]) -> void:
	_names = names
	_order = _shuffled("")


## The song to play now.
func current() -> String:
	return _order[_place]


## Move on to the next song, shuffling again after the last one.
func next() -> String:
	_heard.append(current())
	if _heard.size() > MOST_REMEMBERED:
		_heard.pop_front()
	_place += 1
	if _place >= _order.size():
		_order = _shuffled(_order[-1])
		_place = 0
	return current()


## Go back to the song heard before this one, if there was one.
func previous() -> String:
	if not _heard.is_empty():
		_order[_place] = _heard.pop_back()
	return current()


## A new order that doesn't begin with the song just heard.
func _shuffled(last: String) -> Array[String]:
	var order: Array[String] = _names.duplicate()
	order.shuffle()
	if order.size() > 1 and order[0] == last:
		order.append(order.pop_front())
	return order
