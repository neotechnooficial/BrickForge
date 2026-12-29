@tool
class_name BFMusicZone
extends BFLevelObject
## Changes the music while a player is inside.

@export var size: Vector3 = Vector3(10.0, 5.0, 10.0)
@export var music: StringName = &"castle"

var _is_inside: bool = false


func _physics_process(_delta: float) -> void:
	var inside: bool = false
	for player: BFPlayer in BF.api.players.get_players():
		if is_enabled and is_instance_valid(player.active_character):
			var local: Vector3 = global_transform.affine_inverse() * (player.active_character as Node3D).global_position
			inside = inside or (absf(local.x) <= size.x * 0.5 and absf(local.z) <= size.z * 0.5 and local.y >= -0.5 and local.y <= size.y)
	if inside == _is_inside:
		return
	_is_inside = inside
	if inside:
		BFAudio.get_default().music.override(self, music)
	else:
		BFAudio.get_default().music.release(self)
