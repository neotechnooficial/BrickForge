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
