class_name RevBar
extends Control
## The rev counter: twelve blocks, the last two of them past the redline.

const BLOCKS = 12
const RED_FROM = 10
## The redline sits at this share of the bar.
const REDLINE_SHARE = 10.0 / 12.0
const BLOCK_SIZE = Vector2(9.0, 12.0)
const GAP = 2.0
const OFF = Color(1.0, 1.0, 1.0, 0.18)
const HOT = Color(1.0, 0.23, 0.23)

var _lit: int = 0


## How many blocks light up at an engine speed.
static func blocks_for(rpm: float, redline: float) -> int:
	return clampi(ceili(rpm / redline * REDLINE_SHARE * BLOCKS), 0, BLOCKS)


## Makes room for all the blocks.
func _init() -> void:
	custom_minimum_size = Vector2((BLOCK_SIZE.x + GAP) * BLOCKS - GAP, BLOCK_SIZE.y)


## Lights the blocks up to the engine speed.
func _draw() -> void:
	for block: int in BLOCKS:
		var colour: Color = OFF
		if block < _lit:
			colour = HOT if block >= RED_FROM else Color.WHITE
		draw_rect(Rect2(Vector2(block * (BLOCK_SIZE.x + GAP), 0.0), BLOCK_SIZE), colour)


## Show an engine speed.
func show_revs(rpm: float, redline: float) -> void:
	var lit: int = blocks_for(rpm, redline)
	if lit != _lit:
		_lit = lit
		queue_redraw()
