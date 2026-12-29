@tool
class_name BFLog
extends RefCounted
## Central log. Keeps a short history so tools and tests can read what happened.

const MAX_HISTORY: int = 500

static var history: PackedStringArray = PackedStringArray()


static func info(source: StringName, message: String) -> void:
	print(_remember("INFO", source, message))


static func warn(source: StringName, message: String) -> void:
	push_warning(_remember("WARN", source, message))


static func error(source: StringName, message: String) -> void:
	push_error(_remember("ERROR", source, message))


## True when any remembered line contains [param text].
static func contains(text: String) -> bool:
	for line: String in history:
		if line.contains(text):
			return true
	return false


static func clear() -> void:
	history = PackedStringArray()


static func _remember(level: String, source: StringName, message: String) -> String:
	var line: String = "[BrickForge][%s][%s] %s" % [level, source, message]
	history.append(line)
	if history.size() > MAX_HISTORY:
		history = history.slice(history.size() - MAX_HISTORY)
	return line
