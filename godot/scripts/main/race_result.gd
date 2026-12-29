class_name RaceResult
extends RefCounted
## What the menu says after a race.

var title: String
var text: String


## Sums up a race that has just ended for the player.
func _init(session: RaceSession, best_lap: float) -> void:
	var place: int = session.player_place()
	var field: int = session.cars.size()
	var is_out: bool = session.player.is_broken
	title = "You lost"
	text = "Finished P%d of %d" % [place, field]
	if is_out:
		title = "Retired"
		var lap: int = maxi(1, session.timer.lap)
		text = (
				"Out on lap %d of %d (%s)"
				% [lap, session.laps, session.player.broken_reason]
		)
	elif place == 1:
		title = "You won!"
		text = "Chequered flag: first of %d" % field
	var track: String = session.circuit.definition.title
	text += " at %s · race time %s" % [track, Units.lap_time(session.race_time)]
	if best_lap >= 0.0:
		text += " · best lap " + Units.lap_time(best_lap)
