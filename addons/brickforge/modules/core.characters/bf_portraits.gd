@tool
class_name BFPortraits
extends RefCounted
## Pictures of characters and vehicles for menus. A picture is drawn once, a moment after it is asked for.

const SIZE: int = 256
const ICON_SIZE: int = 256
## Height of the picture compared with the face: some room for hair, hats and shoulders.
const FACE_ROOM: float = 2.1
## Pictures drawn at the same time.
const AT_ONCE: int = 4

static var _textures: Dictionary[String, ImageTexture] = {}
## Chosen icons as squares of a useful size.
static var _icons: Dictionary[Texture2D, Texture2D] = {}
## Roundness of the corners -> outline inside of -1 to 1.
static var _outlines: Dictionary[float, PackedVector2Array] = {}
static var _queue: Array[Array] = []
static var _is_busy: bool = false


## The icon that was chosen for a character, or null. An outfit may have its own.
static func get_icon(def: BFCharacterDef, look: BFFigureAppearance = null) -> Texture2D:
	for variant: BFCharacterVariant in def.variants:
		if look != null and variant != null and variant.appearance == look and variant.icon != null:
			return _make_square(variant.icon)
	return _make_square(def.icon) if def.icon != null else null


## True for chosen icons, which may have a background. Drawn pictures have none.
static func is_icon(texture: Texture2D) -> bool:
	return texture != null and _icons.values().has(texture)


## Cuts the middle out of wide or tall pictures. Large ones get smaller, so they stay smooth on the HUD.
static func _make_square(source: Texture2D) -> Texture2D:
	if _icons.has(source):
		return _icons[source]
	var image: Image = source.get_image()
	var result: Texture2D = source
	if image != null and not image.is_empty() and (not image.is_compressed() or image.decompress() == OK):
		var side: int = mini(image.get_width(), image.get_height())
		@warning_ignore("integer_division")
		image = image.get_region(Rect2i((image.get_width() - side) / 2, (image.get_height() - side) / 2, side, side))
		image.convert(Image.FORMAT_RGBA8)
		if side > ICON_SIZE:
			image.resize(ICON_SIZE, ICON_SIZE, Image.INTERPOLATE_LANCZOS)
		image.fix_alpha_edges()
		image.generate_mipmaps()
		result = ImageTexture.create_from_image(image)
	_icons[source] = result
	# The file may change while the editor is open.
	source.changed.connect(func() -> void: _icons.erase(source), CONNECT_ONE_SHOT)
	return result


## Outline of an icon. [param corner] 1 is a circle, 0 a square.
static func get_outline(corner: float, center: Vector2 = Vector2.ZERO, radius: float = 1.0) -> PackedVector2Array:
	if not _outlines.has(corner):
		var points: PackedVector2Array = PackedVector2Array()
		for index: int in 48:
			var place: Vector2 = Vector2.from_angle(TAU * (index + 0.5) / 48.0)
			points.append(place.sign() * (1.0 - corner) + place * corner)
		_outlines[corner] = points
	return Transform2D(0.0, Vector2.ONE * radius, 0.0, center) * _outlines[corner]


static func draw_ring(canvas: CanvasItem, center: Vector2, radius: float, color: Color, width: float, corner: float = 1.0) -> void:
	var points: PackedVector2Array = get_outline(corner, center, radius)
	points.append(points[0])
	canvas.draw_polyline(points, color, width, true)


## Draws a picture that fills a circle, or a square with round corners.
static func draw_round(canvas: CanvasItem, texture: Texture2D, center: Vector2, radius: float, tint: Color = Color.WHITE, corner: float = 1.0) -> void:
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	canvas.draw_colored_polygon(get_outline(corner, center, radius), tint, get_outline(corner, Vector2.ONE * 0.5, 0.5), texture)


## Color of the ring around the icon of a character. Transparent when there is none. [param def] can be null.
static func get_border(def: BFCharacterDef, look: BFHudTheme) -> Color:
	if def != null and def.icon_border == "color":
		return def.icon_border_color
	if (def != null and def.icon_border == "none") or not look.icon_border:
		return Color.TRANSPARENT
	return look.icon_border_color


