@tool
class_name BFSafeData
extends RefCounted
## Turns resources into plain JSON and back. Files from other people can then never contain code.
## Only properties that the class exports are read, and only values of the right type.

## Classes that may be created from a file.
const ALLOWED: PackedStringArray = [
	"BFTagRequirement", "BFPropGroup", "BFPropLight", "BFPropEmitter", "BFFigureAppearance", "BFBrickPaint", "BFPrintArt", "BFPrintLayer",
]
const MAX_ITEMS: int = 200000


static func encode(value: Variant) -> Variant:
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_FLOAT, TYPE_STRING:
			return value
		TYPE_INT:
			return {"$i": str(value)}
		TYPE_STRING_NAME:
			return {"$n": str(value)}
		TYPE_VECTOR2:
			return {"$v2": [value.x, value.y]}
		TYPE_VECTOR3:
			return {"$v3": [value.x, value.y, value.z]}
		TYPE_COLOR:
			return {"$c": (value as Color).to_html()}
		TYPE_TRANSFORM3D:
			var t: Transform3D = value
			return {"$t": [t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z, t.basis.z.x, t.basis.z.y, t.basis.z.z, t.origin.x, t.origin.y, t.origin.z]}
		TYPE_ARRAY:
			return (value as Array).map(encode)
		TYPE_DICTIONARY:
			var pairs: Array = []
			for key: Variant in value:
				pairs.append([encode(key), encode(value[key])])
			return {"$d": pairs}
		TYPE_PACKED_STRING_ARRAY:
			return {"$ps": Array(value)}
		TYPE_PACKED_INT32_ARRAY:
			return {"$pi": Array(value)}
		TYPE_PACKED_FLOAT32_ARRAY:
			return {"$pf": Array(value)}
		TYPE_PACKED_VECTOR2_ARRAY:
			return {"$pw": Array(value).map(encode)}
		TYPE_PACKED_VECTOR3_ARRAY:
			return {"$pv": Array(value).map(encode)}
		TYPE_OBJECT:
			var resource: Resource = value as Resource
			var script: Script = resource.get_script() as Script if resource != null else null
			if script != null and String(script.get_global_name()) in ALLOWED:
				return {"$r": String(script.get_global_name()), "values": encode_object(resource)}
	return null


