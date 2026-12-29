@tool
class_name BFArenaChange
extends Resource
## Something that happens in the arena when a boss phase starts.

@export_enum("object action", "move boss", "look at object", "message", "music", "shake", "signal") var kind: String = "object action"
## Name of the level object.
@export var object: StringName = &""
## Action of the object, such as open, close, show, hide, spawn or destroy.
@export var action: StringName = &"open"
## Message, music id or name of the signal.
@export var text: String = ""
@export_range(0.0, 20.0, 0.1) var seconds: float = 2.0


func run(boss: BFBoss) -> void:
	var target: BFLevelObject = boss.level.find_object(object) if not object.is_empty() else null
	match kind:
		"object action":
			if target != null:
				target.run_action(action)
		"move boss":
			if target != null:
				BFVfx.get_default().sparkle(boss.character.global_position + Vector3.UP, Color.WHITE, 20)
				boss.character.global_position = target.global_position + Vector3.UP * 0.1
				boss.brain.home = target.global_position
				BFVfx.get_default().sparkle(boss.character.global_position + Vector3.UP, Color.WHITE, 20)
		"look at object":
			if target != null:
				var view: BFCameraFixed = BFCameraFixed.new()
				var place: Vector3 = target.global_position + Vector3.UP
				view.transform = BFCameraMode.look(place + (target.global_basis.z.normalized() + Vector3.UP * 0.5) * 8.0, place)
				BF.api.camera.push_mode(self, view)
				boss.get_tree().create_timer(seconds, false).timeout.connect(func() -> void: BF.api.camera.pop_mode(self))
		"message":
			BFHud.show_message(boss.tr(text), seconds)
		"music":
			BFAudio.get_default().play_music(StringName(text))
		"shake":
			BF.api.camera.shake(maxf(seconds, 0.3))
		"signal":
			BF.api.events.emit(&"logic_signal", {&"name": text, &"character": boss.character})
