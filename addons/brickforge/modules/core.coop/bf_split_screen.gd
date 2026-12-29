@tool
class_name BFSplitScreen
extends CanvasLayer
## Gives players their own picture when they are far apart, and joins the pictures without a jump when they meet.
##
## Dynamic: each picture is centered at a point between the player and the group, so at the moment of the split both
## pictures look the same as the shared one. A line between them turns with the direction of the players.

## Half of the distance at which the picture splits.
const REACH: float = 6.5
## Without split-screen players stay this close to the middle.
const LEASH: float = 9.5

const SHADER: String = """
shader_type canvas_item;
uniform sampler2D first : source_color, filter_linear;
uniform sampler2D second : source_color, filter_linear;
uniform vec2 direction = vec2(1.0, 0.0);
uniform vec2 window = vec2(1152.0, 648.0);
uniform float border = 4.0;
void fragment() {
	float side = dot((UV - 0.5) * window, direction);
	COLOR = side > 0.0 ? texture(second, UV) : texture(first, UV);
	COLOR.rgb = mix(vec3(0.03), COLOR.rgb, smoothstep(border - 1.0, border + 0.5, abs(side)));
	COLOR.a = 1.0;
}
"""

class Picture:
	extends RefCounted
	var viewport: SubViewport = SubViewport.new()
	var view: BFCameraView = BFCameraView.new()
	var image: TextureRect = TextureRect.new()
	var markers: Array[Node3D] = [Node3D.new(), Node3D.new()]
	var source_mode: BFCameraMode


## "", "dynamic", "vertical", "horizontal" or "grid".
var layout: String = ""

var _pictures: Dictionary[int, Picture] = {}
var _mix: ColorRect = ColorRect.new()
var _direction: Vector2 = Vector2.RIGHT


func _init() -> void:
	layer = 1
	# Before the camera service.
	process_priority = -10


func _ready() -> void:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = SHADER
	_mix.material = material
	_mix.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mix.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mix.visible = false
	add_child(_mix)


func is_split() -> bool:
	return not layout.is_empty()


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var players: Array[BFPlayer] = _get_players()
	var wanted: String = _choose_layout(players)
	if wanted.is_empty():
		merge()
		return
	_set_up(players, wanted)
	for player: BFPlayer in players:
		_aim(_pictures[player.index], player, players)
	_draw_pictures(players)


func _get_players() -> Array[BFPlayer]:
	var result: Array[BFPlayer] = []
	if BFLevel.current != null and is_instance_valid(BFLevel.current.camera):
		for player: BFPlayer in BF.api.players.get_players():
			if is_instance_valid(player.active_character) and player.active_character.is_inside_tree():
				result.append(player)
	return result


func _choose_layout(players: Array[BFPlayer]) -> String:
	var style: String = BF.api.config.split_screen
	if players.size() < 2 or style == "off" or BF.api.camera.has_special_mode():
		return ""
	# Riders of the same vehicle look at the same picture.
	var vehicle: Node3D = get_character(players[0]).riding
	if vehicle != null and players.all(func(player: BFPlayer) -> bool: return get_character(player).riding == vehicle):
		return ""
	if players.size() > 2:
		return "grid" if style != "dynamic" or BF.api.camera.has_player_modes() or _get_spread(players) > REACH else ""
	if style != "dynamic":
		return style
	if BF.api.camera.has_player_modes():
		return "vertical"
	# A little slack keeps the picture from switching back and forth.
	return "dynamic" if _get_spread(players) > REACH * (0.96 if layout == "dynamic" else 1.0) else ""


static func get_character(player: BFPlayer) -> BFCharacter:
	return player.active_character as BFCharacter


static func _get_center(players: Array[BFPlayer]) -> Vector3:
	var sum: Vector3 = Vector3.ZERO
	for player: BFPlayer in players:
		sum += get_character(player).global_position
	return sum / players.size()


static func _get_spread(players: Array[BFPlayer]) -> float:
	var center: Vector3 = _get_center(players)
	var result: float = 0.0
	for player: BFPlayer in players:
		result = maxf(result, center.distance_to(get_character(player).global_position))
	return result


func _set_up(players: Array[BFPlayer], wanted: String) -> void:
	for index: int in _pictures.keys():
		if not players.any(func(player: BFPlayer) -> bool: return player.index == index):
			_remove(index)
	var service: BFCameraService = BF.api.camera
	for player: BFPlayer in players:
		if not _pictures.has(player.index):
			_pictures[player.index] = _make_picture(player.index)
		var picture: Picture = _pictures[player.index]
		var own: BFCameraMode = service.get_player_mode(player.index)
		var source: BFCameraMode = own if own != null else service.mode
		if picture.source_mode != source:
			picture.source_mode = source
			picture.view.mode = source if own != null else source.duplicate() as BFCameraMode
	layout = wanted
	get_tree().root.disable_3d = true