## Exported properties of an object as a dictionary.
static func encode_object(object: Object) -> Dictionary:
	var result: Dictionary = {}
	for property: Dictionary in object.get_property_list():
		var usage: int = property["usage"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE and usage & PROPERTY_USAGE_STORAGE:
			result[property["name"]] = encode(object.get(str(property["name"])))
	return result


static func decode(value: Variant) -> Variant:
	if value is Array:
		return (value as Array).slice(0, MAX_ITEMS).map(decode)
	if value is not Dictionary:
		return value
	var data: Dictionary = value
	if data.has("$i"):
		return str(data["$i"]).to_int()
	if data.has("$n"):
		return StringName(str(data["$n"]))
	if data.has("$v2"):
		var n: PackedFloat32Array = _numbers(data["$v2"], 2)
		return Vector2(n[0], n[1])
	if data.has("$v3"):
		var n: PackedFloat32Array = _numbers(data["$v3"], 3)
		return Vector3(n[0], n[1], n[2])
	if data.has("$c"):
		return Color.from_string(str(data["$c"]), Color.WHITE)
	if data.has("$t"):
		var n: PackedFloat32Array = _numbers(data["$t"], 12)
		return Transform3D(Vector3(n[0], n[1], n[2]), Vector3(n[3], n[4], n[5]), Vector3(n[6], n[7], n[8]), Vector3(n[9], n[10], n[11]))
	if data.has("$d"):
		var result: Dictionary = {}
		for pair: Variant in _array(data["$d"]):
			if pair is Array and (pair as Array).size() == 2:
				result[decode(pair[0])] = decode(pair[1])
		return result
	if data.has("$ps"):
		return PackedStringArray(_array(data["$ps"]).map(func(item: Variant) -> String: return str(item)))
	if data.has("$pi"):
		return PackedInt32Array(_array(data["$pi"]).map(func(item: Variant) -> int: return int(str(item).to_float())))
	if data.has("$pf"):
		return _numbers(data["$pf"], -1)
	if data.has("$pw"):
		var places: PackedVector2Array = PackedVector2Array()
		for item: Variant in _array(data["$pw"]):
			var place: Variant = decode(item)
			if place is Vector2:
				places.append(place as Vector2)
		return places
	if data.has("$pv"):
		var points: PackedVector3Array = PackedVector3Array()
		for item: Variant in _array(data["$pv"]):
			var point: Variant = decode(item)
			if point is Vector3:
				points.append(point as Vector3)
		return points
	if data.has("$r"):
		return _make_resource(str(data["$r"]), data.get("values"))
	return null


static func _make_resource(type: String, values: Variant) -> Resource:
	if type not in ALLOWED or values is not Dictionary:
		return null
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		if str(entry["class"]) == type:
			var resource: Resource = (load(str(entry["path"])) as GDScript).new() as Resource
			decode_into(resource, values as Dictionary)
			return resource
	return null


## Fills an object. Unknown names and wrong types are ignored.
static func decode_into(object: Object, values: Dictionary, skip: PackedStringArray = PackedStringArray()) -> void:
	for property: Dictionary in object.get_property_list():
		var name: String = property["name"]
		var usage: int = property["usage"]
		if not (usage & PROPERTY_USAGE_SCRIPT_VARIABLE and usage & PROPERTY_USAGE_STORAGE) or not values.has(name) or name in skip:
			continue
		var value: Variant = decode(values[name])
		var type: int = property["type"]
		if type == TYPE_ARRAY and value is Array:
			var target: Array = object.get(name)
			var typed: Array = target.duplicate()
			typed.clear()
			for item: Variant in value as Array:
				if _fits(typed, item):
					typed.append(item)
			object.set(name, typed)
		elif type == TYPE_DICTIONARY and value is Dictionary:
			var typed: Dictionary = (object.get(name) as Dictionary).duplicate()
			typed.clear()
			for key: Variant in value as Dictionary:
				if not typed.is_typed_key() or typeof(key) == typed.get_typed_key_builtin():
					if not typed.is_typed_value() or _fits_value(typed, value[key]):
						typed[key] = value[key]
			object.set(name, typed)
		elif type == TYPE_OBJECT:
			if value is Resource and str(property["hint_string"]) == String(((value as Resource).get_script() as Script).get_global_name()):
				object.set(name, value)
		elif typeof(value) == type or (type == TYPE_FLOAT and value is int) or (type == TYPE_INT and value is float) or (type == TYPE_STRING and value is StringName):
			object.set(name, value)


static func _fits_value(target: Dictionary, item: Variant) -> bool:
	if target.get_typed_value_builtin() not in [TYPE_NIL, typeof(item)]:
		return false
	return typeof(item) != TYPE_OBJECT or target.get_typed_value_script() == (item as Object).get_script()


static func _fits(list: Array, item: Variant) -> bool:
	if not list.is_typed():
		return true
	if list.get_typed_builtin() != typeof(item):
		return false
	return typeof(item) != TYPE_OBJECT or list.get_typed_script() == (item as Object).get_script()


static func _array(value: Variant) -> Array:
	return (value as Array).slice(0, MAX_ITEMS * 12) if value is Array else []


static func _numbers(value: Variant, count: int) -> PackedFloat32Array:
	var result: PackedFloat32Array = PackedFloat32Array()
	for item: Variant in _array(value):
		var number: float = float(item) if item is float or item is int else 0.0
		result.append(number if is_finite(number) else 0.0)
	if count >= 0:
		result.resize(count)
	return result


## Null when the text is not valid JSON. Prints nothing.
static func parse_json(text: String) -> Variant:
	var parser: JSON = JSON.new()
	return parser.data if parser.parse(text) == OK else null
