class_name BFPlaytestOverlay
extends CanvasLayer
## Shows names, areas and frame times while a level is tested.

var level: BFLevel

var _label: Label = Label.new()


func _init(for_level: BFLevel) -> void:
	level = for_level
	layer = 50


func _ready() -> void:
	_label.position = Vector2(12.0, 120.0)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 6)
	add_child(_label)
	for object: BFLevelObject in level.get_objects().values():
		var tag: Label3D = BFShape.label(String(object.object_name), 1.2)
		tag.pixel_size *= 0.6
		tag.no_depth_test = true
		object.add_child(tag)
		var size: Variant = object.get(&"size")
		if size is Vector3 and (object is BFTrigger or object is BFFearZone or object is BFMusicZone):
			var box: BoxMesh = BoxMesh.new()
			box.size = size
			object.add_child(BFShape.mesh(box, Color(0.3, 0.7, 1.0, 0.15), Vector3.UP * (size as Vector3).y * 0.5))


func _process(_delta: float) -> void:
	var lines: PackedStringArray = PackedStringArray(["%d FPS" % Engine.get_frames_per_second()])
	for target: Node3D in level.get_camera_targets():
		lines.append("%.1f  %.1f  %.1f" % [target.global_position.x, target.global_position.y, target.global_position.z])
	if BFSession.current != null:
		for key: StringName in BFSession.current.variables:
			lines.append("%s = %s" % [key, BFSession.current.variables[key]])
	_label.text = "\n".join(lines)
