# Editor extensions

**You make:** a new page in the editor, a rule for the level checker, a project check, and a new setting for enemies.  
**Files:** `module.json`, `module.gd`, `editor_ext.gd`.

**Try it when it is done:**
1. Switch the module on. *My Notes* is in the list of pages.
2. **Levels**: every *Enemies* object has the new setting *Is Elite*.
3. **Test & Export → Validate Project** warns about characters without a name.

## How it works
Add `"editor_entry": "editor_ext.gd"` to `module.json`. This script only runs in the editor.

```json
// file: module.json
{
  "id": "me.editor_extensions",
  "name": "Editor Extensions",
  "version": "1.0.0",
  "api_version": "^1.0",
  "entry": "module.gd",
  "editor_entry": "editor_ext.gd"
}
```
```gdscript
# file: editor_ext.gd
@tool
extends BFEditorExtension


func _register(_api: BFApi) -> void:
	# A page in the list on the left.
	add_page("My Notes", func() -> Control: return TextEdit.new())
	# A rule for the Solvability Checker.
	add_solver_rule(_describe_gong)
	# A line in Test & Export → Validate Project.
	add_project_check(_check_names)


## info says what an object needs and what it opens. See BFSolveInfo.
func _describe_gong(_solver: BFSolver, object: BFObjectData, info: BFSolveInfo) -> void:
	if object.type == &"me.gong":
		info.reach = 3.0


func _check_names() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	for id: StringName in BF.api.content.get_ids(&"characters"):
		if (BF.api.content.get_item(&"characters", id) as BFCharacterDef).display_name.is_empty():
			problems.append("The character '%s' has no name." % id)
	return problems
```
A new property for existing objects belongs into `module.gd`, because the game needs its default value too:

```gdscript
# file: module.gd
@tool
extends BFModule


func _register(api: BFApi) -> void:
	# Every enemy in the Level Editor gets this field.
	api.objects.add_property(&"BFEnemySpawn", &"is_elite", false)
	api.events.subscribe(&"character_damaged", _on_damaged)


func _on_damaged(event: BFEvent) -> void:
	var character: BFCharacter = event.data[&"character"]
	var hit: BFHit = event.data[&"hit"]
	if character.get_meta(&"is_elite", false):
		hit.amount = maxi(hit.amount - 1, 1)
```
- **Object list:** everything registered with `api.objects.register()` appears there, in the group you choose.
- **Inspectors:** exported properties get fields by their type. `@export_range`, `@export_enum`, `@export_file` and `@export_group` work.
