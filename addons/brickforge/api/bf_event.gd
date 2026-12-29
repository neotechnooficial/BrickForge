@tool
class_name BFEvent
extends RefCounted
## One emitted event. Subscribers receive this object.

var id: StringName
var data: Dictionary
var cancellable: bool = false

var _cancelled: bool = false


func _init(event_id: StringName, payload: Dictionary, can_cancel: bool) -> void:
	id = event_id
	data = payload
	cancellable = can_cancel


## Stops the event. Later subscribers do not run and the emitter skips its default behavior.
func cancel() -> void:
	if not cancellable:
		BFLog.warn(&"events", "Event '%s' cannot be cancelled." % id)
		return
	_cancelled = true


func is_cancelled() -> bool:
	return _cancelled
