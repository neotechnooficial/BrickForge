@tool
class_name BFMoveMode
extends Resource
## A way of moving that a character brings along, such as running on walls or rolling as a ball.
## Extend it and override the on_* methods. While a mode runs, the classic movement rests.
## Every character gets a private copy, so a mode may keep its own state.
##
## A mode ends by itself when the character is stunned, defeated, carried, seated or teleported to another activity.

@export var id: StringName
@export var display_name: String
## Ability tags the character has because of this mode. Obstacles, hints and the Solvability Checker know them.
@export var grants_tags: Array[StringName] = []
## The character may attack, block and dodge while it moves this way. Powers always work.
@export var can_fight: bool = false
## How the figure looks: "classic" runs and jumps, the others are the poses of that activity.
@export_enum("classic", "fly", "swim", "climb", "hang", "seated") var pose: String = "classic"


## Asked every frame while the character walks, jumps or falls. Return true to take over.
func can_start(_ctx: BFAbilityContext) -> bool:
	return false


func on_enter(_ctx: BFAbilityContext) -> void:
	pass


## Every physics frame. Set the velocity and call [code]ctx.character.move_and_slide()[/code].
## Return false to go back to the classic movement.
func on_move(_ctx: BFAbilityContext, _delta: float) -> bool:
	return false


## Always called at the end, whatever the reason.
func on_exit(_ctx: BFAbilityContext) -> void:
	pass


## Gravity of the current movement rules.
static func get_gravity() -> float:
	return (BF.service(&"movement") as BFMovementController).gravity


## Speeds up or slows down on the ground plane towards the direction the character wants, and turns it that way.
static func steer(character: BFCharacter, speed: float, acceleration: float, delta: float) -> void:
	var wanted: Vector3 = character.intent.move.limit_length() * speed * character.speed_factor
	var flat: Vector3 = Vector3(character.velocity.x, 0.0, character.velocity.z).move_toward(wanted, acceleration * delta)
	character.velocity.x = flat.x
	character.velocity.z = flat.z
	if wanted.length_squared() > 0.05:
		character.facing = BFCharacter.turn(character.facing, wanted, 10.0 * delta)
