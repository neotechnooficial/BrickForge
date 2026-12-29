extends GutTest
## Importer: correct geometry, and limits for hostile files.

const FOLDER: String = "user://ldraw_test"


func before_each() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER + "/parts")
	DirAccess.make_dir_recursive_absolute(FOLDER + "/p")


func after_each() -> void:
	for sub: String in ["/parts", "/p"]:
		for file: String in DirAccess.get_files_at(FOLDER + sub):
			DirAccess.remove_absolute(FOLDER + sub + "/" + file)


func _write(name: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(FOLDER + "/" + name, FileAccess.WRITE)
	file.store_string(text)


func _read(name: String) -> BFLDrawGeometry:
	return BFLDrawReader.new([BFLDrawSource.open(FOLDER)] as Array[BFLDrawSource]).read_part(name)


func test_quad_becomes_two_triangles_in_meters() -> void:
	_write("parts/a.dat", "0 Test Part\n0 Author: Someone\n0 BFC CERTIFY CCW\n4 16 -10 0 -10 -10 0 10 10 0 10 10 0 -10\n")
	var geometry: BFLDrawGeometry = _read("a.dat")
	assert_eq(geometry.title, "Test Part")
	assert_eq(geometry.author, "Someone")
	assert_eq(geometry.get_triangle_count(), 2)
	assert_almost_eq(geometry.get_aabb().size, Vector3(0.4, 0.0, 0.4), Vector3.ONE * 0.0001)


func test_winding_survives_mirrors_and_invertnext() -> void:
	_write("p/up.dat", "0 Up\n0 BFC CERTIFY CCW\n3 16 0 0 0 10 0 0 0 0 10\n")
	_write("parts/plain.dat", "0 x\n0 BFC CERTIFY CCW\n1 16 0 0 0 1 0 0 0 1 0 0 0 1 up.dat\n")
	_write("parts/mirror.dat", "0 x\n0 BFC CERTIFY CCW\n1 16 0 0 0 1 0 0 0 -1 0 0 0 1 up.dat\n")
	_write("parts/invert.dat", "0 x\n0 BFC CERTIFY CCW\n0 BFC INVERTNEXT\n1 16 0 0 0 1 0 0 0 1 0 0 0 1 up.dat\n")
	var normals: Array[Vector3] = []
	for name: String in ["plain.dat", "mirror.dat", "invert.dat"]:
		var points: PackedVector3Array = _read(name).points
		normals.append((points[1] - points[0]).cross(points[2] - points[0]).normalized())
	assert_almost_eq(normals[1], -normals[0], Vector3.ONE * 0.001, "a mirror in Y turns the face around")
	assert_almost_eq(normals[2], -normals[0], Vector3.ONE * 0.001)


func test_loops_end() -> void:
	_write("parts/a.dat", "0 a\n1 16 0 0 0 1 0 0 0 1 0 0 0 1 b.dat\n")
	_write("parts/b.dat", "0 b\n1 16 0 0 0 1 0 0 0 1 0 0 0 1 a.dat\n3 16 0 0 0 1 0 0 0 0 1\n")
	assert_eq(_read("a.dat").get_triangle_count(), 1)


func test_growth_is_limited() -> void:
	# Every level multiplies by 30. Without a limit this would be 30^5 triangles.
	for level: int in 5:
		var target: String = "g%d.dat" % (level + 1)
		_write("parts/g%d.dat" % level, "0 g\n" + ("1 16 0 0 0 1 0 0 0 1 0 0 0 1 %s\n" % target).repeat(30))
	_write("parts/g5.dat", "0 g\n3 16 0 0 0 1 0 0 0 0 1\n")
	var geometry: BFLDrawGeometry = _read("g0.dat")
	assert_between(geometry.get_triangle_count(), 1000, BFLDrawReader.MAX_TRIANGLES + 1000)
	assert_string_contains(" ".join(geometry.warnings), "Too many triangles")


func test_paths_cannot_leave_the_library() -> void:
	for name: String in ["../secret.dat", "parts/../../x.dat", "C:/windows/x.dat", "/etc/passwd", "..\\..\\x.dat"]:
		assert_false(BFLDrawSource.is_safe_name(name.replace("\\", "/")), name)
	assert_eq(BFLDrawSource.open(FOLDER).find("..\\..\\project.godot"), "")


func test_broken_lines_are_ignored() -> void:
	_write("parts/a.dat", "0 a\n3 16 nan inf 0 1 0 0 0 0 1\n3 16 1 2\n9 9 9\n1 16 0\n3 16 1e30 0 0 1 0 0 0 0 1\n\n3 16 0 0 0 1 0 0 0 0 1")
	assert_eq(_read("a.dat").get_triangle_count(), 1)


func test_logo_files_are_never_read() -> void:
	_write("p/logo.dat", "0 l\n3 16 0 0 0 1 0 0 0 0 1\n")
	_write("parts/a.dat", "0 a\n1 16 0 0 0 1 0 0 0 1 0 0 0 1 logo.dat\n")
	assert_eq(_read("a.dat").get_triangle_count(), 0)


func test_model_with_submodels() -> void:
	var text: String = "0 FILE main.ldr\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n1 1 0 -24 0 1 0 0 0 1 0 0 0 1 sub.ldr\n0 FILE sub.ldr\n1 16 20 0 0 1 0 0 0 1 0 0 0 1 3005.dat\n"
	var parts: Array[Array] = BFLDrawReader.new([] as Array[BFLDrawSource]).read_model(text)
	assert_eq(parts.size(), 2)
	assert_eq(parts[1][0], "3005.dat")
	assert_eq(parts[1][1], 1, "color 16 takes the color of the parent")
	assert_almost_eq((parts[1][2] as Transform3D).origin, Vector3(0.4, 0.48, 0.0), Vector3.ONE * 0.0001)


func test_shipped_catalog_is_complete() -> void:
	var count: int = 0
	for group: String in BFParts.get_catalog():
		for id: String in BFParts.get_catalog()[group]:
			assert_not_null(BFParts.get_part(id), id)
			count += 1
	assert_gt(count, 300)
	var brick: BFPart = BFParts.get_part("3001")
	assert_almost_eq(brick.body.size, Vector3(1.6, 0.48, 0.8), Vector3.ONE * 0.001)
	assert_eq(brick.studs.size(), 8)
	assert_true(brick.is_solid)


func test_color_config() -> void:
	var table: Dictionary = BFBrickColors.parse_config("0 !COLOUR Trans_Red  CODE 36 VALUE #C91A09 EDGE #880000 ALPHA 128\n0 !COLOUR Main_Colour CODE 16 VALUE #7F7F7F EDGE #333333\n")
	assert_eq(table, {"36": ["Trans Red", "#C91A09", "transparent"]})
