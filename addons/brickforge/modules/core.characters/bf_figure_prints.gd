@tool
class_name BFFigurePrints
extends RefCounted
## Original faces and torso prints, drawn as SVG.

const FACES: Dictionary[String, String] = {
	"none": "",
	"smile": "<path d='M38 84 Q64 106 90 84' {line}/>",
	"serious": "<path d='M46 90 H82' {line}/>",
	"angry": "<path d='M44 94 Q64 80 84 94' {line}/><path d='M32 34 L54 44 M96 34 L74 44' {line}/>",
	"scared": "<ellipse cx='64' cy='92' rx='11' ry='9' fill='#3a1510'/><path d='M34 34 Q42 26 50 32 M94 34 Q86 26 78 32' {line}/>",
	"robot": "<rect x='36' y='82' width='56' height='16' rx='3' fill='none' stroke='#111' stroke-width='4'/><path d='M50 82 V98 M64 82 V98 M78 82 V98' {line}/>",
	"beard": "<path d='M26 70 Q64 78 102 70 Q100 122 64 124 Q28 122 26 70Z' fill='{accent}'/><path d='M48 88 Q64 98 80 88' {line}/>",
	"happy": "<path d='M36 80 Q64 118 92 80Z' fill='#5a1410' stroke='#111' stroke-width='4'/><path d='M42 82 H86 L84 90 H44Z' fill='#fff'/>",
	"glasses": "<circle cx='42' cy='56' r='16' fill='none' stroke='#333' stroke-width='5'/><circle cx='86' cy='56' r='16' fill='none' stroke='#333' stroke-width='5'/><path d='M58 56 H70' stroke='#333' stroke-width='5'/><path d='M46 92 Q64 102 82 92' {line}/>",
	"moustache": "<path d='M64 78 Q44 70 32 88 Q52 94 64 84 Q76 94 96 88 Q84 70 64 78Z' fill='{accent}'/>",
	"lips": "<path d='M50 90 Q58 82 64 87 Q70 82 78 90 Q64 102 50 90Z' fill='#b3202c'/><path d='M34 46 L28 41 M94 46 L100 41' {line}/>",
	"skull": "<ellipse cx='42' cy='56' rx='15' ry='17' fill='#111'/><ellipse cx='86' cy='56' rx='15' ry='17' fill='#111'/><path d='M60 78 L64 68 L68 78Z' fill='#111'/><path d='M34 96 H94 M44 88 V104 M56 88 V104 M72 88 V104 M84 88 V104' {line}/>",
}
## Side of the head (part 3626c) as radius and height above the neck, from the chin up.
const HEAD_SIDE: Array[Vector2] = [
	Vector2(0.1983, 0.066), Vector2(0.2307, 0.084), Vector2(0.2524, 0.11), Vector2(0.26, 0.14), Vector2(0.26, 0.4), Vector2(0.2524, 0.43),
]
## Height of the lower and upper edge of a face print.
const FACE_EDGES: Vector2 = Vector2(0.055, 0.415)
## Width of a face print around the head, in radians.
const FACE_ARC: float = 1.9
const TORSOS: Dictionary[String, String] = {
	"none": "",
	"armor": "<path d='M20 8 L64 26 L108 8 V84 L64 104 L20 84Z' fill='{accent}' stroke='#333' stroke-width='3'/><path d='M64 26 V104 M20 46 L64 62 L108 46' fill='none' stroke='#333' stroke-width='3'/>",
	"jacket": "<path d='M44 0 L64 44 L84 0Z' fill='{accent}'/><path d='M44 0 L64 44 L84 0 M64 44 V128' fill='none' stroke='#222' stroke-width='4'/><circle cx='72' cy='66' r='4' fill='#222'/><circle cx='72' cy='90' r='4' fill='#222'/>",
	"overalls": "<path d='M24 0 H40 V40 H88 V0 H104 V128 H24Z' fill='{accent}'/><circle cx='34' cy='42' r='6' fill='#e8c547'/><circle cx='94' cy='42' r='6' fill='#e8c547'/><rect x='46' y='58' width='36' height='26' rx='3' fill='none' stroke='#222' stroke-width='3'/>",
	"stripes": "<path d='M0 16 H128 V32 H0Z M0 48 H128 V64 H0Z M0 80 H128 V96 H0Z' fill='{accent}'/>",
	"belt": "<rect x='0' y='96' width='128' height='20' fill='#4a2f1a'/><rect x='52' y='92' width='24' height='28' rx='3' fill='{accent}' stroke='#333' stroke-width='3'/>",
	"robe": "<path d='M36 0 L64 56 L92 0 L108 0 L72 70 V128 H56 V70 L20 0Z' fill='{accent}'/>",
	"gear": "<circle cx='64' cy='58' r='26' fill='{accent}' stroke='#222' stroke-width='4'/><circle cx='64' cy='58' r='10' fill='#222'/><path d='M64 24 V34 M64 82 V92 M30 58 H40 M88 58 H98 M40 34 L47 41 M88 82 L81 75 M88 34 L81 41 M40 82 L47 75' stroke='{accent}' stroke-width='9'/>",
	"crown": "<path d='M34 76 L30 38 L48 54 L64 30 L80 54 L98 38 L94 76Z' fill='{accent}' stroke='#222' stroke-width='3'/>",
	"bones": "<path d='M64 14 V104 M34 28 H94 M38 46 H90 M42 64 H86 M46 82 H82' stroke='{accent}' stroke-width='9' stroke-linecap='round'/>",
	"star": "<path d='M64 20 L74 48 L104 48 L80 66 L89 96 L64 78 L39 96 L48 66 L24 48 L54 48Z' fill='{accent}' stroke='#222' stroke-width='3'/>",
}

