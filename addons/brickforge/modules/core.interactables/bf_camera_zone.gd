@tool
class_name BFCameraZone
extends BFTrigger
## Changes the camera while a player is inside.

@export_enum("follow", "fixed", "rail") var camera: String = "follow"
## Follow: distance to the players. Fixed: camera position relative to this object.
@export var offset: Vector3 = Vector3(0.0, 6.0, 9.0)
## Points of the rail relative to this object.
@export var rail: PackedVector3Array = PackedVector3Array()


func _init() -> void:
	only_once = false


func entered(character: BFCharacter) -> void:
	super(character)
	var mode: BFCameraMode
	match camera:
		"fixed":
			var fixed: BFCameraFixed = BFCameraFixed.new()
			fixed.transform = Transform3D(Basis.IDENTITY, global_transform * offset)
			fixed.look_at_targets = true
			mode = fixed
		"rail":
			var line: BFCameraRail = BFCameraRail.new()
			line.curve = Curve3D.new()
			for point: Vector3 in rail:
				line.curve.add_point(global_transform * point)
			mode = line
		_:
			var follow: BFCameraFollow = BFCameraFollow.new()
			follow.offset = offset
			mode = follow
	BF.api.camera.push_mode(self, mode)


func send(event: StringName, data: Dictionary = {}) -> void:
	super(event, data)
	if event == &"exited":
		BF.api.camera.pop_mode(self)
