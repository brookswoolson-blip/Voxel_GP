class_name SoundBus
extends RefCounted
## Makes the audio buses the game mixes its sounds on, once each.

const MUSIC = &"Music"
const RACE = &"Race"


## A bus with this name that feeds another one, made if it isn't there yet; returns its index.
static func ensure(bus_name: StringName, target: StringName = &"Master") -> int:
	var index: int = AudioServer.get_bus_index(bus_name)
	if index >= 0:
		return index
	index = AudioServer.bus_count
	AudioServer.add_bus(index)
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, target)
	return index


## A looping copy of a recorded sound.
static func looping(path: String) -> AudioStreamWAV:
	var sound: AudioStreamWAV = load(path)
	sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sound.loop_begin = 0
	sound.loop_end = roundi(sound.get_length() * sound.mix_rate)
	return sound
