@tool
class_name BFSolver
extends RefCounted
## Checks whether a level can be finished, and which abilities every collectible needs.
##
## It walks over a grid of half-meter cells like a player would: running, jumping, pulling up on ledges, falling.
## Whatever it reaches is used, which opens doors and ways, until nothing new happens.
## It is careful but not perfect: tight gaps for thin characters and moving platforms are simplified.

const CELL: float = 0.4
const HEADROOM: float = 1.4
## Combinations of abilities that are tried.
const MAX_SEARCHES: int = 60

class Report:
	extends RefCounted
	var can_finish: bool = false
	## Everything the story cast collects.
	var story: Array[String] = []
	## Collectible name -> missing abilities, for Free Play.
	var needs: Dictionary[String, PackedStringArray] = {}
	## Not even the whole roster gets these.
	var unreachable: Array[String] = []
	## Objects the story cast never uses.
	var unused: Array[String] = []
	var studs_story: int = 0
	var studs_all: int = 0
	var warnings: Array[String] = []

## A box that stands in the level.
class Solid:
	extends RefCounted
	var owner: StringName
	var place: Transform3D
	var size: Vector3

class Party:
	extends RefCounted
	## Tags of every character.
	var members: Array[Array] = []
	var fears: Array[Array] = []
	var jump: float = 1.6
	var height: float = 1.9
	var speed: float = 5.5

	func can(required: BFTagRequirement) -> bool:
		if required == null:
			return true
		var fitting: int = 0
		for tags: Array[StringName] in members:
			fitting += int(required.matches(tags))
		return fitting >= maxi(required.buddy_count, 1)

	func has(tag: StringName) -> bool:
		return members.any(func(tags: Array[StringName]) -> bool: return tag in tags)

class Result:
	extends RefCounted
	var reached: Dictionary[Vector3i, float] = {}
	var used: Dictionary[StringName, bool] = {}
	var goal_reached: bool = false


var level: BFLevelData
var infos: Dictionary[StringName, BFSolveInfo] = {}
var start: Vector3 = Vector3.ZERO
## Rules of modules, called for every object.
var rules: Array[Callable] = []

## Cell -> intervals [bottom, top, owner index], sorted by bottom.
var _columns: Dictionary[Vector2i, Array] = {}
var _owners: Array[StringName] = []
var _root: Node3D


## [param parent] must be in the scene tree. The objects of the level are created below it for a moment.
func _init(level_data: BFLevelData, parent: Node) -> void:
	level = level_data
	_root = Node3D.new()
	_root.process_mode = Node.PROCESS_MODE_DISABLED
	parent.add_child(_root)
	_add_bricks(level.bricks)
	for object: BFObjectData in level.objects:
		_read_object(object)
	_root.queue_free()


func _read_object(object: BFObjectData) -> void:
	var node: BFLevelObject = BF.api.objects.instantiate(object)
	if node == null:
		return
	_root.add_child(node)
	var info: BFSolveInfo = BFSolveInfo.new()
	info.name = StringName(object.name)
	info.node = node
	info.place = object.transform
	if node is BFInteractable:
		info.required = (node as BFInteractable).required
		info.reach = (node as BFInteractable).radius
	for property: StringName in [&"opens", &"reveals"] as Array[StringName]:
		var names: Variant = node.get(property)
		if names is Array[StringName]:
			(info.get(property) as Array[StringName]).append_array(names as Array[StringName])
	node.describe_for_solver(info)
	for rule: Callable in rules:
		rule.call(self, object, info)
	infos[info.name] = info
	if node is BFLevelStart:
		start = object.transform.origin
	for solid: Solid in _find_solids(node, info):
		info.extent = maxf(info.extent, maxf(solid.size.x, solid.size.z) * 0.5)
		add_solid(solid)
	info.node = null


