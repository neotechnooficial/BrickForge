extends Node
## Step 1 of tools/fresh_project_test.sh: packs the example modules and a prop, as a person would do it.


func _ready() -> void:
	BF.api = (BFKernel as BFKernelService).api
	var target: String = OS.get_cmdline_user_args()[0]
	for id: String in ["example.leveling", "example.time_freeze", "example.clockwork_boss"] as Array[String]:
		var error: String = BFModulePackages.export_zip("res://modules/" + id, target.path_join(id + ".zip"))
		print("# %s %s" % [id, "packed" if error.is_empty() else error])
	var lamp: BFPropData = BF.api.content.get_item(&"props", &"lamp_post") as BFPropData
	print("# prop %s" % error_string(BFPropPackage.export_prop(lamp, target.path_join("lamp_post.bfprop"))))
	get_tree().quit()
