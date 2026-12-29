class_name JsonFile
extends RefCounted
## Reads the game's JSON data files.


## The dictionary stored in a JSON file, or an empty one (with an error) if it can't be read.
static func read(path: String) -> Dictionary:
	var json := JSON.new()
	if (
			json.parse(FileAccess.get_file_as_string(path)) == OK
			and json.data is Dictionary
	):
		return json.data
	push_error("Can't read %s as a JSON dictionary" % path)
	return {}


## Every JSON file in a folder, in file name order.
static func read_folder(folder: String) -> Array[Dictionary]:
	var files: Array[Dictionary] = []
	for file_name: String in DirAccess.get_files_at(folder):
		if file_name.ends_with(".json"):
			files.append(read(folder.path_join(file_name)))
	return files


## A colour written as [red, green, blue] from 0 to 255.
static func to_colour(channels: Array) -> Color:
	return Color8(int(channels[0]), int(channels[1]), int(channels[2]))