## Collision of an object, taken from its physics bodies.
func _find_solids(node: Node3D, info: BFSolveInfo) -> Array[Solid]:
	var result: Array[Solid] = []
	for child: Node in node.find_children("*", "CollisionShape3D", true, false):
		var shape: CollisionShape3D = child
		var body: CollisionObject3D = shape.get_parent() as CollisionObject3D
		if body == null or not body.collision_layer & (BF.LAYER_WORLD | BF.LAYER_OBJECTS):
			continue
		if shape.shape is BoxShape3D:
			var size: Vector3 = (shape.shape as BoxShape3D).size
			result.append(_make_solid(info.name, shape.global_transform * Transform3D(Basis.IDENTITY, Vector3.DOWN * size.y * 0.5), size))
		elif node is BFTerrain:
			_add_terrain(node as BFTerrain, info.name)
		elif shape.shape is ConcavePolygonShape3D:
			var prop: BFPropData = BFObjectVisuals.load_prop(str(node.get(&"prop"))) if &"prop" in node else null
			if prop != null:
				for index: int in prop.bricks.get_group_indices(0):
					var box: AABB = prop.bricks.get_brick_aabb(index)
					result.append(_make_solid(info.name, node.global_transform * Transform3D(Basis.IDENTITY, Vector3(box.get_center().x, box.position.y, box.get_center().z)), box.size))
			else:
				_add_triangles((shape.shape as ConcavePolygonShape3D).get_faces(), shape.global_transform, info.name)
	return result


static func _make_solid(owner: StringName, place: Transform3D, size: Vector3) -> Solid:
	var solid: Solid = Solid.new()
	solid.owner = owner
	solid.place = place
	solid.size = size
	return solid


func _get_owner(name: StringName) -> int:
	var index: int = _owners.find(name)
	if index < 0:
		index = _owners.size()
		_owners.append(name)
	return index


## Modules can add their own obstacles.
func add_solid(solid: Solid) -> void:
	var owner: int = _get_owner(solid.owner)
	_add_box(solid.place, solid.size, owner)


func _add_box(place: Transform3D, size: Vector3, owner: int) -> void:
	var half: AABB = AABB(Vector3(-size.x * 0.5, 0.0, -size.z * 0.5), size)
	var bounds: AABB = place * half
	var back: Transform3D = place.affine_inverse()
	var is_straight: bool = bounds.size.is_equal_approx(size) or bounds.size.is_equal_approx(Vector3(size.z, size.y, size.x))
	var first: Vector2i = _cell(bounds.position)
	var last: Vector2i = _cell(bounds.end)
	for x: int in range(first.x, last.x + 1):
		for z: int in range(first.y, last.y + 1):
			var center: Vector3 = Vector3((x + 0.5) * CELL, bounds.get_center().y, (z + 0.5) * CELL)
			if is_straight:
				if center.x < bounds.position.x or center.x > bounds.end.x or center.z < bounds.position.z or center.z > bounds.end.z:
					# Thin walls may lie between two cell centers.
					if minf(bounds.size.x, bounds.size.z) > CELL * 1.01:
						continue
			else:
				var local: Vector3 = back * center
				if absf(local.x) > size.x * 0.5 + 0.1 or absf(local.z) > size.z * 0.5 + 0.1:
					continue
			_add_interval(Vector2i(x, z), bounds.position.y, bounds.end.y, owner)


func _add_interval(cell: Vector2i, bottom: float, top: float, owner: int) -> void:
	if not _columns.has(cell):
		_columns[cell] = []
	var list: Array = _columns[cell]
	for entry: Array in list:
		# Stacked bricks become one.
		if entry[2] == owner and bottom <= float(entry[1]) + 0.02 and top >= float(entry[0]) - 0.02:
			entry[0] = minf(entry[0] as float, bottom)
			entry[1] = maxf(entry[1] as float, top)
			return
	list.append([bottom, top, owner])


func _add_bricks(bricks: BFBrickSet) -> void:
	var owner: int = _get_owner(&"")
	for index: int in bricks.size():
		var box: AABB = bricks.get_brick_aabb(index)
		_add_box(Transform3D(Basis.IDENTITY, Vector3(box.get_center().x, box.position.y, box.get_center().z)), box.size, owner)


