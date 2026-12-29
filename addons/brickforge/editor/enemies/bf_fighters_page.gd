@tool
class_name BFFightersPage
extends TabContainer
## Holds the pages for enemies and bosses.

var undo_redo: EditorUndoRedoManager
var enemies: BFEnemyPage = BFEnemyPage.new()
var bosses: BFBossPage = BFBossPage.new()


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	for page: BFContentPage in [enemies, bosses] as Array[BFContentPage]:
		page.undo_redo = undo_redo
	enemies.name = "Enemies"
	bosses.name = "Bosses"
	add_child(enemies)
	add_child(bosses)
