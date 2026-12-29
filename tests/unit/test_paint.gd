extends GutTest
## Paint on the surface of parts, the bucket and the eraser, and paint in brick sets.


func _line(color: Color, points: Array[Vector2], width: float = 0.1) -> BFPrintLayer:
	var layer: BFPrintLayer = BFPrintLayer.new()
	layer.shape = "drawing"
	layer.outline = color
	layer.outline_width = width
	layer.lines = [PackedVector2Array(points)] as Array[PackedVector2Array]
	return layer


func _art(layer: BFPrintLayer) -> BFPrintArt:
	return BFPrintArt.new().with_layer(layer)


func test_every_side_of_a_brick_is_found() -> void:
	var surface: BFPaintSurface = BFPaintSurface.for_part(BFParts.get_part("3001"))
	# Faces inside of bricks are not part of the model, so many have no bottom.
	assert_between(surface.sides.size(), 5, 6)
	var middle: Vector3 = Vector3(0.05, -0.24, 0.07)
	for id: StringName in surface.sides:
		var out: Vector3 = BFPaintSurface.AXES[id][2]
		var hit: BFPaintSurface.Hit = surface.cast(middle + out * 5.0, -out)
		if id == &"bottom" and hit == null:
			continue
		assert_eq(hit.side.id, id)
		assert_true(hit.side.area.has_point(hit.unit), "%s %s" % [id, hit.unit])


func test_paint_lies_on_the_real_legs() -> void:
	# A flat sheet in front of the legs looked like a mask.
	var part: BFPart = BFParts.get_part("3816b")
	var surface: BFPaintSurface = BFPaintSurface.for_part(part)
	for point: Vector3 in surface.get_arrays(&"front")[Mesh.ARRAY_VERTEX] as PackedVector3Array:
		var nearest: float = INF
		for other: Vector3 in part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
			nearest = minf(nearest, point.distance_to(other))
		assert_lt(nearest, 0.002)
		if nearest >= 0.002:
			return


func test_brush_reaches_around_an_edge() -> void:
	var surface: BFPaintSurface = BFPaintSurface.for_part(BFParts.get_part("3001"))
	var hit: BFPaintSurface.Hit = surface.cast(Vector3(0.79, -0.24, 5.0), Vector3.FORWARD)
	var names: Array = surface.find_touched(hit, 0.05).map(func(touched: Array) -> StringName: return (touched[0] as BFPaintSurface.PaintSide).id)
	assert_true(&"front" in names and &"left" in names, str(names))
	assert_false(&"back" in names)


func test_studs_belong_to_the_top() -> void:
	for surface: BFPaintSurface in [BFPaintSurface.for_part(BFParts.get_part("3001")), BFPaintSurface.for_baked(BFParts.get_part("3001"), BFBrickBaker._get_stud_mesh())] as Array[BFPaintSurface]:
		for point: Vector3 in surface.get_arrays(&"front")[Mesh.ARRAY_VERTEX] as PackedVector3Array:
			if point.y > 0.01:
				fail_test("A stud is on the front.")
				return
	pass_test("Studs are painted from above.")


func test_paint_in_a_hole_stays_there() -> void:
	# The back of the legs has two holes. Their walls look to the side, like the outside of the leg.
	var surface: BFPaintSurface = BFPaintSurface.for_part(BFParts.get_part("3817b"))
	for point: Vector3 in surface.get_arrays(&"left")[Mesh.ARRAY_VERTEX] as PackedVector3Array:
		if point.x < 0.3 and point.y < -0.1:
			fail_test("A wall inside of the leg is on the outer side: %s" % point)
			return
	pass_test("Only the outside is there.")


func test_eraser_removes_paint() -> void:
	var line: BFPrintLayer = _line(Color.RED, [Vector2(0.1, 0.5), Vector2(0.9, 0.5)])
	var eraser: BFPrintLayer = _line(Color.BLACK, [Vector2(0.5, 0.1), Vector2(0.5, 0.9)])
	eraser.erase = true
	var picture: Image = _art(line).with_layer(eraser).render(100)
	assert_gt(picture.get_pixel(25, 50).a, 0.9)
	assert_eq(picture.get_pixel(50, 50).a, 0.0)
	assert_gt(picture.get_pixel(75, 50).a, 0.9)


