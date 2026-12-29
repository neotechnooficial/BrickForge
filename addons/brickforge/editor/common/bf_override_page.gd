@tool
class_name BFOverridePage
extends BFContentPage
## Page for content that also exists built in. Saving a built-in item makes a version for the project.


## Built-in content has no file. It is copied, so the original stays as it is.
func open_id(id: StringName) -> void:
	var stored: Resource = BF.api.content.get_item(category, id)
	open(stored.duplicate(true) if stored.resource_path.is_empty() else stored)


func save() -> bool:
	var id: StringName = StringName(str(item.get(&"id")))
	var is_override: bool = BF.api.content.has_item(category, id) and BF.api.content.get_item(category, id) != item
	if not super():
		return false
	if is_override:
		if BFEditorHost.instance != null:
			BFEditorHost.instance.refresh_content()
		else:
			BF.api.content.add(category, item)
		library.refresh()
	return true


## Without the file of the project the built-in version is back.
func delete(id: StringName) -> void:
	super(id)
	if BFEditorHost.instance != null:
		BFEditorHost.instance.refresh_content()
		library.refresh()