func _add_terrain(terrain: BFTerrain, name: StringName) -> void:
	var owner: int = _get_owner(name)
	for row: int in terrain.rows:
		for column: int in terrain.columns:
			var top: float = terrain.get_height(column, row) * BF.PLATE
			var corner: Vector3 = Vector3((column + 0.5 - terrain.columns * 0.5) * terrain.cell, top - 1.0, (row + 0.5 - terrain.rows * 0.5) * terrain.cell)
			_add_box(terrain.global_transform * Transform3D(Basis.IDENTITY, corner), Vector3(terrain.cell, 1.0, terrain.cell), owner)


## Imported models: the highest point of every cell is ground.
func _add_triangles(faces: PackedVector3Array, place: Transform3D, name: StringName) -> void:
	var owner: int = _get_owner(name)
	for index: int in range(0, faces.size(), 3):
		var box: AABB = AABB(place * faces[index], Vector3.ZERO).expand(place * faces[index + 1]).expand(place * faces[index + 2])
		if box.size.x < 12.0 and box.size.z < 12.0:
			_add_box(Transform3D(Basis.IDENTITY, Vector3(box.get_center().x, box.position.y, box.get_center().z)), box.size.max(Vector3(0.05, 0.05, 0.05)), owner)


static func _cell(point: Vector3) -> Vector2i:
	return Vector2i(floori(point.x / CELL + 0.001), floori(point.z / CELL + 0.001))


# --- Parties -----------------------------------------------------------------------------------

static func make_party(ids: Array[StringName], extra: Array[StringName] = []) -> Party:
	var party: Party = Party.new()
	party.jump = 0.0
	party.height = 0.0
	party.speed = 0.0
	for id: StringName in ids:
		var definition: BFCharacterDef = BF.api.content.get_item(&"characters", id) as BFCharacterDef
		if definition == null:
			continue
		var tags: Array[StringName] = definition.get_all_tags()
		tags.append_array(extra)
		party.members.append(tags)
		party.fears.append(definition.fears)
		party.jump = maxf(party.jump, definition.jump_height)
		if definition.height <= 3.0:
			party.height = maxf(party.height, definition.height)
		party.speed = maxf(party.speed, definition.run_speed)
	if party.members.is_empty():
		var nobody: Array[StringName] = []
		party.members.append(nobody)
		party.fears.append(nobody)
		party.jump = 1.6
		party.height = 1.9
		party.speed = 5.5
	if party.has(&"high_jump"):
		party.jump = maxf(party.jump, 3.2)
	if party.has(&"double_jump"):
		party.jump += 1.3
	return party


# --- Search ------------------------------------------------------------------------------------

func solve(party: Party) -> Result:
	# Sections that start in a vehicle have its abilities from the beginning.
	var vehicle: BFVehicleDef = BF.api.content.get_item(&"vehicles", level.vehicle) as BFVehicleDef if not level.vehicle.is_empty() else null
	if vehicle != null:
		for tags: Array[StringName] in party.members:
			tags.append_array(BFVehicle.get_solver_tags(vehicle))
	var run: _Run = _Run.new(self, party)
	return run.execute()


## All abilities that any object of the level asks for.
func get_used_tags() -> Array[StringName]:
	var result: Array[StringName] = []
	for info: BFSolveInfo in infos.values():
		var lists: Array[BFTagRequirement] = [info.required]
		for way: Array in info.ways:
			lists.append(way[2] as BFTagRequirement)
		for required: BFTagRequirement in lists:
			if required != null:
				for tag: StringName in required.all_of + required.any_of:
					if tag not in result:
						result.append(tag)
		for zone: Array in info.danger:
			if not String(zone[2] as StringName).begins_with("fear:") and zone[2] not in result:
				result.append(zone[2] as StringName)
	for tag: StringName in [&"double_jump", &"high_jump", &"fly", &"glide"] as Array[StringName]:
		if tag not in result:
			result.append(tag)
	return result


