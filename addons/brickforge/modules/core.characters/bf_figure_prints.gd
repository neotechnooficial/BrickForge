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
## Height of the lower and upper edge of a face, above the neck.
const FACE_EDGES: Vector2 = Vector2(0.055, 0.415)
## Width of a face around the head, in radians.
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
