class_name MessageBoard
extends Control
## The words in the middle of the race display: large messages, a wrong-way warning, and small
## notices at the bottom.

const MESSAGE_FOR = 1.6

var _notes := NoteQueue.new()
var _message: PanelContainer
var _note: PanelContainer
var _wrong_way: PanelContainer
var _message_left: float = 0.0


## Sets up the large line, the warning and the queue of notes.
func _init(events: RaceEvents) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	_message = _add_box(UiStyle.block(UiStyle.PANEL, Vector2(18.0, 6.0)), 32, 0.26)
	_wrong_way = _add_box(UiStyle.block(UiStyle.RED, Vector2(18.0, 4.0)), 40, 0.38)
	_text_of(_wrong_way).text = "WRONG WAY"
	_note = _add_box(UiStyle.block(UiStyle.PANEL, Vector2(12.0, 4.0)), 16, 0.93)
	events.message_flashed.connect(flash)
	events.note_posted.connect(_notes.add)


## Show a large message for a moment.
func flash(text: String) -> void:
	_text_of(_message).text = text
	_message_left = MESSAGE_FOR
	_message.visible = true


## Move the messages on.
func update(is_wrong_way: bool, delta: float) -> void:
	_message_left -= delta
	if _message_left <= 0.0:
		_message.visible = false
	_wrong_way.visible = is_wrong_way
	var note: String = _notes.update(delta)
	_note.visible = not note.is_empty()
	_text_of(_note).text = note


## A box of text centred at a share of the height, hidden until needed.
func _add_box(box: PanelContainer, font_size: int, height: float) -> PanelContainer:
	box.add_child(UiStyle.label("", font_size, true))
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = height
	box.anchor_bottom = height
	box.grow_horizontal = GROW_DIRECTION_BOTH
	box.visible = false
	add_child(box)
	return box


## The label in a box.
func _text_of(box: PanelContainer) -> Label:
	return box.get_child(0)
