@tool
extends BFModule
## Split-screen for local co-op. Joining and leaving is part of the kernel (BFPlayers).


func _register(api: BFApi) -> void:
	var screen: BFSplitScreen = BFSplitScreen.new()
	screen.name = "SplitScreen"
	api.host.add_child(screen)
	api.services.provide(&"split_screen", screen, BFSplitScreen)
