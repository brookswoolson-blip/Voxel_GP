extends GutTest
## Checks the order and time of small notes.


func test_important_notes_come_first() -> void:
	var notes := NoteQueue.new()
	notes.add("later", 1)
	notes.add("second", 0)
	notes.add("last", 1)
	assert_eq(notes.update(0.1), "second")
	assert_eq(notes.update(NoteQueue.SHOWN_FOR), "later")
	assert_eq(notes.update(NoteQueue.SHOWN_FOR), "last")
	assert_eq(notes.update(NoteQueue.SHOWN_FOR), "")


func test_a_note_stays_for_a_while() -> void:
	var notes := NoteQueue.new()
	notes.add("one", 1)
	notes.add("two", 1)
	notes.update(0.1)
	assert_eq(notes.update(NoteQueue.SHOWN_FOR - 0.2), "one")
	assert_eq(notes.update(0.3), "two")


func test_performance_of_a_long_queue() -> void:
	var work: Callable = func() -> void:
		var notes := NoteQueue.new()
		for number: int in 200:
			notes.add("note", number % 3)
			notes.update(0.01)
	assert_lt(Fixtures.time_ms(work), 20.0, "two hundred notes")
