@tool
class_name BFSimpleEffects
extends RefCounted
## The effects of the built-in extras.


class Studs:
	extends BFExtraEffect

	func start() -> void:
		(BF.service(&"economy") as BFEconomy).multipliers.append(roundi(extra.value))

	func stop() -> void:
		(BF.service(&"economy") as BFEconomy).multipliers.erase(roundi(extra.value))


class Magnet:
	extends BFExtraEffect

	func start() -> void:
		(BF.service(&"economy") as BFEconomy).magnet_radius += extra.value

	func stop() -> void:
		(BF.service(&"economy") as BFEconomy).magnet_radius -= extra.value


class Invincible:
	extends BFExtraEffect

	func tick(level: BFLevel, _delta: float) -> void:
		for member: BFCharacter in level.party:
			member.is_invincible = true

	func stop() -> void:
		if is_instance_valid(BFLevel.current):
			for member: BFCharacter in BFLevel.current.party:
				member.is_invincible = false


class Regenerate:
	extends BFExtraEffect
	var _wait: float = 0.0

	func tick(level: BFLevel, delta: float) -> void:
		_wait += delta
		if _wait < extra.value:
			return
		_wait = 0.0
		for member: BFCharacter in level.party:
			if member.is_alive() and member.health < member.get_max_health():
				member.heal(1)


class FastBuild:
	extends BFExtraEffect

	func start() -> void:
		BFBuildPile.build_speed_factor = extra.value

	func stop() -> void:
		BFBuildPile.build_speed_factor = 1.0


class Detector:
	extends BFExtraEffect
	var _wait: float = 0.0
	var _seen: BFLevel

	func tick(level: BFLevel, delta: float) -> void:
		_wait -= delta
		if level != _seen:
			_seen = level
			_wait = 0.0
		if _wait <= 0.0:
			_wait = 1.0
			BFDetector.update(level)

	func stop() -> void:
		BFDetector.clear()


## Changes how all figures of the party look.
class Look:
	extends BFExtraEffect
	var _done: Dictionary[BFCharacter, BFCharacterVisual] = {}

	func change(_visual: BFCharacterVisual) -> void:
		pass

	func tick(level: BFLevel, _delta: float) -> void:
		for member: BFCharacter in level.party:
			# Figures are built again after swaps and new outfits.
			if member.visual != null and (not is_instance_valid(_done.get(member)) or _done[member] != member.visual):
				_done[member] = member.visual
				change(member.visual)

	func stop() -> void:
		if is_instance_valid(BFLevel.current):
			for member: BFCharacter in BFLevel.current.party:
				member.rebuild()
		_done.clear()


class BigHeads:
	extends Look

	func change(visual: BFCharacterVisual) -> void:
		var head: Node3D = visual.get_socket(&"head")
		if head != null:
			head.scale = Vector3.ONE * extra.value


class Disguise:
	extends Look

	func change(visual: BFCharacterVisual) -> void:
		var head: Node3D = visual.get_socket(&"head")
		if head == null:
			return
		# Round glasses, a big nose and a moustache.
		var mask: Node3D = Node3D.new()
		for side: float in [-1.0, 1.0] as Array[float]:
			var ring: TorusMesh = TorusMesh.new()
			ring.inner_radius = 0.06
			ring.outer_radius = 0.085
			var glass: MeshInstance3D = BFShape.mesh(ring, Color("1b1b1b"), Vector3(side * 0.09, 0.2, 0.24))
			glass.rotation.x = PI * 0.5
			mask.add_child(glass)
			var hair: BoxMesh = BoxMesh.new()
			hair.size = Vector3(0.13, 0.05, 0.05)
			var moustache: MeshInstance3D = BFShape.mesh(hair, Color("3a2010"), Vector3(side * 0.06, 0.08, 0.26))
			moustache.rotation.z = side * -0.3
			mask.add_child(moustache)
		var ball: SphereMesh = SphereMesh.new()
		ball.radius = 0.05
		ball.height = 0.1
		mask.add_child(BFShape.mesh(ball, Color("f0b8a0"), Vector3(0.0, 0.15, 0.28)))
		head.add_child(mask)


class SillySounds:
	extends BFExtraEffect

	func start() -> void:
		BFAudio.get_default().silliness = extra.value

	func stop() -> void:
		BFAudio.get_default().silliness = 0.0


class Confetti:
	extends BFExtraEffect

	func start() -> void:
		BF.api.events.subscribe(&"object_destroyed", _burst)
		BF.api.events.subscribe(&"enemy_defeated", _burst)

	func stop() -> void:
		BF.api.events.unsubscribe(&"object_destroyed", _burst)
		BF.api.events.unsubscribe(&"enemy_defeated", _burst)

	func _burst(event: BFEvent) -> void:
		var place: Node3D = event.data.get(&"object", event.data.get(&"enemy")) as Node3D
		if place != null and place.is_inside_tree():
			BFVfx.get_default().brick_burst(place.global_position + Vector3.UP, [Color("ff4060"), Color("ffd23c"), Color("40c8e8"), Color("60d060"), Color("c06cff")], 18, 5.0)
