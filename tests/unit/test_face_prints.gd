extends GutTest
## Faces lie on the head, also when they are a full picture.


func _image(color: Color) -> BFPrintLayer:
	var layer: BFPrintLayer = BFPrintLayer.new()
	layer.shape = "image"
	layer.image = ImageTexture.create_from_image(_filled(color))
	return layer


func _filled(color: Color) -> Image:
	var image: Image = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	image.fill(color)
	return image


func _get_head_radius(height: float) -> float:
	var side: Array[Vector2] = BFFigurePrints.HEAD_SIDE
	for index: int in side.size() - 1:
		if height <= side[index + 1].y:
			return lerpf(side[index].x, side[index + 1].x, inverse_lerp(side[index].y, side[index + 1].y, height))
	return side[-1].x


func test_outline_matches_the_head_part() -> void:
	var widest: Dictionary[float, float] = {}
	var head: ArrayMesh = BFParts.get_part("3626c").mesh
	for surface: int in head.get_surface_count():
		for point: Vector3 in head.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
			var height: float = snappedf(point.y + 0.48, 0.002)
			widest[height] = maxf(widest.get(height, 0.0), Vector2(point.x, point.z).length())
	for place: Vector2 in BFFigurePrints.HEAD_SIDE:
		assert_almost_eq(float(widest.get(snappedf(place.y, 0.002), 0.0)), place.x, 0.001)


func test_face_stays_on_the_head() -> void:
	var face: MeshInstance3D = autofree(BFFigurePrints.make_on_head(ImageTexture.create_from_image(_filled(Color.RED)), 0.003)) as MeshInstance3D
	var points: PackedVector3Array = face.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert_gt(points.size(), 0)
	var farthest: float = 0.0
	for point: Vector3 in points:
		farthest = maxf(farthest, absf(Vector2(point.x, point.z).length() - _get_head_radius(point.y)))
	assert_lt(farthest, 0.008, "The face print sticks out of the head.")


func test_images_have_no_dark_border() -> void:
	var art: BFPrintArt = BFPrintArt.new()
	art.layers = [_image(Color.WHITE)] as Array[BFPrintLayer]
	art.layers[0].size = Vector2(0.5, 0.5)
	var picture: Image = art.get_texture(64).get_image()
	var beside: Color = picture.get_pixel(15, 32)
	assert_eq(beside.a, 0.0)
	assert_gt(beside.r, 0.9, "Black next to the picture would show as a dark line.")


func test_face_none_is_empty() -> void:
	var texture: Texture2D = BFFigurePrints.get_face("none", Color.RED)
	assert_not_null(texture)
	assert_true(texture.get_image().is_invisible())
