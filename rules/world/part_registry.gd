class_name PartRegistry
extends RefCounted
## Part type name -> script. Content refers to parts by these names.

static var _scripts: Dictionary = {}


static func _builtin() -> Dictionary:
	return {
		"Render": Render, "Description": Description, "Physics": Physics, "Speed": Speed,
		"MeleeWeapon": MeleeWeapon, "Armor": Armor, "Wearable": Wearable, "ItemContainer": ItemContainer, "LightSource": LightSource, "Stance": Stance, "Lure": Lure, "LiquidContainer": LiquidContainer, "Temperature": Temperature, "StormGlass": StormGlass, "Yield": Yield, "Mods": Mods, "Inventory": Inventory, "Anatomy": Anatomy,
		"Brain": Brain, "CriticalCondition": CriticalCondition, "SystemPowers": SystemPowers,
		"Schedule": Schedule, "Boat": Boat,
		"Conversation": Conversation, "Secret": Secret, "Stack": Stack, "Commerce": Commerce,
		"Sanctuary": Sanctuary, "Building": Building, "BuildingPiece": BuildingPiece, "Effects": Effects, "MissileWeapon": MissileWeapon, "Merchant": Merchant, "Hidden": Hidden,
		"HistoryMark": HistoryMark, "Lamp": Lamp, "Relic": Relic, "RelicCache": RelicCache,
	}


static func register(type_name: String, script: Script) -> void:
	_scripts[type_name] = script


static func _all() -> Dictionary:
	var out := _builtin()
	out.merge(_scripts)
	return out


static func types() -> PackedStringArray:
	var out := PackedStringArray(_all().keys())
	out.sort()
	return out


static func create(type_name: String) -> Part:
	var script: Script = _all().get(type_name)
	if script == null:
		return null
	var p: Part = script.new()
	p.type = type_name
	return p
