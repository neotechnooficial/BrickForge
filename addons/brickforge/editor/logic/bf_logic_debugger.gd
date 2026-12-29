@tool
class_name BFLogicDebugger
extends EditorDebuggerPlugin
## Connects the Logic page with a running play-test.

signal node_ran(id: int, variables: Dictionary)
signal stopped(id: int)
signal ended

var _breakpoints: Array = []


func _has_capture(prefix: String) -> bool:
	return prefix == "brickforge"


func _capture(message: String, data: Array, _session: int) -> bool:
	match message:
		"brickforge:ready":
			send_breakpoints(_breakpoints)
		"brickforge:node":
			node_ran.emit(int(str(data[0])), data[1] as Dictionary)
		"brickforge:break":
			stopped.emit(int(str(data[0])))
		_:
			return false
	return true


func _setup_session(session_id: int) -> void:
	get_session(session_id).stopped.connect(func() -> void: ended.emit())


func send_breakpoints(ids: Array) -> void:
	_breakpoints = ids
	_send("brickforge:breakpoints", ids)


func send_continue() -> void:
	_send("brickforge:continue", [])
	ended.emit()


func _send(message: String, data: Array) -> void:
	for session: EditorDebuggerSession in get_sessions():
		if session.is_active():
			session.send_message(message, data)
