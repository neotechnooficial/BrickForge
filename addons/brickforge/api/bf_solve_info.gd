@tool
class_name BFSolveInfo
extends RefCounted
## What the Solvability Checker knows about one placed object.
## Most of it is filled in automatically. Override [method BFLevelObject.describe_for_solver] for special behavior.

var name: StringName
var node: BFLevelObject
var place: Transform3D

## Who can use the object. Null means nobody uses it.
var required: BFTagRequirement
## Distance from which it can be used, on the ground.
var reach: float = 1.7
## How far above and below the character it can be used.
var reach_up: float = 3.0
var reach_down: float = 3.0
## Used from any distance in sight, like a target.
var is_remote: bool = false

## Names of objects that open or appear when this one is used.
var opens: Array[StringName] = []
var reveals: Array[StringName] = []
## Logic events that this object sends when it is used.
var events: Array[StringName] = [&"activated"]
## True when using the object removes its collision.
var disappears: bool = false
## Collision after opening, relative to where it was. Zero removes it when it is a door.
var move_offset: Vector3 = Vector3.ZERO
## The object moves without help.
var moves_always: bool = false

## Ways across: [from, to, who can go (BFTagRequirement or null), works both ways], in world space.
var ways: Array[Array] = []
## Areas nobody may enter: [Transform3D, Vector3 size, tag that makes it safe].
var danger: Array[Array] = []
## Water surfaces that can be crossed: [Transform3D, Vector3 size].
var water: Array[Array] = []

## Half the width of its collision.
var extent: float = 0.0
var studs: int = 0
## Collectible type and key, when this can be collected.
var collectible: StringName = &""
var key: String = ""
## Must be used first, for example a key for a lock.
var needs_objects: Array[StringName] = []
## Nothing else happens before this is reached.
var is_goal: bool = false


func add_way(from: Vector3, to: Vector3, who: BFTagRequirement = null, both_ways: bool = false) -> void:
	ways.append([from, to, who, both_ways])


static func tag(name_of_tag: StringName) -> BFTagRequirement:
	return BFTagRequirement.all([name_of_tag] as Array[StringName]) if not name_of_tag.is_empty() else BFTagRequirement.new()