func _make_picture(index: int) -> Picture:
	var picture: Picture = Picture.new()
	var root: Window = get_tree().root
	picture.viewport.world_3d = root.find_world_3d()
	picture.viewport.msaa_3d = root.msaa_3d
	picture.viewport.scaling_3d_scale = root.scaling_3d_scale
	picture.viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(picture.viewport)
	var camera: Camera3D = Camera3D.new()
	picture.viewport.add_child(camera)
	camera.make_current()
	picture.view.camera = camera
	picture.view.player_index = index
	picture.view.mode = BF.api.camera.mode
	picture.image.texture = picture.viewport.get_texture()
	picture.image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(picture.image)
	for marker: Node3D in picture.markers:
		add_child(marker)
	picture.view.copy_from(BF.api.camera.main)
	BF.api.camera.views[index] = picture.view
	return picture


func _aim(picture: Picture, player: BFPlayer, players: Array[BFPlayer]) -> void:
	var character: BFCharacter = get_character(player)
	if layout != "dynamic":
		picture.view.targets = [character]
		return
	var place: Vector3 = character.global_position
	var away: Vector3 = place - _get_center(players)
	var step: Vector3 = away.normalized() * minf(away.length(), REACH)
	picture.markers[0].global_position = place
	picture.markers[1].global_position = place - step * 2.0
	picture.view.targets = picture.markers.duplicate()


func _draw_pictures(players: Array[BFPlayer]) -> void:
	var window: Vector2 = get_viewport().get_visible_rect().size
	var pixels: Vector2 = Vector2(get_tree().root.size)
	_mix.visible = layout == "dynamic"
	for slot: int in players.size():
		var picture: Picture = _pictures[players[slot].index]
		var part: Rect2 = _get_part(slot, players.size())
		picture.view.rect = part
		picture.image.visible = layout != "dynamic"
		picture.image.position = part.position * window
		picture.image.size = part.size * window
		var size: Vector2i = Vector2i((pixels * part.size).max(Vector2(16.0, 16.0)))
		if picture.viewport.size != size:
			picture.viewport.size = size
	if layout != "dynamic":
		return
	var center: Vector3 = _get_center(players)
	var camera: Camera3D = BF.api.camera.main.camera
	var toward: Vector3 = (get_character(players[1]).global_position - center).normalized()
	var flat: Vector2 = camera.unproject_position(center + toward) - camera.unproject_position(center)
	if flat.length() > 0.5:
		_direction = _direction.slerp(flat.normalized(), 0.35).normalized() if _direction.dot(flat) > -0.9 * flat.length() else flat.normalized()
	var material: ShaderMaterial = _mix.material as ShaderMaterial
	material.set_shader_parameter(&"first", _pictures[players[0].index].viewport.get_texture())
	material.set_shader_parameter(&"second", _pictures[players[1].index].viewport.get_texture())
	material.set_shader_parameter(&"direction", _direction)
	material.set_shader_parameter(&"window", window)
	material.set_shader_parameter(&"border", clampf((_get_spread(players) - REACH) * 2.0, 0.0, 4.0))


func _get_part(slot: int, count: int) -> Rect2:
	match layout:
		"vertical":
			return Rect2(slot * 0.5, 0.0, 0.5, 1.0)
		"horizontal":
			return Rect2(0.0, slot * 0.5, 1.0, 0.5)
		"grid":
			if count == 3 and slot == 2:
				return Rect2(0.0, 0.5, 1.0, 0.5)
			@warning_ignore("integer_division")
			return Rect2((slot % 2) * 0.5, (slot / 2) * 0.5, 0.5, 0.5)
	return Rect2(0.0, 0.0, 1.0, 1.0)


func _remove(index: int) -> void:
	var picture: Picture = _pictures[index]
	BF.api.camera.views.erase(index)
	picture.viewport.queue_free()
	picture.image.queue_free()
	for marker: Node3D in picture.markers:
		marker.queue_free()
	_pictures.erase(index)


## Back to one picture.
func merge() -> void:
	if layout.is_empty():
		return
	layout = ""
	_mix.visible = false
	for index: int in _pictures.keys():
		_remove(index)
	get_tree().root.disable_3d = false


func _exit_tree() -> void:
	if is_split():
		get_tree().root.disable_3d = false


## Without split-screen nobody can leave the picture.
func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or BF.api == null or BF.api.config.split_screen != "off":
		return
	var players: Array[BFPlayer] = _get_players()
	if players.size() < 2:
		return
	var center: Vector3 = _get_center(players)
	for player: BFPlayer in players:
		var character: BFCharacter = get_character(player)
		var away: Vector3 = (character.global_position - center) * Vector3(1.0, 0.0, 1.0)
		if away.length() <= LEASH or character.mode not in [BFCharacter.Mode.NORMAL, BFCharacter.Mode.FLY, BFCharacter.Mode.SWIM, BFCharacter.Mode.CUSTOM]:
			continue
		var direction: Vector3 = away.normalized()
		character.velocity -= direction * maxf(character.velocity.dot(direction), 0.0)
		character.move_and_collide(-direction * minf(away.length() - LEASH, 0.2))
