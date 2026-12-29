@tool
extends BFModule
## Adds the ability tag, the power and the Clock Gate.

const TAG: StringName = &"time_freeze"


func _register(api: BFApi) -> void:
	var tag: BFAbilityTag = BFAbilityTag.make(TAG, "Time Freeze", Color("7fe7ff"), "Stops enemies and machines for some seconds.")
	api.registry.register(&"ability_tags", TAG, tag)
	api.content.add(&"ability_tags", tag)
	api.registry.register(&"abilities", &"example.time_freeze.freeze", ExampleTimeFreezeAbility)
	api.objects.register(&"example.time_freeze.clock_gate", "Clock Gate", "Abilities", ExampleClockGate)
	api.events.declare(&"example.time_freeze.frozen", {&"character": TYPE_OBJECT, &"position": TYPE_VECTOR3, &"radius": TYPE_FLOAT, &"seconds": TYPE_FLOAT})
	# Everything in this group stands still. Frozen things join it for some seconds.
	api.time.set_group_scale(ExampleFreezeField.GROUP, 0.0)
