@tool
class_name BFServices
extends RefCounted
## Replaceable services. The provider sets an interface script; replacements must extend it.

signal service_changed(id: StringName)

var _instances: Dictionary[StringName, Object] = {}
var _interfaces: Dictionary[StringName, Script] = {}


## Offers a new service with its default implementation.
func provide(id: StringName, instance: Object, interface: Script) -> Error:
	if _instances.has(id):
		BFLog.error(&"services", "Service '%s' already exists. Use replace()." % id)
		return ERR_ALREADY_EXISTS
	if not is_instance_of(instance, interface):
		BFLog.error(&"services", "Service '%s' does not extend its interface." % id)
		return ERR_INVALID_PARAMETER
	_interfaces[id] = interface
	_instances[id] = instance
	return OK


## Swaps the implementation. List the providing module in "depends" so it registers first.
func replace(id: StringName, instance: Object) -> Error:
	if not _instances.has(id):
		BFLog.error(&"services", "Cannot replace unknown service '%s'." % id)
		return ERR_DOES_NOT_EXIST
	if not is_instance_of(instance, _interfaces[id]):
		BFLog.error(&"services", "Replacement for '%s' does not extend its interface." % id)
		return ERR_INVALID_PARAMETER
	_instances[id] = instance
	service_changed.emit(id)
	return OK


func has(id: StringName) -> bool:
	return _instances.has(id)


## Returns the current implementation or null. Do not cache it: it can be replaced.
func get_service(id: StringName) -> Object:
	return _instances.get(id)


func get_ids() -> Array[StringName]:
	var ids: Array[StringName] = _instances.keys()
	return ids