static var _textures: Dictionary[String, ImageTexture] = {}


## SVG shapes of a built-in print, without the frame.
static func get_shapes(id: String, accent: Color) -> String:
	return _fill_in(_get_face_shapes(id) if FACES.has(id) else str(TORSOS.get(id, "")), accent)


static func get_face(id: String, accent: Color) -> Texture2D:
	return _make(_get_face_shapes(id), accent)


static func _get_face_shapes(id: String) -> String:
	var eyes: String = "" if id in ["none", "skull"] else "<ellipse cx='42' cy='56' rx='7' ry='10' fill='#111'/><ellipse cx='86' cy='56' rx='7' ry='10' fill='#111'/><circle cx='45' cy='52' r='2.5' fill='#fff'/><circle cx='89' cy='52' r='2.5' fill='#fff'/>"
	return eyes + str(FACES.get(id, FACES["smile"]))


static func get_torso(id: String, accent: Color) -> Texture2D:
	var shape: String = TORSOS.get(id, "")
	return _make(shape, accent) if not shape.is_empty() else null


static func _fill_in(shapes: String, accent: Color) -> String:
	return shapes.replace("{line}", "fill='none' stroke='#111' stroke-width='5' stroke-linecap='round'").replace("{accent}", "#" + accent.to_html(false))


static func _make(shapes: String, accent: Color) -> Texture2D:
	var svg: String = "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 128 128' width='128' height='128'>%s</svg>" % _fill_in(shapes, accent)
	if not _textures.has(svg):
		var image: Image = Image.new()
		if image.load_svg_from_string(svg, 2.0) != OK:
			return null
		image.generate_mipmaps()
		_textures[svg] = ImageTexture.create_from_image(image)
	return _textures[svg]


static func make_decal_material(texture: Texture2D) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_texture = texture
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 0.35
	# Otherwise the edges show a line from the opposite side of the picture.
	material.texture_repeat = false
	material.render_priority = 1
	return material


## Bent surface in front of a round head. [param arc] is in radians.
static func make_curved(texture: Texture2D, radius: float, height: float, arc: float) -> MeshInstance3D:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for step: int in 13:
		var part: float = step / 12.0
		var angle: float = (part - 0.5) * arc
		var outward: Vector3 = Vector3(sin(angle), 0.0, cos(angle))
		for top: float in [0.0, 1.0]:
			tool.set_normal(outward)
			tool.set_uv(Vector2(part, 1.0 - top))
			tool.add_vertex(outward * radius + Vector3.UP * (top - 0.5) * height)
	return _finish(tool, texture)


## Face print that follows the round chin and forehead. [param lift] is the distance to the head.
static func make_on_head(texture: Texture2D, lift: float) -> MeshInstance3D:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const COLUMNS: int = 24
	var rows: int = HEAD_SIDE.size()
	for row: int in rows:
		var place: Vector2 = HEAD_SIDE[row]
		var along: Vector2 = HEAD_SIDE[mini(row + 1, rows - 1)] - HEAD_SIDE[maxi(row - 1, 0)]
		if place.y > FACE_EDGES.y:
			var before: Vector2 = HEAD_SIDE[row - 1]
			place = before.lerp(place, (FACE_EDGES.y - before.y) / (place.y - before.y))
		var out: Vector2 = Vector2(along.y, -along.x).normalized()
		for column: int in COLUMNS + 1:
			var part: float = float(column) / COLUMNS
			var around: Vector3 = Vector3.BACK.rotated(Vector3.UP, (part - 0.5) * FACE_ARC)
			tool.set_normal(around * out.x + Vector3.UP * out.y)
			tool.set_uv(Vector2(part, inverse_lerp(FACE_EDGES.y, FACE_EDGES.x, place.y)))
			tool.add_vertex(around * (place.x + out.x * lift) + Vector3.UP * (place.y + out.y * lift))
	for row: int in rows - 1:
		for column: int in COLUMNS:
			var corner: int = row * (COLUMNS + 1) + column
			for index: int in [0, COLUMNS + 1, 1, 1, COLUMNS + 1, COLUMNS + 2]:
				tool.add_index(corner + index)
	return _finish(tool, texture)


## Flat surface that is wider at the bottom, for a torso.
## [param part_of_texture] chooses a strip of the texture, from left to right.
static func make_flat(texture: Texture2D, top_width: float, bottom_width: float, height: float, part_of_texture: Vector2 = Vector2(0.0, 1.0)) -> MeshInstance3D:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for step: int in 5:
		var part: float = step / 4.0
		var half: float = lerpf(bottom_width, top_width, part) * 0.5
		for side: float in [-1.0, 1.0]:
			tool.set_normal(Vector3.BACK)
			tool.set_uv(Vector2(lerpf(part_of_texture.x, part_of_texture.y, 0.5 + side * half / bottom_width), 1.0 - part))
			tool.add_vertex(Vector3(side * half, part * height, 0.0))
	return _finish(tool, texture)


static func _finish(tool: SurfaceTool, texture: Texture2D) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = tool.commit()
	var material: StandardMaterial3D = make_decal_material(texture)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
