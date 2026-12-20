extends GdUnitTestSuite
## Bones 1, Task 2: blueprints with inheritance (Qud's ObjectBlueprints, as Resources).


class Stat extends Part:
	var a := 0
	var b := 0

	func to_dict() -> Dictionary:
		return {"type": type, "a": a, "b": b}

	func load_dict(d: Dictionary) -> void:
		a = int(d.get("a", 0))
		b = int(d.get("b", 0))


func _def(id: String, inherits: String, parts: Array[Dictionary], abstract := false) -> BlueprintDef:
	var d := BlueprintDef.new()
	d.id = id
	d.inherits = inherits
	d.parts = parts
	d.abstract = abstract
	d.display_name = id
	return d


func _book() -> Blueprints:
	PartRegistry.register("TestStat", Stat)
	var bp := Blueprints.new()
	bp.add(_def("creature", "", [{"type": "TestStat", "params": {"a": 1, "b": 2}}], true))
	bp.add(_def("hound", "creature", [{"type": "TestStat", "params": {"b": 9}}]))
	bp.validate()
	return bp


func test_child_inherits_and_overrides_params() -> void:
	var bp := _book()
	var r := bp.resolved("hound")
	assert_int(int(r["parts"]["TestStat"]["a"])).is_equal(1)
	assert_int(int(r["parts"]["TestStat"]["b"])).is_equal(9)
	var e := bp.spawn("hound", "hound_0")
	assert_str(e.blueprint).is_equal("hound")
	assert_int((e.get_part("TestStat") as Stat).b).is_equal(9)


func test_abstract_blueprints_cannot_spawn() -> void:
	var bp := _book()
	assert_object(bp.spawn("creature", "x")).is_null()
	assert_bool(bp.errors.size() > 0).is_true()


func test_bad_blueprints_are_reported_not_crashed() -> void:
	var bp := Blueprints.new()
	bp.add(_def("orphan", "missing", []))
	bp.add(_def("loop_a", "loop_b", []))
	bp.add(_def("loop_b", "loop_a", []))
	bp.add(_def("odd", "", [{"type": "Nope", "params": {}}]))
	bp.validate()
	assert_int(bp.errors.size()).is_equal(4)
	assert_dict(bp.resolved("orphan")).is_empty()
	assert_dict(bp.resolved("loop_a")).is_empty()
	assert_dict(bp.resolved("odd")).is_empty()


func test_shipped_blueprints_are_valid() -> void:
	var db := ContentDB.load_default()
	assert_array(Array(db.blueprints.errors)).is_empty()
	assert_bool(db.blueprints.defs.has("base_creature")).is_true()
