@tool
class_name BFSceneObject
extends BFLevelObject
## Places any Godot scene in a level, such as an imported glTF model.

@export_file("*.tscn", "*.glb", "*.gltf") var scene: String = ""
## Exact collision from all meshes.
@export var make_collision: bool = true


func _ready() -> void:
	var packed: PackedScene = load(scene) as PackedScene if not scene.is_empty() and ResourceLoader.exists(scene) else null
	if packed == null:
		BFLog.warn(&"objects", "'%s' has no scene." % object_name)
		return
	var node: Node = packed.instantiate()
	add_child(node)
	if make_collision:
		for child: Node in node.find_children("*", "MeshInstance3D", true, false):
			(child as MeshInstance3D).create_trimesh_collision()
