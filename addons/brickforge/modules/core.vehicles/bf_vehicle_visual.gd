@tool
class_name BFVehicleVisual
extends Node3D
## Model of a vehicle. Looks along +Z in its own space, like figures. Turns wheels, tilts in curves.

var def: BFVehicleDef
var prop: BFPropVisual
var creature: BFCreatureVisual
var scene: Node3D
## Leans in curves, seats hang below it.
var tilt: Node3D = Node3D.new()

## [node, group, kind, side]
var _parts: Array[Array] = []
var _stride: float = 0.0


static func create(vehicle: BFVehicleDef) -> BFVehicleVisual:
	var result: BFVehicleVisual = BFVehicleVisual.new()
	result.def = vehicle
	result._build()
	return result


func _build() -> void:
	add_child(tilt)
	if def.custom_scene != null:
		scene = def.custom_scene.instantiate() as Node3D
		if scene != null:
			tilt.add_child(scene)
			return
	if def.has_bricks():
		prop = BFPropVisual.create(def.model)
		tilt.add_child(prop)
		for index: int in prop.group_nodes.size():
			var group: BFPropGroup = def.model.groups[index]
			for kind: String in ["wheel", "propeller", "leg", "wing"] as Array[String]:
				if String(group.name).begins_with(kind):
					_parts.append([prop.group_nodes[index], group, kind, 1.0 if group.pivot.x > 0.0 else -1.0])
		return
	if def.type == &"core.mount":
		var animal: BFCharacterDef = BFCharacterDef.new()
		animal.height = 1.6
		creature = BFCreatureVisual.new()
		creature.build(animal, def.creature if def.creature != null else BFFigureAppearance.new())
		tilt.add_child(creature)
		return
	tilt.add_child(BFShape.brick(def.get_bounds().size, Color("8a93a0")))


## [param turning] and [param climbing] go from -1 to 1.
func animate(speed: float, turning: float, climbing: float, is_grounded: bool, delta: float) -> void:
	_stride += speed * delta
	for part: Array in _parts:
		var node: Node3D = part[0]
		var group: BFPropGroup = part[1]
		match part[2]:
			"wheel":
				var radius: float = maxf(group.pivot.y, 0.15)
				node.basis = Basis(Vector3.UP, turning * 0.45 if group.pivot.z > 0.3 else 0.0) * Basis(Vector3.RIGHT, _stride / radius)
			"propeller":
				var axis: Vector3 = group.axis.normalized() if not group.axis.is_zero_approx() else Vector3.BACK
				node.rotate(axis, delta * (8.0 + absf(speed) * 2.0))
			"leg":
				# Front legs and back legs on the other side move together.
				var phase: float = 0.0 if (float(part[3]) > 0.0) == (group.pivot.z >= -0.01) else PI
				node.basis = Basis(Vector3.RIGHT, sin(_stride * 1.4 + phase) * minf(absf(speed) / 4.0, 1.0) * 0.55)
			"wing":
				node.basis = Basis(Vector3.BACK, sin(_stride * 0.8 + 1.0) * 0.5 * float(part[3]))
	var lean: float = {&"core.air": 0.55, &"core.space": 0.65, &"core.water": 0.12, &"core.ground": -0.07}.get(def.type, 0.0)
	var goal: Basis = Basis.from_euler(Vector3(-climbing * 0.35 if def.can_fly() else 0.0, 0.0, -turning * lean))
	tilt.basis = tilt.basis.orthonormalized().slerp(goal, minf(6.0 * delta, 1.0))
	if creature != null:
		creature.animate(absf(speed), is_grounded, delta)


## Place of a seat or muzzle in world space.
func get_socket(socket: StringName) -> Transform3D:
	if scene != null:
		var node: Node3D = scene.find_child(String(socket), true, false) as Node3D
		if node != null:
			return node.global_transform
	if prop != null and def.model.sockets.has(socket):
		return prop.get_socket_transform(socket)
	if creature != null and String(socket).begins_with("seat"):
		return creature.saddle.global_transform
	var box: AABB = def.get_bounds()
	var place: Vector3 = Vector3(box.get_center().x, box.end.y - 0.2, box.get_center().z)
	if String(socket).begins_with("seat_"):
		place.z -= 0.7 * (String(socket).trim_prefix("seat_").to_int() - 1)
	elif socket != &"seat":
		place = Vector3(box.get_center().x, box.get_center().y, box.end.z)
	return tilt.global_transform * Transform3D(Basis.IDENTITY, place)
