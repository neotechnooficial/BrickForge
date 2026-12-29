@tool
class_name BFLevelObject
extends Node3D
## Base class of everything placed in a level.

## Logic events. [param event] is a name such as "activated"; [param data] depends on the event.
signal triggered(event: StringName, data: Dictionary)

var object_name: StringName
var level: BFLevelBase
var is_enabled: bool = true


## Names of events this object can send to the Logic Graph.
func get_logic_events() -> Array[StringName]:
	return []


## Names of actions the Logic Graph can run on this object.
func get_logic_actions() -> Array[StringName]:
	return [&"enable", &"disable", &"show", &"hide", &"remove"]


func run_action(action: StringName, _argument: Variant = null) -> void:
	match action:
		&"enable":
			set_enabled(true)
		&"disable":
			set_enabled(false)
		&"show":
			set_present(true)
		&"hide":
			set_present(false)
		&"remove":
			queue_free()
		_:
			BFLog.warn(&"objects", "'%s' has no action '%s'." % [object_name, action])


func set_enabled(enabled: bool) -> void:
	is_enabled = enabled


## Shows or hides the object together with its collision.
func set_present(present: bool) -> void:
	visible = present
	process_mode = Node.PROCESS_MODE_INHERIT if present else Node.PROCESS_MODE_DISABLED


func send(event: StringName, data: Dictionary = {}) -> void:
	triggered.emit(event, data)


## Tells the Solvability Checker how this object works. Common properties were already read.
func describe_for_solver(_info: BFSolveInfo) -> void:
	pass


## Called before a world removes this object because all players are far away. It is created again when they return.
func _on_unload() -> void:
	pass
