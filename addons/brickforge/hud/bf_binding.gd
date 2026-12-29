@tool
class_name BFBinding
extends RefCounted
## Reads values by path for HUD widgets and menus.
##
## Paths: "player.health", "player[1].health", "collectibles[core.minikit].count",
## "save[example.leveling].characters[current].level".
## Text: "Studs: {level.studs|number}". Formats: number, percent, upper, time.
## Conditions: "boss.active", "!level.free_play", "player.health <= 2".

const OPERATORS: PackedStringArray = ["<=", ">=", "!=", "==", "<", ">"]

## Example values for editors. Sources found here are not asked.
static var preview: Dictionary[StringName, Variant] = {}

static var _parsed: Dictionary[String, Array] = {}
static var _template: RegEx = RegEx.create_from_string("\\{([^{}|]+)(?:\\|([a-z]+))?\\}")


static func read(path: String, player_index: int = 0) -> Variant:
	if BF.api == null:
		return null
	var steps: Array = parse(path)
	if steps.is_empty():
		return null
	var value: Variant = null
	for index: int in steps.size():
		var step: String = steps[index]
		if index == 0:
			var owner_index: int = player_index
			if step == "player" and steps.size() > 1 and str(steps[1]).is_valid_int():
				owner_index = str(steps[1]).to_int() - 1
			value = preview[StringName(step)] if preview.has(StringName(step)) else BF.api.hud.read_source(StringName(step), owner_index)
		elif index == 1 and str(steps[0]) == "player" and step.is_valid_int():
			continue
		else:
			value = _get_child(value, _resolve(step, player_index))
		if value == null:
			return null
	return value


static func parse(path: String) -> Array:
	if _parsed.has(path):
		return _parsed[path]
	var steps: Array = []
	var word: String = ""
	var in_brackets: bool = false
	for character: String in path.strip_edges():
		if in_brackets:
			if character == "]":
				steps.append(word)
				word = ""
				in_brackets = false
			else:
				word += character
		elif character == "." or character == "[":
			if not word.is_empty():
				steps.append(word)
			word = ""
			in_brackets = character == "["
		else:
			word += character
	if not word.is_empty():
		steps.append(word)
	_parsed[path] = steps
	return steps


## "current" means the character the player controls.
static func _resolve(step: String, player_index: int) -> String:
	if step != "current":
		return step
	var id: Variant = read("player.id", player_index)
	return str(id) if id != null else ""


static func _get_child(value: Variant, key: String) -> Variant:
	if value is Dictionary:
		var dictionary: Dictionary = value
		if dictionary.has(key):
			return dictionary[key]
		if dictionary.has(StringName(key)):
			return dictionary[StringName(key)]
		return dictionary.get(key.to_int()) if key.is_valid_int() else null
	if value is Array:
		var array: Array = value
		return array[key.to_int()] if key.is_valid_int() and key.to_int() >= 0 and key.to_int() < array.size() else null
	if value is Object:
		return (value as Object).get(key)
	return null


static func format(value: Variant, style: String) -> String:
	if value == null:
		return ""
	match style:
		"number":
			return group_digits(int(str(value).to_float()))
		"percent":
			return "%d%%" % roundi(str(value).to_float() * 100.0)
		"upper":
			return str(value).to_upper()
		"time":
			var seconds: int = int(str(value).to_float())
			@warning_ignore("integer_division")
			return "%d:%02d" % [seconds / 60, seconds % 60]
	if value is float and is_equal_approx(roundf(value as float), value as float):
		return str(roundi(value as float))
	return str(value)


static func group_digits(number: int) -> String:
	var digits: String = str(absi(number))
	var result: String = ""
	while digits.length() > 3:
		result = "," + digits.right(3) + result
		digits = digits.left(-3)
	return ("-" if number < 0 else "") + digits + result


static func fill(template: String, player_index: int = 0) -> String:
	var result: String = template
	for found: RegExMatch in _template.search_all(template):
		result = result.replace(found.get_string(0), format(read(found.get_string(1), player_index), found.get_string(2)))
	return result


static func check(condition: String, player_index: int = 0) -> bool:
	var text: String = condition.strip_edges()
	if text.is_empty():
		return true
	if text.begins_with("!"):
		return not check(text.substr(1), player_index)
	for operator: String in OPERATORS:
		var at: int = text.find(operator)
		if at <= 0:
			continue
		var left: Variant = read(text.left(at), player_index)
		var right: String = text.substr(at + operator.length()).strip_edges()
		if operator == "==" or operator == "!=":
			return (format(left, "") == right) == (operator == "==")
		if left == null:
			return false
		var a: float = str(left).to_float()
		var b: float = right.to_float()
		match operator:
			"<=":
				return a <= b
			">=":
				return a >= b
			"<":
				return a < b
			_:
				return a > b
	var value: Variant = read(text, player_index)
	return value != null and bool(value) if value is not String else not str(value).is_empty()
