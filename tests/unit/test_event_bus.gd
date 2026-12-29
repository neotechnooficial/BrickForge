extends GutTest

var _bus: BFEventBus
var _calls: PackedStringArray


func before_each() -> void:
	_bus = autofree(BFEventBus.new())
	_calls = PackedStringArray()


func _record(_event: BFEvent, text: String) -> void:
	_calls.append(text)


func test_priority_then_subscription_order() -> void:
	_bus.declare(&"x")
	_bus.subscribe(&"x", _record.bind("a"))
	_bus.subscribe(&"x", _record.bind("b"))
	_bus.subscribe(&"x", _record.bind("first"), 10)
	_bus.subscribe(&"x", _record.bind("last"), -1)
	_bus.emit(&"x")
	assert_eq(_calls, PackedStringArray(["first", "a", "b", "last"]))


func test_cancel_stops_later_subscribers() -> void:
	_bus.declare(&"x", {}, true)
	_bus.subscribe(&"x", func(event: BFEvent) -> void: event.cancel(), 1)
	_bus.subscribe(&"x", _record.bind("never"))
	assert_true(_bus.emit(&"x").is_cancelled())
	assert_true(_calls.is_empty())


func test_cancel_is_ignored_when_not_allowed() -> void:
	_bus.declare(&"x")
	_bus.subscribe(&"x", func(event: BFEvent) -> void: event.cancel(), 1)
	_bus.subscribe(&"x", _record.bind("runs"))
	assert_false(_bus.emit(&"x").is_cancelled())
	assert_eq(_calls.size(), 1)


func test_unsubscribe_during_emit() -> void:
	_bus.declare(&"x")
	var second: Callable = _record.bind("second")
	_bus.subscribe(&"x", func(_event: BFEvent) -> void: _bus.unsubscribe(&"x", second), 1)
	_bus.subscribe(&"x", second)
	_bus.emit(&"x")
	assert_true(_calls.is_empty())


class Listener:
	extends Node

	func listen(_event: BFEvent) -> void:
		pass


func test_freed_subscriber_is_skipped() -> void:
	_bus.declare(&"x")
	var listener: Listener = Listener.new()
	_bus.subscribe(&"x", listener.listen, 1)
	_bus.subscribe(&"x", _record.bind("alive"))
	listener.free()
	_bus.emit(&"x")
	assert_eq(_calls, PackedStringArray(["alive"]))


func test_wrong_payload_is_reported() -> void:
	_bus.declare(&"x", {&"slot": TYPE_INT})
	_bus.emit(&"x", {})
	assert_push_error("missing 'slot'")
	_bus.emit(&"x", {&"slot": "text"})
	assert_push_error("should be int")
	_bus.emit(&"x", {&"slot": 1})
	assert_push_error_count(2)
