class_name Schedule
extends Part
## Where someone goes through the day: each entry starts at a minute of the day and
## names a tile and what they do there. Entries are sorted by `from`.

var home := Vector2i(-1, -1)
var entries: Array = []  # [{"from": minute, "at": Vector2i, "activity": String}]
var own_day: Dictionary = {}  # {"home", "entries"} kept while they live at a hub, given back when they leave


## The last entry at or before `minute`, wrapping round midnight to the day's last one.
func entry_at(minute: int) -> Dictionary:
	if entries.is_empty():
		return {}
	var found: Dictionary = entries[entries.size() - 1]
	for entry: Dictionary in entries:
		if int(entry["from"]) <= minute:
			found = entry
	return found
