@tool
class_name BFMasterBuild
extends BFBuildPile
## Uses several objects nearby as material. They fly to the builder and become one big model.

## Objects of this level that are used up.
@export var consumes: Array[StringName] = []


func _on_begin(_character: BFCharacter) -> void:
	for source_name: StringName in consumes:
		var source: BFLevelObject = level.find_object(source_name) if level != null else null
		if source == null:
			continue
		BFVfx.get_default().brick_burst(source.global_position + Vector3.UP, [color, Color("f2cd37")], 8)
		var tween: Tween = source.create_tween()
		tween.tween_property(source, ^"global_position", global_position + Vector3.UP * 2.0, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.parallel().tween_property(source, ^"scale", Vector3.ONE * 0.05, 0.5)
		tween.tween_callback(source.queue_free)
	consumes.clear()
