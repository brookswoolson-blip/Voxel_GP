class_name TrackSection
extends RefCounted
## A named stretch of the lap, from one centreline point to another (both included).

const JOINING_WORDS: Array[String] = [
	"a",
	"an",
	"the",
	"and",
	"of",
	"at",
	"to",
	"in",
	"on",
	"do",
	"dos",
	"da",
	"de",
	"del",
	"della",
	"di",
]

var first: int
var last: int
var title: String


## Every word capitalised, except short joining words in the middle of a name.
static func title_case(text: String) -> String:
	var parts: PackedStringArray = text.split(" · ")
	for part: int in parts.size():
		var words: PackedStringArray = parts[part].split(" ")
		for position: int in words.size():
			var word: String = words[position]
			if position > 0 and word.to_lower() in JOINING_WORDS:
				words[position] = word.to_lower()
			else:
				words[position] = word.left(1).to_upper() + word.substr(1)
		parts[part] = " ".join(words)
	return " · ".join(parts)


## Names the points from `first_index` to `last_index`.
func _init(first_index: int, last_index: int, text: String) -> void:
	first = first_index
	last = last_index
	title = title_case(text)


## Whether a centreline point lies in this stretch.
func contains(index: int) -> bool:
	return index >= first and index <= last
