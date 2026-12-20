class_name SaveStore
extends RefCounted
## Versioned JSON saves. Writes go to a temp file first and replace the old save
## only when the write succeeded, so a failed write never destroys a good save.

const VERSION := 2
## Version 1 held only a hero (M1). Version 2 is the current hero file; the retired side-view
## build also wrote settlement and district sections here, which are now ignored.


static func save_hero(path: String, hero: Hero, streams: RngStreams) -> Error:
	return write_json(path, {"version": VERSION, "hero": hero.to_dict(), "rng": streams.to_dict()})


## The hero with the zone they are in ("world": {"zone": ...}). Same version: the world
## section is new and older readers ignore it.
static func save_game(path: String, hero: Hero, streams: RngStreams, zone: Zone) -> Error:
	return write_json(path, {"version": VERSION, "hero": hero.to_dict(), "rng": streams.to_dict(), "world": {"zone": zone.to_dict()}})


## Returns {"ok", "hero", "rng", "zone"} (zone is null if the save has none), with the zone's
## hero re-attached, or {"ok": false, "error"}.
static func load_game(path: String, db: ContentDB) -> Dictionary:
	var raw := read_json(path)
	if not raw["ok"]:
		return raw
	var data: Dictionary = raw["data"]
	var hero := Hero.from_dict(data["hero"])
	var zone: Zone = null
	if data.has("world") and (data["world"] as Dictionary).has("zone"):
		zone = Zone.from_dict(data["world"]["zone"], db)
		zone.attach_hero(hero)
	return {"ok": true, "hero": hero, "rng": RngStreams.from_dict(data["rng"]), "zone": zone}


static func write_json(path: String, payload: Dictionary) -> Error:
	var tmp_path := path + ".tmp"
	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(payload, "\t", true))
	file.close()
	if FileAccess.file_exists(path):
		var remove_err := DirAccess.remove_absolute(path)
		if remove_err != OK:
			return remove_err
	return DirAccess.rename_absolute(tmp_path, path)


## Returns {"ok": true, "hero": Hero, "rng": RngStreams} or {"ok": false, "error": String}.
## A bad file is reported and left untouched.
static func load_hero(path: String) -> Dictionary:
	var raw := read_json(path)
	if not raw["ok"]:
		return raw
	var data: Dictionary = raw["data"]
	return {"ok": true, "hero": Hero.from_dict(data["hero"]), "rng": RngStreams.from_dict(data["rng"])}


## Returns {"ok": true, "data": Dictionary} or {"ok": false, "error": String}.
static func read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "missing"}
	var text := FileAccess.get_file_as_string(path)
	var json := JSON.new()
	if json.parse(text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return {"ok": false, "error": "corrupt"}
	var data: Dictionary = json.data
	var version := int(data.get("version", 0))
	if version < 1 or version > VERSION:
		return {"ok": false, "error": "unsupported_version_%d" % version}
	if not data.has("hero") or not data.has("rng"):
		return {"ok": false, "error": "incomplete"}
	return {"ok": true, "data": data}
