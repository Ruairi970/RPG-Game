class_name HistoryGrammar
extends RefCounted
## A small replacement grammar, the kind Caves of Qud writes its sultan gospels with (Grinblat and
## Bucklew 2017): `#slot#` takes the slot's value from the context, picking from a list with the
## history stream; `#slot.cap#` capitalises the first letter. A slot the context lacks becomes
## MISSING, which content validation looks for, so it never reaches a player.

const MISSING := "<missing>"


static func expand(template: String, ctx: Dictionary, rng: RandomNumberGenerator) -> String:
	var parts := template.split("#")
	var out := ""
	for i in parts.size():
		if i % 2 == 0:
			out += parts[i]
			continue
		var slot := parts[i]
		var cap := slot.ends_with(".cap")
		var key := slot.trim_suffix(".cap")
		var text := MISSING
		if ctx.has(key):
			var value: Variant = ctx[key]
			if value is Array or value is PackedStringArray:
				text = str(value[RngStreams.range_in(rng, 0, value.size() - 1)]) if value.size() > 0 else MISSING
			else:
				text = str(value)
		if cap and text.length() > 0:
			text = text[0].to_upper() + text.substr(1)
		out += text
	return out


## The slots a template names, each once, in order.
static func slots(template: String) -> PackedStringArray:
	var out := PackedStringArray()
	var parts := template.split("#")
	for i in range(1, parts.size(), 2):
		var key := parts[i].trim_suffix(".cap")
		if not out.has(key):
			out.append(key)
	return out