func test_bucket_stops_at_a_line() -> void:
	var area: Rect2 = Rect2(-0.5, 0.0, 2.0, 1.0)
	var art: BFPrintArt = _art(_line(Color.BLACK, [Vector2(0.5, -0.1), Vector2(0.5, 1.1)], 0.05))
	var picture: Image = BFPaintFill.compose(Color.WHITE, [], art, 100, area)
	assert_eq(picture.get_size(), Vector2i(200, 100))
	var layer: BFPrintLayer = BFPaintFill.make_layer(picture, Vector2(0.0, 0.5), area, Color.RED)
	var filled: Image = art.with_layer(layer).render(100, area)
	assert_eq(filled.get_pixel(10, 10), Color.RED)
	assert_eq(filled.get_pixel(90, 95), Color.RED)
	assert_eq(filled.get_pixel(150, 50).a, 0.0, "the other side of the line stays empty")
	assert_eq(filled.get_pixel(100, 50), Color.BLACK)
	var again: Image = BFPaintFill.compose(Color.WHITE, [], art.with_layer(layer), 100, area)
	assert_null(BFPaintFill.make_layer(again, Vector2(0.0, 0.5), area, Color.RED))


func test_paint_follows_its_brick() -> void:
	var bricks: BFBrickSet = BFBrickSet.new()
	for index: int in 4:
		bricks.add("3005", 4, Transform3D(Basis.IDENTITY, Vector3(index, 0.48, 0.0)))
	var red: BFBrickPaint = BFBrickPaint.with_art(null, &"front", _art(_line(Color.RED, [Vector2(0.5, 0.5)])))
	var blue: BFBrickPaint = BFBrickPaint.with_art(null, &"top", _art(_line(Color.BLUE, [Vector2(0.5, 0.5)])))
	bricks.set_paint(1, red)
	bricks.set_paint(3, blue)
	bricks.set_paint(2, blue)
	assert_eq(bricks.paint_list.size(), 2, "equal paint is stored once")
	bricks.remove(0)
	assert_eq(bricks.get_paint(0), red)
	assert_eq(bricks.get_paint(2), blue)
	var both: BFBrickSet = BFBrickSet.new()
	both.append_set(bricks.pick(PackedInt32Array([2, 0])))
	assert_eq(both.get_paint(0), blue)
	assert_eq(both.get_paint(1), red)
	bricks.set_paint(0, null)
	assert_eq(bricks.paint_list.size(), 1, "unused paint is forgotten")
	assert_eq(bricks.get_paint(2), blue)
	var baked: Array[Array] = BFBrickBaker.bake(both)
	assert_eq(baked.size(), 2)
	assert_eq((baked[1][0] as ArrayMesh).get_surface_count(), 2)


func test_painted_prop_as_a_package() -> void:
	var prop: BFPropData = BFPropData.new()
	prop.id = &"t_painted"
	prop.bricks.add("3005", 4, Transform3D.IDENTITY)
	var fill: BFPrintLayer = BFPrintLayer.new()
	fill.shape = "fill"
	fill.rects = PackedFloat32Array([0.0, 0.0, 0.5, 0.5])
	prop.bricks.set_paint(0, BFBrickPaint.with_art(null, &"front", _art(_line(Color.RED, [Vector2(0.25, 0.5), Vector2(0.75, 0.5)])).with_layer(fill)))
	var path: String = "user://t_painted.bfprop"
	assert_eq(BFPropPackage.export_prop(prop, path), OK)
	var package: BFPropPackage = BFPropPackage.open(path)
	assert_eq(package.error, "")
	var layers: Array[BFPrintLayer] = package.prop.bricks.get_paint(0).sides[&"front"].layers
	assert_eq(layers[0].lines, [PackedVector2Array([Vector2(0.25, 0.5), Vector2(0.75, 0.5)])] as Array[PackedVector2Array])
	assert_eq(layers[1].rects, fill.rects)
	DirAccess.remove_absolute(path)


func test_damaged_paint_is_refused() -> void:
	var bricks: BFBrickSet = BFBrickSet.new()
	bricks.add("3005", 4, Transform3D.IDENTITY)
	bricks.paints = PackedInt32Array([7])
	assert_ne(BFPropPackage.check_bricks(bricks), "")
	var paint: BFBrickPaint = BFBrickPaint.new()
	BFSafeData.decode_into(paint, {"sides": {"$d": [[{"$n": "front"}, {"$r": "BFPropLight", "values": {}}], [{"$n": "top"}, {"$r": "BFPrintArt", "values": {}}]]}})
	assert_eq(paint.sides.keys(), [&"top"] as Array[StringName], "only pictures are accepted")
