extends GutTest
## Brick browser, and files that come from outside.

const ROOT: String = "user://test_assets/game"

var _page: BFAssetsPage


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	_page = BFAssetsPage.new()
	add_child_autofree(_page)
	_page.files = BFAssetFiles.new(ROOT)


func after_each() -> void:
	BFModulePackages._delete_tree("user://test_assets")


func test_parts_can_be_seen() -> void:
	_page.show_part("3001")
	assert_string_contains(_page._part_info.text, "Brick")
	assert_gt(_page._part_view.root.get_child_count(), 0)


func test_import_credit_and_search() -> void:
	DirAccess.make_dir_recursive_absolute("user://test_assets")
	var image: Image = Image.create_empty(8, 8, false, Image.FORMAT_RGB8)
	image.save_png("user://test_assets/My Cool Flag.png")
	_page.import_file("user://test_assets/My Cool Flag.png")
	assert_eq(_page.selected, ROOT + "/assets/pictures/my_cool_flag.png")
	_page.import_file("user://test_assets/My Cool Flag.png")
	assert_eq(_page.selected, ROOT + "/assets/pictures/my_cool_flag_2.png", "nothing is overwritten")
	_page.save_credit("Ada", "CC0")
	assert_string_contains(BFCredits.get_text(ROOT), "my_cool_flag_2.png: Ada, CC0")
	assert_eq(_page._list.item_count, 2)
	_page._search.text = "_2"
	_page.refresh()
	assert_eq(_page._list.item_count, 1)


func test_other_files_are_refused() -> void:
	var problems: PackedStringArray = PackedStringArray()
	assert_eq(_page.files.import_file("user://evil.gd", problems), "")
	assert_eq(_page.files.import_file("user://missing.png", problems), "")
	assert_eq(problems.size(), 2)
	assert_false(DirAccess.dir_exists_absolute(ROOT + "/assets"))


func test_users_are_found() -> void:
	DirAccess.make_dir_recursive_absolute(ROOT + "/levels")
	var file: FileAccess = FileAccess.open(ROOT + "/levels/a.tres", FileAccess.WRITE)
	file.store_string("path=\"res://game/assets/pictures/flag.png\"")
	file.close()
	assert_eq(_page.files.find_users("res://game/assets/pictures/flag.png").size(), 1)
	assert_eq(_page.files.find_users("res://game/assets/pictures/other.png").size(), 0)
