extends GutTest
## Painting with the mouse, exact positions and the free camera.

var _prop_page: BFPropPage
var _page: BFCharacterPage


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api


func after_each() -> void:
	BFTestLevel.forget([&"t_painted"] as Array[StringName])
	for file: String in DirAccess.get_files_at("user://test_characters"):
		DirAccess.remove_absolute("user://test_characters/" + file)


func _open_props() -> void:
	_prop_page = BFPropPage.new()
	_prop_page.size = Vector2(1400, 800)
	add_child_autofree(_prop_page)
	_prop_page.tool.add_brick("3001", 15, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.48, 0.0)))
	await wait_process_frames(3)
	_prop_page.view.yaw = 0.0
	_prop_page.view.pitch = 0.2
	_prop_page.view.focus_on(_prop_page.prop.bricks.get_aabb())


func _stroke(brush: BFPaintBrush, view: BFEditor3DView, from: Vector3, to: Vector3) -> void:
	brush.press(view, view.to_screen(from))
	brush.drag(view.to_screen(to))
	brush.release()


func test_paint_a_brick() -> void:
	await _open_props()
	var tool: BFBrickTool = _prop_page.tool
	var bricks: BFBrickSet = _prop_page.prop.bricks
	tool.set_mode(BFBrickTool.Mode.DRAW)
	tool.brush.set_color(Color.RED)
	_stroke(tool.brush, _prop_page.view, Vector3(-0.5, 0.24, 0.4), Vector3(0.5, 0.24, 0.4))
	var paint: BFBrickPaint = bricks.get_paint(0)
	assert_not_null(paint)
	assert_eq(paint.sides.keys(), [&"front"] as Array[StringName])
	assert_eq(paint.sides[&"front"].layers[0].lines.size(), 1, "one unbroken line")
	tool.brush.set_tool(BFPaintBrush.Tool.BUCKET)
	tool.brush.set_color(Color.BLUE)
	_stroke(tool.brush, _prop_page.view, Vector3(0.0, 0.05, 0.4), Vector3(0.0, 0.05, 0.4))
	assert_eq(bricks.get_paint(0).sides[&"front"].layers[1].shape, "fill")
	tool.brush.set_tool(BFPaintBrush.Tool.PICK)
	tool.brush.press(_prop_page.view, _prop_page.view.to_screen(Vector3(0.2, 0.24, 0.4)))
	assert_eq(tool.brush.color, Color.RED)
	_prop_page.history.undo()
	_prop_page.history.undo()
	assert_null(bricks.get_paint(0))
	_prop_page.history.redo()
	assert_not_null(bricks.get_paint(0))
	tool.clear_paint()
	assert_null(bricks.get_paint(0))
	assert_engine_error_count(0)


func test_exact_position() -> void:
	await _open_props()
	var tool: BFBrickTool = _prop_page.tool
	tool.select(PackedInt32Array([0]))
	var fields: Array[SpinBox] = _prop_page.workshop._position_fields
	assert_almost_eq(fields[1].value, 0.0, 0.001, "on the ground")
	fields[0].value = 1.234
	fields[1].value = 0.5
	assert_almost_eq(tool.get_position().x, 1.234, 0.0011)
	assert_almost_eq(tool.get_position().y, 0.5, 0.0011)
	tool.move_selection(Vector3(0.0, 0.0, 2.0))
	assert_almost_eq(fields[2].value, 2.0, 0.0011, "the fields follow the mouse and the keys")
	for step: int in 3:
		_prop_page.history.undo()
	assert_almost_eq(tool.get_position().x, 0.0, 0.0011)


func test_free_camera() -> void:
	await _open_props()
	var view: BFEditor3DView = _prop_page.view
	var before: Transform3D = view.camera.transform
	view.set_free(true)
	assert_eq(view.camera.transform, before, "switching does not move the camera")
	view.fly(Vector3.FORWARD, 0.5)
	assert_almost_eq(view.camera.position.distance_to(before.origin), view.fly_speed * 0.5, 0.01)
	var place: Vector3 = view.camera.position
	var press: InputEventMouseButton = InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_RIGHT
	press.pressed = true
	view._gui_input(press)
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.relative = Vector2(200, 40)
	view._gui_input(motion)
	assert_almost_eq(view.camera.position, place, Vector3.ONE * 0.001, "it looks around on the spot")
	assert_ne(view.camera.basis, before.basis)
	place = view.camera.position
	view.set_free(false)
	assert_almost_eq(view.camera.position, place, Vector3.ONE * 0.001)


