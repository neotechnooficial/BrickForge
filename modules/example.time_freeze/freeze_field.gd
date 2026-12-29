class_name ExampleFreezeField
extends Node3D
## A bubble in which time stands still. It moves enemies and objects into a time group with the speed 0
## and gives them their old group back at the end.

const GROUP: StringName = &"example.time_freeze.frozen"

var source: BFCharacter
var radius: float = 7.0
var seconds: float = 5.0
var affects_bosses: bool = false
var color: Color = Color("7fe7ff")

## [node, time group it had before]
var _frozen: Array[Array] = []
var _bubble: MeshInstance3D


func start(point: Vector3) -> void:
	global_position = point
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	_bubble = BFShape.mesh(ball, Color(color, 0.16))
	_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bubble)
	_bubble.scale = Vector3.ONE * 0.1
	create_tween().tween_property(_bubble, ^"scale", Vector3.ONE * radius, 0.25)
	BFVfx.get_default().ring(point, color, radius, 0.5)
	for node: Node in get_tree().get_nodes_in_group(BFCharacter.GROUP):
		var character: BFCharacter = node
		if character.team != source.team and character.is_alive() and (affects_bosses or character.time_group != &"bosses"):
			_freeze(character)
	var level: BFLevelBase = get_parent() as BFLevelBase
	if level != null:
		for object: BFLevelObject in level.get_objects().values():
			# Any object with a "time_group" can be frozen: moving platforms, Clock Gates and objects of other modules.
			if &"time_group" in object:
				_freeze(object)


func _freeze(node: Node3D) -> void:
	var group: StringName = node.get(&"time_group")
	if group == GROUP or node.global_position.distance_to(global_position) > radius:
		return
	_frozen.append([node, group])
	node.set(&"time_group", GROUP)
	BFVfx.get_default().sparkle(node.global_position + Vector3.UP, color, 8)


func _physics_process(delta: float) -> void:
	seconds -= delta
	if seconds < 0.6 and _bubble != null:
		# Blinks before it ends.
		_bubble.visible = fmod(seconds, 0.2) > 0.1
	if seconds <= 0.0:
		queue_free()


func _exit_tree() -> void:
	for entry: Array in _frozen:
		if is_instance_valid(entry[0]) and (entry[0] as Node3D).get(&"time_group") == GROUP:
			(entry[0] as Node3D).set(&"time_group", entry[1])
	_frozen.clear()
