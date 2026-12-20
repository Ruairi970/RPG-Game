extends GdUnitTestSuite
## Bones 1, Task 1: entities are bags of parts that talk through events (Qud's model).


class Counter extends Part:
	var tag := ""
	var count := 0

	func _init() -> void:
		type = "TestCounter"

	func wants(event_id: StringName) -> bool:
		return event_id == &"ping"

	func handle(ev: GameEvent) -> void:
		count += 1
		var seen: Array = ev.data.get("seen", [])
		seen.append(tag)
		ev.data["seen"] = seen

	func to_dict() -> Dictionary:
		return {"type": type, "tag": tag, "count": count}

	func load_dict(d: Dictionary) -> void:
		tag = str(d.get("tag", ""))
		count = int(d.get("count", 0))


class Gate extends Part:
	var closed := true

	func _init() -> void:
		type = "TestGate"

	func wants(event_id: StringName) -> bool:
		return event_id == &"ping"

	func handle(ev: GameEvent) -> void:
		if closed:
			ev.veto("closed")


func _counter(tag: String) -> Counter:
	var c := Counter.new()
	c.tag = tag
	return c


func test_fire_visits_parts_in_insertion_order() -> void:
	var e := Entity.new("e1", "test")
	var a := e.add_part(_counter("a")) as Counter
	var b := e.add_part(_counter("b")) as Counter
	var ev := e.fire(GameEvent.new(&"ping"))
	assert_array(ev.data["seen"]).is_equal(["a", "b"])
	assert_int(a.count).is_equal(1)
	assert_int(b.count).is_equal(1)
	assert_bool(ev.vetoed).is_false()


func test_a_veto_stops_later_parts() -> void:
	var e := Entity.new("e1", "test")
	e.add_part(Gate.new())
	var c := e.add_part(_counter("c")) as Counter
	var ev := e.fire(GameEvent.new(&"ping"))
	assert_int(c.count).is_equal(0)
	assert_bool(ev.vetoed).is_true()
	assert_str(ev.reason).is_equal("closed")


func test_get_part_finds_by_type() -> void:
	var e := Entity.new("e1", "test")
	e.add_part(Gate.new())
	assert_bool(e.has_part("TestGate")).is_true()
	assert_object(e.get_part("Nope")).is_null()


func test_entity_round_trips_byte_for_byte() -> void:
	PartRegistry.register("TestCounter", Counter)
	var e := Entity.new("e1", "test")
	e.pos = Vector2i(3, 4)
	var c := _counter("x")
	c.count = 7
	e.add_part(c)
	var first := JSON.stringify(e.to_dict())
	var copy := Entity.from_dict(JSON.parse_string(first))
	assert_str(JSON.stringify(copy.to_dict())).is_equal(first)
	assert_int((copy.get_part("TestCounter") as Counter).count).is_equal(7)
	assert_that(copy.pos).is_equal(Vector2i(3, 4))
