@tool
class_name BFPropThumbnail
extends RefCounted
## Small pictures of props. They are drawn from the bricks and stored next to the editor data.

const FOLDER: String = "user://brickforge_thumbnails"
const SIZE: int = 96

static var _textures: Dictionary[String, Texture2D] = {}


static func get_texture(prop: BFPropData) -> Texture2D:
	var key: String = String(prop.id)
	if not _textures.has(key):
		var path: String = _get_path(key)
		_textures[key] = ImageTexture.create_from_image(Image.load_from_file(path)) if FileAccess.file_exists(path) else null
	return _textures[key]


static func _get_path(key: String) -> String:
	return FOLDER.path_join(key.validate_filename() + ".png")


## Renders a new picture. Needs a node in the tree for a few frames.
static func render(prop: BFPropData, parent: Node) -> void:
	if DisplayServer.get_name() == "headless" or prop.bricks.size() == 0:
		return
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(SIZE, SIZE)
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	parent.add_child(viewport)
	viewport.add_child(BFLighting.make_sun("day"))
	var view: BFBrickView = BFBrickView.new()
	view.bricks = prop.bricks
	viewport.add_child(view)
	view.refresh()
	var camera: Camera3D = Camera3D.new()
	camera.fov = 30.0
	var environment: Environment = Environment.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color.WHITE
	environment.ambient_light_energy = 0.6
	camera.environment = environment
	viewport.add_child(camera)
	var box: AABB = prop.bricks.get_aabb()
	camera.look_at_from_position(box.get_center() + Vector3(0.7, 0.55, 1.0).normalized() * box.size.length() * 1.95, box.get_center())
	for frame: int in 3:
		await parent.get_tree().process_frame
	var image: Image = viewport.get_texture().get_image()
	viewport.queue_free()
	DirAccess.make_dir_recursive_absolute(FOLDER)
	image.save_png(_get_path(String(prop.id)))
	_textures[String(prop.id)] = ImageTexture.create_from_image(image)
