@tool
class_name BFSemver
extends RefCounted
## Semantic version parsing and range checks.
## Ranges: "*", "1.2.3" (exact), "^1.2" (same major), "~1.2" (same minor), ">=1.2".


## Returns [major, minor, patch], or an empty array when [param text] is not a version.
## Missing parts count as zero: "1.2" is 1.2.0.
static func parse(text: String) -> PackedInt32Array:
	var parts: PackedStringArray = text.strip_edges().split(".")
	if parts.size() > 3:
		return PackedInt32Array()
	var result: PackedInt32Array = PackedInt32Array()
	for part: String in parts:
		if part.is_empty() or part.length() > 6:
			return PackedInt32Array()
		for character: String in part:
			if character < "0" or character > "9":
				return PackedInt32Array()
		result.append(part.to_int())
	while result.size() < 3:
		result.append(0)
	return result


static func is_valid(text: String) -> bool:
	return not parse(text).is_empty()


## -1 when a < b, 0 when equal, 1 when a > b. Both must be valid.
static func compare(a: String, b: String) -> int:
	return _compare_parts(parse(a), parse(b))


static func is_valid_range(version_range: String) -> bool:
	var text: String = version_range.strip_edges()
	return text == "*" or is_valid(_strip_operator(text))


static func satisfies(version: String, version_range: String) -> bool:
	var text: String = version_range.strip_edges()
	var actual: PackedInt32Array = parse(version)
	if actual.is_empty():
		return false
	if text == "*":
		return true
	var wanted: PackedInt32Array = parse(_strip_operator(text))
	if wanted.is_empty():
		return false
	var order: int = _compare_parts(actual, wanted)
	if text.begins_with(">="):
		return order >= 0
	if text.begins_with("^"):
		# Before 1.0 a minor version may break things, so ^0.3 only accepts 0.3.x.
		if order < 0 or actual[0] != wanted[0]:
			return false
		return wanted[0] > 0 or actual[1] == wanted[1]
	if text.begins_with("~"):
		return order >= 0 and actual[0] == wanted[0] and actual[1] == wanted[1]
	return order == 0


static func _strip_operator(text: String) -> String:
	if text.begins_with(">="):
		return text.substr(2)
	if text.begins_with("^") or text.begins_with("~"):
		return text.substr(1)
	return text


static func _compare_parts(a: PackedInt32Array, b: PackedInt32Array) -> int:
	for index: int in 3:
		if a[index] != b[index]:
			return -1 if a[index] < b[index] else 1
	return 0
