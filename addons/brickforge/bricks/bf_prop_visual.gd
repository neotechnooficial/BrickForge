@tool
class_name BFPropVisual
extends Node3D
## Shows a [BFPropData]: merged bricks, moving groups and lights.

var prop: BFPropData
## One node per group. Bricks hang below it.
var group_nodes: Array[Node3D] = []

## 0 is closed, 1 is moved.
var _progress: PackedFloat32Array = PackedFloat32Array()
var _goal: PackedFloat32Array = PackedFloat32Array()
var _clock: float = 0.0
## [light, node, glow material or null]
var _lamps: Array[Array] = []
var _next_emit: PackedFloat32Array = PackedFloat32Array()
## Set by the action "lights off".
var are_lights_on: bool = true

## Merged meshes are shared between copies of the same prop.
static var _baked: Dictionary[BFPropData, Array] = {}


static func create(prop_data: BFPropData) -> BFPropVisual:
	var result: BFPropVisual = BFPropVisual.new()
	result.prop = prop_data
	result._build()
	return result


static func forget(prop_data: BFPropData) -> void:
	_baked.erase(prop_data)


func _build() -> void:
	if not _baked.has(prop):
		var list: Array = []
		for group: int in prop.groups.size() + 1:
			var indices: PackedInt32Array = prop.bricks.get_group_indices(group)
			list.append([] if indices.is_empty() else BFBrickBaker.bake(prop.bricks, indices))
		_baked[prop] = list
	for group: int in prop.groups.size() + 1:
		var holder: Node3D = self
		var offset: Vector3 = Vector3.ZERO
		if group > 0:
			holder = Node3D.new()
			offset = prop.groups[group - 1].pivot
			holder.position = offset
			add_child(holder)
			group_nodes.append(holder)
			_progress.append(0.0)
			_goal.append(1.0 if prop.groups[group - 1].starts_active else 0.0)
		for pair: Array in _baked[prop][group]:
			for far: int in 2:
				if pair[far] == null:
					continue
				var node: MeshInstance3D = MeshInstance3D.new()
				node.mesh = pair[far]
				node.position = -offset
				if pair[1] == null:
					# Paint is visible at every distance.
					node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					node.set_meta(&"paint", true)
				elif far == 0:
					node.visibility_range_end = BFBrickBaker.FAR_DISTANCE
				else:
					node.visibility_range_begin = BFBrickBaker.FAR_DISTANCE
				holder.add_child(node)
	for light: BFPropLight in prop.lights:
		var lamp: OmniLight3D = OmniLight3D.new()
		lamp.position = light.position
		lamp.light_color = light.color
		lamp.light_energy = light.energy
		lamp.omni_range = light.radius
		lamp.distance_fade_enabled = true
		lamp.add_to_group(&"bf_prop_light")
		add_child(lamp)
		_lamps.append([light, lamp, _make_glow(light)])
	for emitter: BFPropEmitter in prop.emitters:
		_next_emit.append(randf() * emitter.every_seconds)


func _ready() -> void:
	set_process(not prop.groups.is_empty() or not prop.lights.is_empty() or not prop.emitters.is_empty())


## Moves a group to its other position. Spinning groups start or stop.
func move_group(group: StringName, active: bool) -> void:
	var index: int = prop.get_group(group)
	if index >= 0:
		_goal[index] = 1.0 if active else 0.0


func move_all(active: bool) -> void:
	_goal.fill(1.0 if active else 0.0)


func _process(delta: float) -> void:
	_clock += delta
	for index: int in group_nodes.size():
		var group: BFPropGroup = prop.groups[index]
		var node: Node3D = group_nodes[index]
		_progress[index] = move_toward(_progress[index], _goal[index], delta / group.seconds)
		var eased: float = smoothstep(0.0, 1.0, _progress[index])
		var axis: Vector3 = group.axis.normalized() if not group.axis.is_zero_approx() else Vector3.UP
		match group.motion:
			"turn":
				node.basis = Basis(axis, deg_to_rad(group.amount) * eased)
			"slide":
				node.position = group.pivot + axis * group.amount * eased
			"spin":
				node.rotate(axis, deg_to_rad(group.amount) * delta * eased)
			"bob":
				node.position = group.pivot + axis * group.amount * eased * sin(_clock * TAU / group.seconds)
	_update_lights()
	for index: int in prop.emitters.size():
		if _clock >= _next_emit[index]:
			_next_emit[index] = _clock + prop.emitters[index].every_seconds
			_emit(prop.emitters[index])


func _emit(emitter: BFPropEmitter) -> void:
	if not is_inside_tree() or Engine.is_editor_hint():
		return
	var place: Vector3 = global_transform * emitter.position
	match emitter.kind:
		"sound":
			BFAudio.get_default().play_at(emitter.sound, place)
		"smoke":
			BFVfx.get_default().sparkle(place, Color(0.6, 0.6, 0.62), 8)
		_:
			BFVfx.get_default().sparkle(place, emitter.color, 8)


## Bricks of the glow group get their own material that shines while the lamp is on.
func _make_glow(light: BFPropLight) -> StandardMaterial3D:
	var index: int = prop.get_group(light.glow_group)
	if index < 0:
		return null
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = light.color.darkened(0.55)
	material.emission = light.color
	material.roughness = 0.3
	for child: Node in group_nodes[index].get_children():
		if child is MeshInstance3D and not child.has_meta(&"paint"):
			(child as MeshInstance3D).material_override = material
	return material


func _update_lights() -> void:
	for lamp: Array in _lamps:
		var light: BFPropLight = lamp[0]
		var brightness: float = light.get_brightness(_clock) if are_lights_on else 0.0
		(lamp[1] as OmniLight3D).light_energy = light.energy * brightness
		(lamp[1] as OmniLight3D).visible = brightness > 0.0
		if lamp[2] != null:
			(lamp[2] as StandardMaterial3D).emission_enabled = brightness > 0.0
			(lamp[2] as StandardMaterial3D).emission_energy_multiplier = brightness * 1.6


func get_socket_transform(socket: StringName) -> Transform3D:
	return global_transform * (prop.sockets.get(socket, Transform3D.IDENTITY) as Transform3D)
