@tool
class_name BFPropGroup
extends Resource
## Bricks of a prop that move together, such as a door or a wheel.

@export var name: StringName = &"group"
## "turn" goes to an angle, "slide" moves along the axis, "spin" never stops, "bob" moves back and forth.
@export_enum("turn", "slide", "spin", "bob") var motion: String = "turn"
@export var pivot: Vector3
@export var axis: Vector3 = Vector3.UP
## Degrees for turn and spin (per second), meters for slide and bob.
@export var amount: float = 90.0
@export_range(0.05, 20.0) var seconds: float = 0.8
## Moves as soon as the prop appears.
@export var starts_active: bool = false
