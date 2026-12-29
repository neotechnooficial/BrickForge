# Assets inside a module

Put scenes, pictures, sounds and resources in the module folder and load them with `path()`.

```ini
; file: data/fast.tres
[gd_resource type="Resource" script_class="BFExtra" format=3]

[ext_resource type="Script" path="res://addons/brickforge/modules/core.progression/bf_extra.gd" id="1"]

[resource]
script = ExtResource("1")
id = &"me.double"
display_name = "Double Studs"
description = "Every stud counts twice."
effect = &"core.studs"
value = 2.0
```
```gdscript
# file: module.gd
@tool
extends BFModule


func _register(api: BFApi) -> void:
	for file: String in BFContent.list_files(path("data")):
		api.content.add(&"extras", load(file) as Resource)
```
Other kinds of files work the same way:

```gdscript
var picture: Texture2D = load(path("art/badge.png"))
var scene: PackedScene = load(path("art/statue.glb"))
var sound: AudioStream = load(path("sounds/bell.ogg"))
```
- Scripts of the same module: `preload("other_file.gd")` with a path relative to the script.
- Props: save them in the Prop Creator, copy the file into the module and add it with `api.content.add(&"props", …)`.
- Mention authors and licenses in the README of the module.
