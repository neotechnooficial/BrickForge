extends GutTest
## M7: rename a collectible, change a price and find mistakes in the editor.

const FOLDER: String = "user://test_economy"


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api


func after_each() -> void:
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER + "/" + file)


func test_rename_makes_a_project_version() -> void:
	var before: BFCollectibleType = BFCollectibleType.find(&"core.minikit")
	var page: BFEconomyPage = BFEconomyPage.new()
	add_child_autofree(page)
	page.types.folder = FOLDER
	page.types.open_id(&"core.minikit")
	page.types.change(page.types.item, &"plural_name", "Gears")
	assert_eq(before.plural_name, "Minikits", "the built-in type stays")
	assert_true(page.types.save())
	assert_eq(BFCollectibleType.find(&"core.minikit").plural_name, "Gears")
	assert_eq(BFBinding.fill("{collectibles[core.minikit].plural}"), "Gears")
	BF.api.content.add(&"collectible_types", before)


func test_prices_can_be_changed_and_undone() -> void:
	var page: BFEconomyPage = BFEconomyPage.new()
	add_child_autofree(page)
	var def: BFCharacterDef = BF.api.content.get_item(&"characters", &"robot") as BFCharacterDef
	var before: int = def.unlock.price
	page.change_rule(&"characters", &"robot", &"price", 7)
	assert_eq(def.unlock.price, 7)
	assert_eq(page.changed_items, [def] as Array[Resource])
	page.history.undo()
	assert_eq(def.unlock.price, before)


func test_report_finds_mistakes() -> void:
	var def: BFLevelDef = BFLevelDef.new()
	def.id = &"t_poor"
	def.display_name = "Poor"
	def.stud_target = 5000
	def.minikit_total = 3
	BF.api.content.add(&"levels", def)
	var text: String = "\n".join(BFEconomyReport.make().problems)
	assert_string_contains(text, "Poor: the stud target is 5,000, but only 0 studs are placed.")
	assert_string_contains(text, "Poor: 3 Minikits expected, 0 placed.")
	BF.api.content.remove(&"levels", &"t_poor")