func _open_character() -> void:
	BF.api.save.new_game(0)
	_page = BFCharacterPage.new()
	_page.size = Vector2(1500, 850)
	add_child_autofree(_page)
	_page.folder = "user://test_characters"
	_page.create("T Painted")
	_page._tabs.current_tab = 1
	await wait_process_frames(4)


func _place_of(part: StringName, offset: Vector3) -> Vector3:
	return _page.stage.get_paint_parts()[part].node.global_transform * offset


func test_paint_all_around_a_figure() -> void:
	await _open_character()
	var brush: BFPaintBrush = _page.prints.brush
	var view: BFEditor3DView = _page.stage.view
	assert_eq(_page.stage.brush, brush)
	brush.set_tool(BFPaintBrush.Tool.PEN)
	view.yaw = PI
	view.pitch = 0.0
	view.update_camera()
	_stroke(brush, view, _place_of(&"head", Vector3(-0.1, 0.25, -0.24)), _place_of(&"head", Vector3(0.1, 0.25, -0.24)))
	await wait_process_frames(3)
	var look: BFFigureAppearance = _page.get_look()
	assert_not_null(look.face_art, "the back of the head")
	var line: PackedVector2Array = look.face_art.layers[0].lines[0]
	assert_true(line[0].x > 1.0 or line[0].x < 0.0, "far away from the face")
	assert_gt(look.face_art.layers[0].lines.size(), 1, "cut at the seam behind the head")
	for part: PackedVector2Array in look.face_art.layers[0].lines:
		assert_lt(absf(part[0].x - part[-1].x), 1.0, "The line must not run over the face.")
	_stroke(brush, view, _place_of(&"right_leg", Vector3(-0.2, -0.2, -0.2)), _place_of(&"right_leg", Vector3(-0.2, -0.4, -0.2)))
	await wait_process_frames(3)
	assert_true(_page.get_look().paint.has("right_leg/back"), str(_page.get_look().paint.keys()))
	view.yaw = PI * 0.5
	view.update_camera()
	brush.mirror = true
	brush.set_tool(BFPaintBrush.Tool.BUCKET)
	_stroke(brush, view, _place_of(&"left_arm", Vector3(0.1, -0.1, 0.0)), Vector3.ZERO)
	await wait_process_frames(3)
	var keys: Array = _page.get_look().paint.keys()
	assert_true("left_arm/left" in keys and "right_arm/right" in keys, "both arms: %s" % [keys])
	assert_true(_page.save())
	var stored: BFCharacterDef = ResourceLoader.load("user://test_characters/t_painted.tres", "", ResourceLoader.CACHE_MODE_IGNORE) as BFCharacterDef
	assert_eq(stored.appearance.paint.size(), _page.get_look().paint.size())
	_page.clear_paint()
	assert_eq(_page.get_look().paint.size(), 0)
	assert_null(_page.get_look().face_art)
	_page.history.undo()
	assert_not_null(_page.get_look().face_art)
	assert_engine_error_count(0)


func test_click_chooses_the_part() -> void:
	await _open_character()
	_page.prints.brush.set_tool(BFPaintBrush.Tool.NONE)
	_page.stage.part_clicked.emit(&"left_arm", &"left")
	await wait_process_frames(3)
	_page.prints.add_shape("star")
	assert_true(_page.get_look().paint.has("left_arm/left"))
	_page.history.undo()
	assert_eq(_page.get_look().paint.size(), 0)


func test_picture_stays_while_drawing() -> void:
	# A canvas shows white when nobody keeps the picture that it draws.
	var editor: BFPrintEditor = BFPrintEditor.new()
	add_child_autofree(editor)
	editor.edit(null, Color.YELLOW, [])
	editor.set_pen(true)
	editor.press(Vector2(0.2, 0.2))
	for step: int in 4:
		editor.drag(Vector2(0.2 + step * 0.1, 0.5))
		await get_tree().process_frame
		await get_tree().process_frame
		assert_not_null(editor._stroke_texture)
	editor.release()
	assert_eq(editor.art.layers.size(), 1)