## A round icon with a background and a ring. Nothing is drawn outside of [param radius].
static func draw_badge(canvas: CanvasItem, texture: Texture2D, center: Vector2, radius: float, background: Color, border: Color, tint: Color = Color.WHITE, corner: float = 1.0) -> void:
	var width: float = maxf(radius * 0.09, 1.5)
	var inner: float = radius - width * 0.5 if border.a > 0.0 else radius
	if corner == 1.0:
		canvas.draw_circle(center, inner, background, true, -1.0, true)
	elif background.a > 0.0:
		canvas.draw_colored_polygon(get_outline(corner, center, inner), background)
	if texture != null:
		draw_round(canvas, texture, center, inner, tint, corner)
	if border.a > 0.0:
		draw_ring(canvas, center, inner, border, width, corner)


## The picture of a character for menus: its icon, or else its face from the front. [param look] is used for outfits.
static func get_character(def: BFCharacterDef, look: BFFigureAppearance = null) -> Texture2D:
	var icon: Texture2D = get_icon(def, look)
	if icon != null:
		return icon
	var chosen: BFFigureAppearance = look if look != null else def.appearance
	var build: Callable = func() -> Node3D:
		var script: GDScript = BF.api.registry.get_entry(&"body_types", def.body_type)
		var visual: BFCharacterVisual = (script if script != null else BFMinifigVisual).new()
		# Nothing in the hands, so nothing covers the face.
		var bare: BFFigureAppearance = chosen.duplicate() as BFFigureAppearance
		bare.right_hand = ""
		bare.left_hand = ""
		visual.build(def, bare)
		return visual
	return get_picture("c:%s:%d" % [def.id, chosen.get_instance_id()], build, AABB(), Vector3.BACK)


## Texture that is filled as soon as the picture is ready. Characters are framed around their face, everything else by [param frame].
static func get_picture(key: String, build: Callable, frame: AABB, direction: Vector3 = Vector3(0.7, 0.5, 1.0)) -> Texture2D:
	if not _textures.has(key):
		_textures[key] = ImageTexture.create_from_image(Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8))
		if DisplayServer.get_name() != "headless":
			_queue.append([key, build, frame, direction])
			_work()
	return _textures[key]


static func forget(key_part: String) -> void:
	for key: String in _textures.keys():
		if key.contains(key_part):
			_textures.erase(key)


static func _work() -> void:
	if _is_busy or BF.api == null:
		return
	_is_busy = true
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	await tree.process_frame
	while not _queue.is_empty():
		var viewports: Dictionary[String, SubViewport] = {}
		while not _queue.is_empty() and viewports.size() < AT_ONCE:
			var job: Array = _queue.pop_front()
			var viewport: SubViewport = _make_viewport(job)
			var old: SubViewport = viewports.get(job[0] as String)
			if old != null:
				old.queue_free()
			viewports[job[0] as String] = viewport
		for index: int in 3:
			await tree.process_frame
		for key: String in viewports:
			var image: Image = viewports[key].get_texture().get_image()
			viewports[key].queue_free()
			if _textures.has(key) and image != null:
				image.generate_mipmaps()
				_textures[key].set_image(image)
	_is_busy = false


static func _make_viewport(job: Array) -> SubViewport:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(SIZE, SIZE)
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	(Engine.get_main_loop() as SceneTree).root.add_child(viewport)
	viewport.add_child(BFLighting.make_sun("day"))
	var model: Node = (job[1] as Callable).call()
	viewport.add_child(model)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 25.0
	var environment: Environment = Environment.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color.WHITE
	environment.ambient_light_energy = 0.65
	camera.environment = environment
	viewport.add_child(camera)
	var frame: AABB = job[2]
	var away: Vector3 = (job[3] as Vector3).normalized()
	var distance: float = maxf(frame.size.length(), 0.2) * 1.75
	if model is BFCharacterVisual:
		frame = (model as BFCharacterVisual).get_face_box()
		distance = maxf(frame.size.y, 0.05) * FACE_ROOM * 0.5 / tan(deg_to_rad(camera.fov * 0.5)) + frame.size.z * 0.5
	camera.look_at_from_position(frame.get_center() + away * distance, frame.get_center())
	return viewport
