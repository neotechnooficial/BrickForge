class_name BFEventBus
extends Node
## Event bus with documented payloads, priorities and cancellation. Autoload: BFEvents.

class Subscription:
	extends RefCounted
	var callback: Callable
	var priority: int
	var active: bool = true


class Declaration:
	extends RefCounted
	var schema: Dictionary[StringName, int]
	var cancellable: bool


var _subscriptions: Dictionary[StringName, Array] = {}
var _declarations: Dictionary[StringName, Declaration] = {}
var _warned: Dictionary[StringName, bool] = {}


## Documents an event. [param schema] maps payload keys to TYPE_* constants; TYPE_NIL allows anything.
func declare(id: StringName, schema: Dictionary[StringName, int] = {}, cancellable: bool = false) -> Error:
	if _declarations.has(id):
		BFLog.error(&"events", "Event '%s' is already declared." % id)
		return ERR_ALREADY_EXISTS
	var declaration: Declaration = Declaration.new()
	declaration.schema = schema
	declaration.cancellable = cancellable
	_declarations[id] = declaration
	return OK


func get_declaration(id: StringName) -> Declaration:
	return _declarations.get(id)


## Names of all events, for menus.
func get_declared_ids() -> Array[StringName]:
	var ids: Array[StringName] = _declarations.keys()
	return ids


func is_declared(id: StringName) -> bool:
	return _declarations.has(id)


## Higher priority runs first. Equal priorities run in subscription order.
func subscribe(id: StringName, callback: Callable, priority: int = 0) -> void:
	if not _subscriptions.has(id):
		_subscriptions[id] = []
	var list: Array = _subscriptions[id]
	var index: int = 0
	while index < list.size():
		var other: Subscription = list[index]
		if other.priority < priority:
			break
		index += 1
	var subscription: Subscription = Subscription.new()
	subscription.callback = callback
	subscription.priority = priority
	list.insert(index, subscription)


func unsubscribe(id: StringName, callback: Callable) -> void:
	var list: Array = _subscriptions.get(id, [])
	for index: int in range(list.size() - 1, -1, -1):
		var subscription: Subscription = list[index]
		if subscription.callback == callback:
			subscription.active = false
			list.remove_at(index)


## Runs all subscribers now. Check [method BFEvent.is_cancelled] on the result of cancellable events.
func emit(id: StringName, data: Dictionary = {}) -> BFEvent:
	var declaration: Declaration = _declarations.get(id)
	if OS.is_debug_build():
		_check_payload(id, declaration, data)
	var event: BFEvent = BFEvent.new(id, data, declaration != null and declaration.cancellable)
	var list: Array = _subscriptions.get(id, [])
	# Iterate over a copy: subscribers may subscribe or unsubscribe while the event runs.
	for item: Variant in list.duplicate():
		var subscription: Subscription = item
		if not subscription.callback.is_valid():
			list.erase(subscription)
			continue
		if not subscription.active:
			continue
		subscription.callback.call(event)
		if event.is_cancelled():
			break
	return event


func _check_payload(id: StringName, declaration: Declaration, data: Dictionary) -> void:
	if declaration == null:
		if not _warned.has(id):
			_warned[id] = true
			BFLog.warn(&"events", "Event '%s' was never declared. Call events.declare() first." % id)
		return
	for key: StringName in declaration.schema:
		if not data.has(key):
			BFLog.error(&"events", "Event '%s' is missing '%s'." % [id, key])
			continue
		var wanted: int = declaration.schema[key]
		var actual: int = typeof(data[key])
		var compatible: bool = wanted == TYPE_NIL or wanted == actual \
			or (wanted == TYPE_FLOAT and actual == TYPE_INT) \
			or (wanted == TYPE_STRING_NAME and actual == TYPE_STRING) \
			or (wanted == TYPE_STRING and actual == TYPE_STRING_NAME) \
			or (wanted == TYPE_OBJECT and actual == TYPE_NIL)
		if not compatible:
			BFLog.error(&"events", "Event '%s': '%s' should be %s, not %s." % [id, key, type_string(wanted), type_string(actual)])
