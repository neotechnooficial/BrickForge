extends GutTest
## Snapping and brick editing, without any mouse.

var _tool: BFBrickTool
var _view: BFEditor3DView


func before_each() -> void:
	_view = BFEditor3DView.new()
	_view.size = Vector2(800, 600)
	add_child_autofree(_view)
	_tool = BFBrickTool.new()
	add_child_autofree(_tool)
	_tool.setup(BFBrickSet.new(), BFEditHistory.new(), _view)


func _hit(point: Vector3, normal: Vector3 = Vector3.UP, brick: int = -1) -> BFBrickPicker.Hit:
	var hit: BFBrickPicker.Hit = BFBrickPicker.Hit.new()
	hit.point = point
	hit.normal = normal
	hit.brick = brick
	return hit


func _place(part: String, hit: BFBrickPicker.Hit, turn: Basis = Basis.IDENTITY) -> AABB:
	var place: Transform3D = BFBrickSnap.place(BFParts.get_part(part).body, turn, hit, _tool.bricks)
	_tool.add_brick(part, 4, place)
	return _tool.bricks.get_brick_aabb(_tool.bricks.size() - 1)


func test_ground_uses_the_stud_grid() -> void:
	var box: AABB = _place("3001", _hit(Vector3(0.13, 0.0, 0.31)))
	assert_almost_eq(box.position.y, 0.0, 0.001)
	assert_almost_eq(fposmod(box.position.x + 0.0001, BF.STUD), 0.0, 0.002)
	assert_almost_eq(fposmod(box.position.z + 0.0001, BF.STUD), 0.0, 0.002)


func test_bricks_click_onto_studs() -> void:
	var lower: AABB = _place("3001", _hit(Vector3.ZERO))
	var upper: AABB = _place("3003", _hit(Vector3(0.05, lower.end.y, 0.02), Vector3.UP, 0))
	assert_almost_eq(upper.position.y, lower.end.y, 0.001, "sits on top")
	assert_almost_eq(fposmod(upper.position.x - lower.position.x + 0.0001, BF.STUD), 0.0, 0.002, "same grid")
	assert_true(_tool.picker.find_overlaps(upper).size() == 1, "touches only itself")


func test_studs_on_the_side_work_too() -> void:
	# Brick 1 x 1 with a stud on one side.
	var part: BFPart = BFParts.get_part("87087")
	if part == null:
		pass_test("part is not in the catalog")
		return
	_place("87087", _hit(Vector3.ZERO))
	var side: Variant = null
	for stud: Transform3D in part.studs:
		if absf(stud.basis.y.y) < 0.1:
			side = _tool.bricks.get_transform(0) * stud
	assert_not_null(side)
	var place: Transform3D = side
	var out: Vector3 = place.basis.y.normalized()
	var box: AABB = _place("3024", _hit(place.origin, out, 0))
	var middle: Vector3 = box.get_center() - place.origin
	assert_almost_eq(middle.dot(out), BF.PLATE * 0.5, 0.01, "plate stands out sideways")
	assert_almost_eq((middle - out * middle.dot(out)).length(), 0.0, 0.01, "centered on the stud")


func test_ray_finds_the_closest_brick() -> void:
	_place("3001", _hit(Vector3.ZERO))
	_place("3001", _hit(Vector3(0, 0, -4)))
	var hit: BFBrickPicker.Hit = _tool.picker.cast(Vector3(0.1, 0.2, 5.0), Vector3.FORWARD)
	assert_eq(hit.brick, 0)
	assert_almost_eq(hit.normal, Vector3.BACK, Vector3.ONE * 0.01)
	assert_null(_tool.picker.cast(Vector3(50, 50, 50), Vector3.UP))


func test_edits_can_be_undone() -> void:
	_place("3001", _hit(Vector3.ZERO))
	_place("3003", _hit(Vector3(3, 0, 0)))
	_tool.select(PackedInt32Array([1]))
	var before: Transform3D = _tool.bricks.get_transform(1)
	_tool.move_selection(Vector3(BF.STUD, 0, 0))
	_tool.rotate_selection(Vector3.UP, PI * 0.5)
	_tool.paint(_tool.selection, 1)
	_tool.delete_selection()
	assert_eq(_tool.bricks.size(), 1)
	for index: int in 4:
		_tool.history.undo()
	assert_eq(_tool.bricks.size(), 2)
	assert_eq(_tool.bricks.colors[1], 4)
	assert_true(_tool.bricks.get_transform(1).is_equal_approx(before))
	for index: int in 4:
		_tool.history.redo()
	assert_eq(_tool.bricks.size(), 1)


func test_copy_mirror_repeat_and_groups() -> void:
	_tool.add_brick("3001", 4, Transform3D(Basis.IDENTITY, Vector3(2.0, 0.48, 0)))
	_tool.select(PackedInt32Array([0]))
	_tool.mirror_selection()
	assert_almost_eq(_tool.bricks.get_brick_aabb(1).get_center().x, -2.0, 0.001)
	_tool.select(PackedInt32Array([0, 1]))
	_tool.cluster_selection(true)
	_tool.select(PackedInt32Array([1]))
	assert_eq(_tool.selection.size(), 2, "a group is selected together")
	_tool.repeat_selection(Vector3(0, 0, 1.6), 3)
	assert_eq(_tool.bricks.size(), 8)
	_tool.copy()
	assert_eq(BFBrickTool.clipboard.size(), 2)
	_tool.fill(AABB(Vector3(-2, 0, 5), Vector3(4.0, 0.96, 0.8)), Color.RED)
	assert_gt(_tool.bricks.size(), 10)


func test_property_panel_makes_copies() -> void:
	var panel: BFPropertyPanel = BFPropertyPanel.new()
	add_child_autofree(panel)
	var target: BFCharacterDef = BFCharacterDef.new()
	panel.show_object(target)
	assert_gt(panel.get_child_count(), 15)
	assert_eq(BFPropertyPanel.get_docs(target.get_script() as Script)["max_hearts"] if BFPropertyPanel.get_docs(target.get_script() as Script).has("max_hearts") else "", "")
	assert_string_contains(str(BFPropertyPanel.get_docs(target.get_script() as Script)["melee_damage"]), "half hearts")
	var info: Dictionary = BFPropertyPanel._element_info({"name": "x", "hint_string": "24/17:BFAbility"})
	assert_eq(info["type"], TYPE_OBJECT)
	assert_eq(info["hint_string"], "BFAbility")


func test_preview_is_red_only_when_bricks_overlap() -> void:
	_place("3001", _hit(Vector3.ZERO))
	_tool.set_part("3001")
	_tool._last_hit = _hit(Vector3.ZERO)
	_tool._update_ghost()
	assert_gt(_count_ghost_lines(), 0, "inside another brick")
	_tool._last_hit = _hit(Vector3(4.0, 0.0, 4.0))
	_tool._update_ghost()
	assert_eq(_count_ghost_lines(), 0, "free place")
	assert_engine_error_count(0)


func _count_ghost_lines() -> int:
	var node: MeshInstance3D = _view._lines.get(&"ghost")
	return node.mesh.get_surface_count() if node != null and node.mesh != null else 0
