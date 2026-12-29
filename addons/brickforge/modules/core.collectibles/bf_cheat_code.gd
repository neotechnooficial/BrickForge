@tool
class_name BFCheatCode
extends Resource
## A code for the code screen.

## Letters and digits. Upper and lower case are the same.
@export var code: String = "BRICKS"
## What it unlocks: characters, vehicles, extras, levels or nothing.
@export_enum("nothing", "characters", "vehicles", "extras", "levels") var unlocks: String = "nothing"
@export var id: StringName = &""
## Studs as a present.
@export var studs: int = 0
@export var message: String = "It works!"
