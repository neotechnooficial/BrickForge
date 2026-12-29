extends GutTest


func test_brick_set_round_trip() -> void:
	var bricks: BFBrickSet = BFBrickSet.new()
	var place: Transform3D = Transform3D(Basis(Vector3.UP, 0.5), Vector3(1, 2, 3))
	bricks.add("3001", 4, Transform3D.IDENTITY)
	bricks.add("3005", 1, place, 2)
	bricks.add("3001", 2, Transform3D.IDENTITY)
	assert_eq(bricks.palette.size(), 2)
	assert_almost_eq(bricks.get_transform(1).origin, place.origin, Vector3.ONE * 0.0001)
	assert_eq(bricks.get_group_indices(2), PackedInt32Array([1]))
	bricks.remove(0)
	assert_eq(bricks.get_part_id(0), "3005")
	assert_almost_eq(bricks.get_transform(0).origin, place.origin, Vector3.ONE * 0.0001)


func test_direct_colors() -> void:
	assert_eq(BFBrickColors.get_color(BFBrickSet.direct_color(Color("12ab9f"))).to_html(false), "12ab9f")


func test_covered_studs_are_removed() -> void:
	var single: BFBrickSet = BFBrickSet.new()
	single.add("3003", 4, Transform3D(Basis.IDENTITY, Vector3(0, 0.48, 0)))
	var stack: BFBrickSet = single.copy()
	stack.add("3003", 4, Transform3D(Basis.IDENTITY, Vector3(0, 0.96, 0)))
	var one: int = _count(single)
	assert_gt(one, 0)
	# Two bricks, but only the studs of the upper one.
	assert_lt(_count(stack), one * 2 - 3 * BFBrickBaker.STUD_SIDES * 3 * 3)


func _count(bricks: BFBrickSet) -> int:
	var mesh: ArrayMesh = BFBrickBaker.bake(bricks)[0][0]
	return (mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size()


func test_filler_fills_the_box() -> void:
	for size: Vector3 in [Vector3(1.6, 1.44, 0.8), Vector3(0.4, 0.96, 2.8), Vector3(1.2, 0.64, 1.2)]:
		var bricks: BFBrickSet = BFBrickFiller.fill(size, Color.RED)
		assert_almost_eq(bricks.get_aabb().size, size, Vector3.ONE * 0.01)
		assert_almost_eq(bricks.get_aabb().position, Vector3(-size.x * 0.5, 0.0, -size.z * 0.5), Vector3.ONE * 0.01)
		var volume: float = 0.0
		for index: int in bricks.size():
			volume += bricks.get_brick_aabb(index).get_volume()
		assert_almost_eq(volume, size.x * size.y * size.z, 0.02, "no gaps and no overlaps")


func test_moving_groups() -> void:
	var prop: BFPropData = BFPropData.new()
	prop.bricks.add("3001", 4, Transform3D.IDENTITY)
	prop.bricks.add("3010", 1, Transform3D(Basis.IDENTITY, Vector3(0, 0.48, 0)), 1)
	var door: BFPropGroup = BFPropGroup.new()
	door.name = &"door"
	door.pivot = Vector3(-0.8, 0.48, 0)
	prop.groups = [door]
	var visual: BFPropVisual = BFPropVisual.create(prop)
	add_child_autofree(visual)
	visual.move_group(&"door", true)
	for step: int in 30:
		visual._process(0.05)
	assert_almost_eq(visual.group_nodes[0].rotation.y, PI * 0.5, 0.01)
