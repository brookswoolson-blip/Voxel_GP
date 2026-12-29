extends GutTest
## Checks large messages, the warning and notes.

var _events: RaceEvents
var _board: MessageBoard


func before_each() -> void:
	_events = RaceEvents.new()
	_board = add_child_autofree(MessageBoard.new(_events))
	_board.update(false, 0.01)


func test_messages_flash() -> void:
	_events.flash_message("GO!")
	assert_true(_box(0).visible)
	assert_eq((_box(0).get_child(0) as Label).text, "GO!")
	_board.update(false, MessageBoard.MESSAGE_FOR + 0.1)
	assert_false(_box(0).visible)


func test_wrong_way() -> void:
	assert_false(_box(1).visible)
	_board.update(true, 0.01)
	assert_true(_box(1).visible)


func test_notes_are_shown_in_turn() -> void:
	_events.post_note("Rain is starting")
	_board.update(false, 0.01)
	assert_true(_box(2).visible)
	assert_eq((_box(2).get_child(0) as Label).text, "Rain is starting")


func test_performance_of_updates() -> void:
	var work: Callable = func() -> void:
		for _number: int in 200:
			_board.update(false, 0.0)
	assert_lt(Fixtures.time_ms(work), 15.0, "two hundred frames")


func _box(number: int) -> Control:
	return _board.get_child(number)
