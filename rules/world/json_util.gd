class_name JsonUtil
extends RefCounted
## Turns rules values into JSON-safe values and back, so saves round-trip byte for byte.
## Vector2i is tagged {"@v2i": [x, y]}; whole-number floats from JSON come back as ints.


static func encode(v: Variant) -> Variant:
	match typeof(v):
		TYPE_VECTOR2I:
			return {"@v2i": [v.x, v.y]}
		TYPE_PACKED_STRING_ARRAY:
			return Array(v)
		TYPE_ARRAY:
			var out: Array = []
			for item: Variant in v:
				out.append(encode(item))
			return out
		TYPE_DICTIONARY:
			var out := {}
			for key: Variant in v:
				out[str(key)] = encode(v[key])
			return out
	return v


static func decode(v: Variant) -> Variant:
	match typeof(v):
		TYPE_FLOAT:
			return int(v) if float(int(v)) == v else v
		TYPE_ARRAY:
			var out: Array = []
			for item: Variant in v:
				out.append(decode(item))
			return out
		TYPE_DICTIONARY:
			if v.size() == 1 and v.has("@v2i"):
				return Vector2i(int(v["@v2i"][0]), int(v["@v2i"][1]))
			var out := {}
			for key: Variant in v:
				out[key] = decode(v[key])
			return out
	return v
