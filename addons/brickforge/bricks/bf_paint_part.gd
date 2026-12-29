@tool
class_name BFPaintPart
extends RefCounted
## Something that can be painted: a part of a figure, or a brick.

const ART_ORDER: int = 8

## Name of the body part, or the number of the brick.
var id: StringName
## The paint hangs below this node, in its space.
var node: Node3D
## Color below the paint.
var color: Color = Color.WHITE
## Several parts can share one picture: side -> key. Other sides use "part/side".
var keys: Dictionary[StringName, String] = {}
## Ready-made pictures below the paint, per side. They fill the unit square.
var prints: Dictionary[StringName, Array] = {}
var arts: Dictionary[StringName, BFPrintArt] = {}

var _surface: BFPaintSurface
## Makes the surface when it is needed. Most parts are never painted.
var _make_surface: Callable
var _shown: Dictionary[StringName, MeshInstance3D] = {}


func _init(part_id: StringName, holder: Node3D, base: Color, make_surface: Callable) -> void:
	id = part_id
	node = holder
	color = base
	_make_surface = make_surface


func get_surface() -> BFPaintSurface:
	if _surface == null:
		_surface = _make_surface.call()
	return _surface


func get_key(side: StringName) -> String:
	return keys.get(side, "%s/%s" % [id, side])


func add_print(side: StringName, texture: Texture2D) -> MeshInstance3D:
	if not prints.has(side):
		prints[side] = []
	prints[side].append(texture)
	return _add_node(side, texture, BFPaintSurface.UNIT, prints[side].size())


## Shows the paint of a side. Null or an empty one removes it.
func set_art(side: StringName, art: BFPrintArt) -> void:
	arts[side] = art
	var place: BFPaintSurface.PaintSide = get_surface().sides.get(side)
	if place != null:
		show_texture(side, art.get_texture(place.pixels, place.area) if art != null else null)


## Shows a picture instead of the paint, for a brush that is still moving.
func show_texture(side: StringName, texture: Texture2D) -> void:
	if not is_instance_valid(node) or node.is_queued_for_deletion():
		return
	if _shown.has(side):
		_shown[side].visible = texture != null
		if texture != null:
			(_shown[side].material_override as ShaderMaterial).set_shader_parameter(&"art", texture)
	elif texture != null:
		_shown[side] = _add_node(side, texture, get_surface().sides[side].area, ART_ORDER)


func _add_node(side: StringName, texture: Texture2D, area: Rect2, order: int) -> MeshInstance3D:
	var result: MeshInstance3D = MeshInstance3D.new()
	var surface: BFPaintSurface = get_surface()
	if surface.sides.has(side):
		result.mesh = surface.get_mesh(side)
		result.material_override = BFPaintSurface.make_material(texture, area, surface.sides[side].wrap > 0.0 and area != BFPaintSurface.UNIT, order)
	result.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(result)
	return result


## Removes all paint nodes.
func clear() -> void:
	for side: StringName in _shown:
		_shown[side].queue_free()
	_shown.clear()
	arts.clear()
