extends Node
## Step 2 of tools/fresh_project_test.sh: runs in the empty project and uses the tools of the Module Manager.

const NAMES: Dictionary[StringName, Array] = {
	&"core.minikit": ["Blueprint", "Blueprints"], &"core.gold_brick": ["Sun Stone", "Sun Stones"], &"core.red_brick": ["Trick Card", "Trick Cards"],
	&"core.token": ["Hero Badge", "Hero Badges"], &"core.peril": ["Lost Friend", "Lost Friends"],
}


func _ready() -> void:
	BF.api = (BFKernel as BFKernelService).api
	var incoming: String = OS.get_cmdline_user_args()[0]
	var packages: BFModulePackages = BFModulePackages.new()
	var enabled: Array[StringName] = []
	for file: String in DirAccess.get_files_at(incoming):
		if file.ends_with(".zip"):
			var package: BFModulePackages.Package = packages.inspect_zip(incoming.path_join(file))
			_report(file, packages.install(package))
			enabled.append(package.manifest.id)
	_report("wizard", BFModuleWizard.create("me", "Lucky Day", PackedStringArray(["widget", "editor"])))
	enabled.append(&"me.lucky_day")
	var prop: BFPropPackage = BFPropPackage.open(incoming.path_join("lamp_post.bfprop"))
	_report("prop", prop.error if not prop.error.is_empty() else ("" if not prop.install("res://game/props").is_empty() else "not saved"))
	for id: StringName in NAMES:
		var type: BFCollectibleType = (BF.api.content.get_item(&"collectible_types", id) as BFCollectibleType).duplicate() as BFCollectibleType
		type.display_name = NAMES[id][0]
		type.plural_name = NAMES[id][1]
		_report("rename", _save(type, "res://game/collectibles/%s.tres" % String(id).replace(".", "_")))
	var config: BFGameConfig = BFGameConfig.new()
	config.game_name = "A Fresh Project"
	config.enabled_modules = enabled
	_report("config", _save(config, BFGameConfig.DEFAULT_PATH))
	get_tree().quit()


func _save(resource: Resource, path: String) -> String:
	return "" if BFEditorUI.save_resource(resource, path) == OK else "not saved"


func _report(what: String, error: String) -> void:
	print("# %s %s" % [what, "ok" if error.is_empty() else "ERROR " + error])