func check(definition: BFLevelDef) -> Report:
	var report: Report = Report.new()
	var cast: Array[StringName] = level.cast if not level.cast.is_empty() else definition.story_cast
	var everyone: Array[StringName] = BFProgress.list_ids(&"characters")
	var story: Result = solve(make_party(cast))
	var all: Result = solve(make_party(everyone))
	report.can_finish = story.goal_reached or not infos.values().any(func(info: BFSolveInfo) -> bool: return info.is_goal)
	if start == Vector3.ZERO and not infos.values().any(func(info: BFSolveInfo) -> bool: return level.find(String(info.name)).type == &"core.start"):
		report.warnings.append("There is no Level Start. Characters appear at the origin.")
	if definition is not BFWorldDef and not infos.values().any(func(info: BFSolveInfo) -> bool: return info.is_goal) and level.logic.nodes.all(func(node: BFLogicNodeData) -> bool: return node.type != &"core.complete_level"):
		report.warnings.append("There is no Level End, and no logic node completes the level.")
	var open: Array[StringName] = []
	for info: BFSolveInfo in infos.values():
		var is_found: bool = story.used.has(info.name)
		if is_found:
			report.studs_story += info.studs
		if all.used.has(info.name):
			report.studs_all += info.studs
		if info.collectible.is_empty():
			if info.required != null and not is_found and info.studs == 0:
				report.unused.append(String(info.name))
			continue
		if is_found:
			report.story.append(String(info.name))
		else:
			open.append(info.name)
			if not all.used.has(info.name):
				report.unreachable.append(String(info.name))
	_find_needs(report, cast, open)
	_check_names(report)
	return report


## Tries one more ability, then two, until the collectible is reached.
func _find_needs(report: Report, cast: Array[StringName], open: Array[StringName]) -> void:
	var tags: Array[StringName] = get_used_tags()
	# With every ability at once: whatever stays out of reach needs no further search.
	var best: Result = solve(make_party(cast, tags))
	open = open.filter(func(name: StringName) -> bool: return best.used.has(name))
	var sets: Array[Array] = []
	for tag: StringName in tags:
		sets.append([tag])
	for first: int in tags.size():
		for second: int in range(first + 1, tags.size()):
			sets.append([tags[first], tags[second]])
	for extra: Array in sets.slice(0, MAX_SEARCHES):
		if open.is_empty():
			return
		var typed: Array[StringName] = []
		typed.assign(extra)
		var result: Result = solve(make_party(cast, typed))
		for name: StringName in open.duplicate():
			if result.used.has(name):
				report.needs[String(name)] = PackedStringArray(typed)
				open.erase(name)
	for name: StringName in open:
		report.needs[String(name)] = PackedStringArray(["more than two abilities"])


## Names that point to nothing, and settings an object does not have.
func _check_names(report: Report) -> void:
	for object: BFObjectData in level.objects:
		var type: BFObjectType = BF.api.objects.get_type(object.type)
		if type == null:
			report.warnings.append("'%s' has the unknown type '%s'. Is its module switched on?" % [object.name, object.type])
			continue
		var known: Array[StringName] = []
		for property: Dictionary in type.get_properties():
			known.append(StringName(str(property["name"])))
		for entry: Array in BF.api.objects.get_extra_properties(type.source):
			known.append(entry[0] as StringName)
		for property: StringName in object.properties:
			if property not in known:
				report.warnings.append("'%s' has a setting '%s' that does nothing." % [object.name, property])
	for info: BFSolveInfo in infos.values():
		for target: StringName in info.opens + info.reveals + info.needs_objects:
			if not infos.has(target):
				report.warnings.append("'%s' points to '%s', which does not exist." % [info.name, target])
	for node: BFLogicNodeData in level.logic.nodes:
		var target: StringName = StringName(str(node.properties.get(&"object", "")))
		if not target.is_empty() and not infos.has(target):
			report.warnings.append("A logic node points to '%s', which does not exist." % target)


