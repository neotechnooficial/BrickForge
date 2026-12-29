@tool
class_name BFGrab
extends Node
## A character holds another one above the head and can throw it.

const STRUGGLE_SECONDS: float = 4.0
const THROW_DAMAGE: int = 4

var holder: BFCharacter
var victim: BFCharacter

var _held_for: float = 0.0
var _is_flying: bool = false
var _velocity: Vector3 = Vector3.ZERO
var _old_mode: BFCharacter.Mode


func _init() -> void:
	# Before the holder, who clears the pressed buttons.
	process_physics_priority = -50


static func start(by: BFCharacter, target: BFCharacter) -> BFGrab:
	var grab: BFGrab = BFGrab.new()
	grab.holder = by
	grab.victim = target
	grab._old_mode = BFCharacter.Mode.NORMAL
	target.stop_using()
	target.mode = BFCharacter.Mode.CARRIED
	target.intent.clear()
	by.carried = target
	by.stop_using()
	target.get_parent().add_child(grab)
	BFAudio.get_default().play_at(&"swing", by.global_position, 0.7)
	return grab


func _physics_process(delta: float) -> void:
	if not is_instance_valid(victim) or not victim.is_alive():
		_finish()
		return
	if _is_flying:
		_fly(delta)
		return
	if not is_instance_valid(holder) or not holder.is_alive() or holder.stun_time > 0.0:
		release()
		return
	_held_for += delta
	victim.global_position = holder.global_position + Vector3.UP * (holder.def.height + 0.05)
	victim.velocity = Vector3.ZERO
	if _held_for > STRUGGLE_SECONDS:
		release()
	elif _held_for > 0.15 and (holder.intent.is_pressed(&"attack") or holder.intent.is_pressed(&"special")):
		throw()


func throw() -> void:
	_is_flying = true
	holder.carried = null
	holder.play_action(&"throw", 0.35)
	_velocity = holder.get_context().get_aim() * Vector3(1.0, 0.0, 1.0)
	_velocity = _velocity.normalized() * 13.0 + Vector3.UP * 3.5
	victim.global_position = holder.global_position + holder.facing * 0.8 + Vector3.UP * holder.def.height * 0.6
	BFAudio.get_default().play_at(&"swing", holder.global_position)


func release() -> void:
	if is_instance_valid(victim):
		victim.mode = _old_mode
		victim.velocity = Vector3.UP * 3.0
	_finish()


func _fly(delta: float) -> void:
	_velocity.y -= 22.0 * delta
	var collision: KinematicCollision3D = victim.move_and_collide(_velocity * delta)
	var hit: BFHit = BFHit.make(holder if is_instance_valid(holder) else null, THROW_DAMAGE, [&"melee"] as Array[StringName])
	hit.is_heavy = true
	hit.knockback = _velocity * 0.5
	var stops: bool = collision != null or victim.global_position.y < -60.0
	for box: BFHurtbox in BFHurtbox.get_all(victim):
		if box.get_parent() != victim and box.can_be_hurt_by(hit.source) and box.distance_to(victim.global_position + Vector3.UP * 0.8) < 0.9:
			box.receive(hit)
			stops = true
	if stops:
		victim.mode = _old_mode
		victim.velocity = Vector3.ZERO
		BF.api.camera.shake(0.15)
		victim.take_hit(hit)
		_finish()


func _finish() -> void:
	if is_instance_valid(holder) and is_same(holder.carried, victim):
		holder.carried = null
	queue_free()


func _exit_tree() -> void:
	if is_instance_valid(holder):
		holder.carried = null
