@tool
class_name BFWidgetData
extends Resource
## One element of a HUD layout or menu screen.

enum Anchor { TOP_LEFT, TOP, TOP_RIGHT, LEFT, CENTER, RIGHT, BOTTOM_LEFT, BOTTOM, BOTTOM_RIGHT, FULL }

## Registered widget id, such as core.hearts.
@export var type: StringName = &"core.label"
@export var name: String = ""
@export var anchor: BFWidgetData.Anchor = Anchor.TOP_LEFT
## Distance from the anchor in pixels at 1152 x 648. Positive values point into the screen.
@export var offset: Vector2 = Vector2(16.0, 16.0)
@export var size: Vector2 = Vector2(160.0, 40.0)
@export var properties: Dictionary[StringName, Variant] = {}
## Property -> data path, such as "player.health".
@export var bindings: Dictionary[StringName, String] = {}
## Condition such as "boss.active" or "player.health < 3". Empty is always visible.
@export var visible_if: String = ""
@export var animations: Array[BFWidgetAnimation] = []
@export var children: Array[BFWidgetData] = []


static func make(widget: StringName, widget_name: String, at: BFWidgetData.Anchor, place: Vector2, extent: Vector2, values: Dictionary = {}) -> BFWidgetData:
	var result: BFWidgetData = BFWidgetData.new()
	result.type = widget
	result.name = widget_name
	result.anchor = at
	result.offset = place
	result.size = extent
	result.properties.assign(values)
	return result


func bind(property: StringName, path: String) -> BFWidgetData:
	bindings[property] = path
	return self


func show_if(condition: String) -> BFWidgetData:
	visible_if = condition
	return self


func add(child: BFWidgetData) -> BFWidgetData:
	children.append(child)
	return self


## Rectangle inside a parent of the given size.
func get_rect_in(parent_size: Vector2) -> Rect2:
	if anchor == Anchor.FULL:
		return Rect2(offset, parent_size - offset * 2.0)
	var column: int = anchor % 3
	@warning_ignore("integer_division")
	var row: int = anchor / 3
	var place: Vector2 = Vector2.ZERO
	place.x = [offset.x, (parent_size.x - size.x) * 0.5 + offset.x, parent_size.x - size.x - offset.x][column]
	place.y = [offset.y, (parent_size.y - size.y) * 0.5 + offset.y, parent_size.y - size.y - offset.y][row]
	return Rect2(place, size)
