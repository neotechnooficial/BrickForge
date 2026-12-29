@tool
class_name BF
extends RefCounted
## Short access to the running API: [code]BF.api[/code].
## Scripts use this instead of the BFKernel autoload, so they also compile while the addon is being installed.

const LAYER_WORLD: int = 1
const LAYER_CHARACTERS: int = 2
const LAYER_OBJECTS: int = 4
const LAYER_VEHICLES: int = 8

## Sizes in meters, from LDraw units (see ADR-0005).
const LDU: float = 0.02
const STUD: float = 0.4
const PLATE: float = 0.16
const BRICK: float = 0.48

## Null in the editor and before the kernel has booted.
static var api: BFApi


static func service(id: StringName) -> Object:
	return api.services.get_service(id) if api != null else null
