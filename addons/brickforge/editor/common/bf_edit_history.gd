@tool
class_name BFEditHistory
extends RefCounted
## Undo and redo for BrickForge editors. Uses the history of the Godot editor when there is one.

signal changed

var manager: EditorUndoRedoManager
## Used in tests and outside the editor.
var local: UndoRedo = UndoRedo.new()
## Resource that is edited. The editor marks it as unsaved.
var context: Object


func _init(undo_manager: EditorUndoRedoManager = null) -> void:
	manager = undo_manager


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		local.free()


## Runs [param do_step] now and remembers how to undo it.
func commit(title: String, do_step: Callable, undo_step: Callable) -> void:
	if manager != null:
		manager.create_action(title, UndoRedo.MERGE_DISABLE, context)
		manager.add_do_method(self, &"_run", do_step)
		manager.add_undo_method(self, &"_run", undo_step)
		manager.commit_action()
	else:
		local.create_action(title)
		local.add_do_method(_run.bind(do_step))
		local.add_undo_method(_run.bind(undo_step))
		local.commit_action()


## Changes one property of an object.
func set_value(title: String, object: Object, property: StringName, value: Variant, after: Callable = Callable()) -> void:
	var before: Variant = object.get(property)
	commit(title, _apply.bind(object, property, value, after), _apply.bind(object, property, before, after))


func undo() -> void:
	if manager != null:
		manager.get_history_undo_redo(manager.get_object_history_id(context)).undo()
	else:
		local.undo()


func redo() -> void:
	if manager != null:
		manager.get_history_undo_redo(manager.get_object_history_id(context)).redo()
	else:
		local.redo()


func _apply(object: Object, property: StringName, value: Variant, after: Callable) -> void:
	object.set(property, value)
	if after.is_valid():
		after.call()


func _run(step: Callable) -> void:
	step.call()
	changed.emit()