## One search with one party.
class _Run:
	extends RefCounted
	var solver: BFSolver
	var party: Party
	var result: Result = Result.new()
	## Objects whose collision is gone, and offsets of objects that moved.
	var removed: Dictionary[int, bool] = {}
	var hidden: Dictionary[StringName, bool] = {}
	var frontier: Array[Vector3i] = []
	## Reached cells next to something that changed.
	var woken: Dictionary[Vector3i, bool] = {}
	var climb: float
	var gap: float
	var extra_columns: Dictionary[Vector2i, Array] = {}
	var logic_inputs: Dictionary[Vector2i, bool] = {}
	var item_kinds: Dictionary[StringName, bool] = {}
	var active_ways: Array[Array] = []
	var danger: Array[Array] = []
	## Flying was looked at since the last change.
	var sky_done: bool = false
	## Cleared whenever something opens, breaks or appears.
	## Goals of objects that the logic graph moves.
	var moves: Dictionary[StringName, Vector3] = {}
	var floor_cache: Dictionary[Vector2i, PackedFloat32Array] = {}

	func _init(for_solver: BFSolver, with_party: Party) -> void:
		solver = for_solver
		party = with_party
		climb = party.jump + party.height + 0.25
		var air: float = 2.0 * sqrt(2.0 * party.jump / 24.0)
		gap = party.speed * air * 0.92
		if party.has(&"glide"):
			gap += 8.0
		if party.has(&"fly"):
			climb = maxf(climb, 8.0)

	func execute() -> Result:
		for info: BFSolveInfo in solver.infos.values():
			for target: StringName in info.reveals:
				hidden[target] = true
		for info: BFSolveInfo in solver.infos.values():
			if info.moves_always and info.move_offset != Vector3.ZERO:
				_move_solids(info, false)
			for zone: Array in info.danger:
				if not _is_safe(zone[2] as StringName):
					danger.append([zone[0], zone[1], info.name])
			for lake: Array in info.water:
				_add_water(lake[0] as Transform3D, lake[1] as Vector3)
			for way: Array in info.ways:
				if info.required == null and party.can(way[2] as BFTagRequirement):
					active_ways.append(way)
		_run_logic_starts()
		floor_cache.clear()
		_drop_in(solver.start)
		var again: bool = true
		while again:
			_flood()
			again = _use_objects()
			again = _use_ways() or again
			if result.goal_reached and not again:
				break
		return result

	func _is_safe(tag: StringName) -> bool:
		if not String(tag).begins_with("fear:"):
			return party.has(tag)
		var fear: StringName = StringName(String(tag).trim_prefix("fear:"))
		for index: int in party.members.size():
			if fear not in party.fears[index] or &"fearless" in party.members[index]:
				return true
		return false

	func _get_intervals(cell: Vector2i) -> Array:
		var list: Array = solver._columns.get(cell, [])
		return list + (extra_columns[cell] as Array) if extra_columns.has(cell) else list

	func _is_there(owner: int) -> bool:
		return not removed.has(owner) and not hidden.has(solver._owners[owner])

	## Heights on which a character can stand in a cell.
	func _get_floors(cell: Vector2i) -> PackedFloat32Array:
		if not floor_cache.has(cell):
			floor_cache[cell] = _find_floors(cell)
		return floor_cache[cell]

	func _find_floors(cell: Vector2i) -> PackedFloat32Array:
		var floors: PackedFloat32Array = PackedFloat32Array()
		var list: Array = _get_intervals(cell)
		for entry: Array in list:
			if not _is_there(entry[2] as int):
				continue
			var top: float = entry[1]
			if top > solver.level.kill_height and _is_clear(list, top + 0.05, top + HEADROOM):
				floors.append(top)
		return floors

	func _is_clear(list: Array, from: float, to: float) -> bool:
		for entry: Array in list:
			if float(entry[0]) < to and float(entry[1]) > from and _is_there(entry[2] as int):
				return false
		return true

	func _is_dangerous(cell: Vector2i, height: float) -> bool:
		var point: Vector3 = Vector3((cell.x + 0.5) * CELL, height + 0.1, (cell.y + 0.5) * CELL)
		for zone: Array in danger:
			if zone.size() == 3 and removed.has(solver._owners.find(zone[2])) or result.used.has(zone[2] as StringName):
				continue
			var local: Vector3 = (zone[0] as Transform3D).affine_inverse() * point
			var size: Vector3 = zone[1]
			if absf(local.x) < size.x * 0.5 and absf(local.z) < size.z * 0.5 and local.y > -0.5 and local.y < size.y:
				return true
		return false

	func _visit(cell: Vector2i, height: float) -> void:
		var key: Vector3i = Vector3i(cell.x, roundi(height * 10.0), cell.y)
		if not result.reached.has(key) and not _is_dangerous(cell, height):
			result.reached[key] = height
			frontier.append(key)

	## Lands on the first floor below a point.
	func _drop_in(point: Vector3) -> void:
		var cell: Vector2i = BFSolver._cell(point)
		var best: float = -INF
		for height: float in _get_floors(cell):
			if height <= point.y + 0.6:
				best = maxf(best, height)
		if best > -INF:
			_visit(cell, best)

	func _flood() -> void:
		frontier.append_array(woken.keys())
		woken.clear()
		while not frontier.is_empty():
			var here: Vector3i = frontier.pop_back()
			var height: float = result.reached[here]
			var cell: Vector2i = Vector2i(here.x, here.z)
			var own: Array = _get_intervals(cell)
			for step: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)] as Array[Vector2i]:
				var next: Vector2i = cell + step
				var has_floor: bool = false
				var list: Array = _get_intervals(next)
				for floor_height: float in _get_floors(next):
					if floor_height > height + climb:
						continue
					if not _is_clear(list, floor_height + 0.05, maxf(height, floor_height) + HEADROOM):
						continue
					if floor_height > height + 0.5 and not _is_clear(own, height + 0.1, floor_height + HEADROOM):
						continue
					if absf(floor_height - height) < 0.6:
						has_floor = true
					_visit(next, floor_height)
				if not has_floor:
					_jump(cell, step, height)
			if not sky_done and party.has(&"fly") and _is_open(own, height):
				_fly_everywhere()

	func _is_open(list: Array, height: float) -> bool:
		return _is_clear(list, height + 0.05, 1000.0)

	## Whoever flies under the open sky can land on everything that lies under the open sky.
	func _fly_everywhere() -> void:
		sky_done = true
		for columns: Dictionary in [solver._columns, extra_columns] as Array[Dictionary]:
			for cell: Vector2i in columns:
				var floors: PackedFloat32Array = _get_floors(cell)
				for height: float in floors:
					if _is_open(_get_intervals(cell), height):
						_visit(cell, height)

	## Jumps over a gap in one direction.
	func _jump(cell: Vector2i, step: Vector2i, height: float) -> void:
		var limit: int = int(gap / CELL)
		for distance: int in range(2, limit + 1):
			for side: int in [-1, 0, 1] as Array[int]:
				var spread: int = side * (distance / 3)
				var next: Vector2i = cell + step * distance + Vector2i(step.y, step.x) * spread
				var list: Array = _get_intervals(next)
				if list.is_empty():
					continue
				for floor_height: float in _get_floors(next):
					# Higher goals leave less distance.
					var rise: float = maxf(floor_height - height, 0.0)
					if rise < climb and distance * CELL <= gap * (1.0 - 0.45 * rise / climb) and _is_clear(list, floor_height + 0.05, maxf(height, floor_height) + HEADROOM):
						_visit(next, floor_height)
			if not _is_clear(_get_intervals(cell + step * distance), height + 0.3, height + party.jump + HEADROOM):
				return

	func _add_water(place: Transform3D, size: Vector3) -> void:
		solver_extra(place, size, solver._get_owner(&"@water"))

	func solver_extra(place: Transform3D, size: Vector3, owner: int) -> void:
		var bounds: AABB = place * AABB(Vector3(-size.x * 0.5, 0.0, -size.z * 0.5), size)
		var first: Vector2i = BFSolver._cell(bounds.position)
		var last: Vector2i = BFSolver._cell(bounds.end)
		for x: int in range(first.x, last.x + 1):
			for z: int in range(first.y, last.y + 1):
				var cell: Vector2i = Vector2i(x, z)
				if not extra_columns.has(cell):
					extra_columns[cell] = []
				extra_columns[cell].append([bounds.position.y, bounds.end.y, owner])

	func _get_move(info: BFSolveInfo) -> Vector3:
		return moves.get(info.name, info.move_offset)

	## Doors go away, bridges and lifts appear at their other place.
	func _move_solids(info: BFSolveInfo, removes: bool) -> void:
		var owner: int = solver._owners.find(info.name)
		if owner < 0:
			return
		var moved: int = solver._get_owner(StringName(String(info.name) + "@moved"))
		var shift: Vector2i = Vector2i(roundi(_get_move(info).x / CELL), roundi(_get_move(info).z / CELL))
		for cell: Vector2i in solver._columns:
			for entry: Array in solver._columns[cell]:
				if entry[2] == owner:
					var target: Vector2i = cell + shift
					if not extra_columns.has(target):
						extra_columns[target] = []
					extra_columns[target].append([float(entry[0]) + _get_move(info).y, float(entry[1]) + _get_move(info).y, moved])
					if not removes and shift == Vector2i.ZERO:
						# A lift: standing on it leads to the upper end.
						var center: Vector3 = Vector3((cell.x + 0.5) * CELL, float(entry[1]), (cell.y + 0.5) * CELL)
						active_ways.append([center, center + _get_move(info), null, true])
		if not removes and shift != Vector2i.ZERO:
			var from: Vector3 = info.place.origin
			var top: float = 0.6
			active_ways.append([from + Vector3.UP * top, from + _get_move(info) + Vector3.UP * top, null, true])
		if removes:
			removed[owner] = true

	func _is_near(info: BFSolveInfo) -> bool:
		var center: Vector3 = info.place.origin
		var cell: Vector2i = BFSolver._cell(center)
		var radius: int = ceili((info.reach + 0.35) / CELL)
		if radius > 12:
			for key: Vector3i in result.reached:
				if Vector2(key.x - cell.x, key.z - cell.y).length() <= radius and _fits_height(info, result.reached[key]):
					return true
			return false
		for x: int in range(-radius, radius + 1):
			for z: int in range(-radius, radius + 1):
				if x * x + z * z > radius * radius:
					continue
				for height: float in _get_floors(cell + Vector2i(x, z)):
					if _fits_height(info, height) and result.reached.has(Vector3i(cell.x + x, roundi(height * 10.0), cell.y + z)):
						return true
		return false

	func _fits_height(info: BFSolveInfo, height: float) -> bool:
		var offset: float = info.place.origin.y - height
		return offset <= info.reach_up and offset >= -info.reach_down

	func _use_objects() -> bool:
		var changed: bool = false
		for info: BFSolveInfo in solver.infos.values():
			if info.required == null or result.used.has(info.name) or hidden.has(info.name):
				continue
			if not party.can(info.required) or not _has_items(info) or not _is_near(info):
				continue
			changed = true
			_use(info)
		return changed

	func _has_items(info: BFSolveInfo) -> bool:
		if info.has_meta(&"needs_kind") and not item_kinds.has(info.get_meta(&"needs_kind") as StringName):
			return false
		return info.needs_objects.all(func(name: StringName) -> bool: return result.used.has(name))

	func _use(info: BFSolveInfo) -> void:
		result.used[info.name] = true
		if info.is_goal:
			result.goal_reached = true
		if info.has_meta(&"item_kind"):
			item_kinds[info.get_meta(&"item_kind") as StringName] = true
		if info.has_meta(&"exit"):
			var other: BFSolveInfo = solver.infos.get(info.get_meta(&"exit") as StringName)
			if other != null:
				active_ways.append([info.place.origin, other.place.origin, info.required, false])
		if info.has_meta(&"gives_tags"):
			_change_outfit(info)
		for way: Array in info.ways:
			if party.can(way[2] as BFTagRequirement):
				_drop_in(way[1] as Vector3)
				if way[3]:
					active_ways.append(way)
		if info.disappears:
			_remove(info.name)
		for target: StringName in info.reveals:
			hidden.erase(target)
			_wake(target)
		for target: StringName in info.opens:
			_open(target)
		for event: StringName in info.events:
			_run_logic(info.name, event)

	func _change_outfit(info: BFSolveInfo) -> void:
		var extra: Array[StringName] = []
		extra.assign(info.get_meta(&"gives_tags") as Array)
		for tags: Array[StringName] in party.members:
			tags.append_array(extra)
		if party.has(&"double_jump"):
			climb = maxf(climb, 5.0)

	## Cells around something that changed must be looked at again.
	func _wake(name: StringName) -> void:
		floor_cache.clear()
		sky_done = false
		var info: BFSolveInfo = solver.infos.get(name)
		if info == null:
			return
		var reach: float = 3.0 + gap
		var places: Array[Vector2] = [Vector2(info.place.origin.x, info.place.origin.z)]
		if _get_move(info) != Vector3.ZERO:
			var goal: Vector3 = info.place.origin + _get_move(info)
			places.append(Vector2(goal.x, goal.z))
		var owner_cells: float = info.extent
		for key: Vector3i in result.reached:
			if woken.has(key):
				continue
			var point: Vector2 = Vector2(key.x, key.z) * CELL
			if places.any(func(place: Vector2) -> bool: return point.distance_squared_to(place) < (reach + owner_cells) * (reach + owner_cells)):
				woken[key] = true

	func _remove(name: StringName) -> void:
		var owner: int = solver._owners.find(name)
		if owner >= 0 and not removed.has(owner):
			removed[owner] = true
			_wake(name)

	func _open(name: StringName) -> void:
		var info: BFSolveInfo = solver.infos.get(name)
		if info == null:
			return
		if _get_move(info) != Vector3.ZERO and not info.moves_always:
			_move_solids(info, true)
			_wake(name)
		hidden.erase(name)

	func _use_ways() -> bool:
		var changed: bool = false
		for way: Array in active_ways:
			var from: Vector3 = way[0]
			var to: Vector3 = way[1]
			if way.size() == 4 and _touches(from):
				way = way + [true]
				var before: int = result.reached.size()
				_drop_in(to)
				changed = changed or result.reached.size() > before
			if way[3] and _touches(to):
				var before: int = result.reached.size()
				_drop_in(from)
				changed = changed or result.reached.size() > before
		return changed

	func _touches(point: Vector3) -> bool:
		var cell: Vector2i = BFSolver._cell(point)
		for x: int in range(-3, 4):
			for z: int in range(-3, 4):
				for height: float in _get_floors(cell + Vector2i(x, z)):
					if absf(height - point.y) < 2.8 and result.reached.has(Vector3i(cell.x + x, roundi(height * 10.0), cell.y + z)):
						return true
		return false

	func _run_logic_starts() -> void:
		for node: BFLogicNodeData in solver.level.logic.nodes:
			if node.type in [&"core.level_start", &"core.timer", &"core.game_event", &"core.objective_done"]:
				_follow(node.id, 0, 0)

	func _run_logic(object: StringName, event: StringName) -> void:
		for node: BFLogicNodeData in solver.level.logic.nodes:
			if node.type == &"core.object_event" and StringName(str(node.properties.get(&"object", ""))) == object and StringName(str(node.properties.get(&"event", &"activated"))) == event:
				_follow(node.id, 0, 0)

	func _follow(from: int, output: int, depth: int) -> void:
		if depth > 40:
			return
		for link: Vector4i in solver.level.logic.links:
			if link.x == from and (output < 0 or link.y == output):
				_reach_node(link.z, link.w, depth)

	func _reach_node(id: int, input: int, depth: int) -> void:
		var node: BFLogicNodeData = solver.level.logic.find(id)
		if node == null:
			return
		var object: StringName = StringName(str(node.properties.get(&"object", "")))
		match node.type:
			&"core.all":
				logic_inputs[Vector2i(id, input)] = true
				for wanted: int in int(node.properties.get(&"needed", 2)):
					if not logic_inputs.has(Vector2i(id, wanted)):
						return
			&"core.has_tag":
				_follow(id, 0 if party.has(StringName(str(node.properties.get(&"tag", "")))) else 1, depth + 1)
				return
			&"core.object_action":
				var action: String = str(node.properties.get(&"action", "open"))
				if action in ["open", "show", "enable", "activate"]:
					_open(object)
					_wake(object)
				elif action in ["remove", "destroy", "hide"]:
					_remove(object)
			&"core.move_object":
				var info: BFSolveInfo = solver.infos.get(object)
				var path: Variant = node.properties.get(&"path")
				if info != null and path is PackedVector3Array and not (path as PackedVector3Array).is_empty():
					moves[object] = info.place.basis * (path as PackedVector3Array)[-1]
					_open(object)
			&"core.teleport":
				if solver.infos.has(object):
					_drop_in(solver.infos[object].place.origin)
			&"core.complete_level":
				result.goal_reached = true
		_follow(id, -1, depth + 1)
