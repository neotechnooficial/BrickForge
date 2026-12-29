@tool
class_name BFIds
extends RefCounted
## Id rules shared by the runtime and the editors.

static var _namespaced_pattern: RegEx = RegEx.create_from_string("^[a-z][a-z0-9_]*(\\.[a-z0-9_]+)+$")
static var _plain_pattern: RegEx = RegEx.create_from_string("^[a-z][a-z0-9_]*$")


## True for "module.name" style ids.
static func is_namespaced(id: String) -> bool:
	return _namespaced_pattern.search(id) != null


## True for a single lowercase word such as "grapple".
static func is_plain(id: String) -> bool:
	return _plain_pattern.search(id) != null
