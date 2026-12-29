@tool
class_name BFGoldDoor
extends BFInteractable
## Opens when the player has enough gold bricks. Use "opens" or the event "activated" for what is behind it.

@export_range(1, 500) var gold_bricks: int = 5
## The door opens itself. Off only sends the event.
@export var size: Vector3 = Vector3(2.4, 2.88, 0.4)

var _body: Node3D
var _label: Label3D
var _is_open: bool = false


func _ready() -> void:
	_body = show_body(size, Color("f2b705"))
	_label = BFShape.label(str(gold_bricks), size.y + 0.5)
	add_child(_label)
	# Stays open once it was opened.
	if level != null and not Engine.is_editor_hint() and _get_flags().has(_get_flag()):
		_open.call_deferred()


func _get_flags() -> Dictionary:
	return (BF.service(&"progress") as BFProgress).data()["flags"]


func _get_flag() -> String:
	return "door:%s:%s" % [BFLevel.current.def.id if BFLevel.current != null else &"", object_name]


func is_affordable() -> bool:
	return (BF.service(&"progress") as BFProgress).get_gold_bricks() >= gold_bricks


func _on_begin(character: BFCharacter) -> void:
	character.stop_using()
	if is_affordable():
		_get_flags()[_get_flag()] = true
		BFAudio.get_default().play(&"build_done")
		_open(character)
		return
	var type: BFCollectibleType = BFCollectibleType.find(&"core.gold_brick")
	BFHud.show_message("%d / %d %s" % [(BF.service(&"progress") as BFProgress).get_gold_bricks(), gold_bricks, tr(type.plural_name)])
	BFAudio.get_default().play_at(&"denied", global_position)


func _open(character: BFCharacter = null) -> void:
	if _is_open:
		return
	_is_open = true
	is_enabled = false
	_label.queue_free()
	var tween: Tween = create_tween()
	tween.tween_property(self, ^"global_position:y", global_position.y - size.y - 0.1, 1.2)
	activate(character)
