extends GutTest


func before_all() -> void:
	BF.api = (BFKernel as BFKernelService).api
	BF.api.hud.register_source(&"test", func(index: int) -> Variant:
		return {"studs": 1234567, "half": 0.5, "on": true, "off": false, "seconds": 75.0, "list": [{"a": 4}], "map": {"x.y": 9}, "who": index})


func test_paths() -> void:
	assert_eq(BFBinding.read("test.studs"), 1234567)
	assert_eq(BFBinding.read("test.list[0].a"), 4)
	assert_eq(BFBinding.read("test.map[x.y]"), 9)
	assert_eq(BFBinding.read("test.who", 1), 1)
	assert_null(BFBinding.read("test.nothing.more"))
	assert_null(BFBinding.read("unknown.value"))


func test_text() -> void:
	assert_eq(BFBinding.fill("{test.studs|number} studs, {test.half|percent}, {test.seconds|time}"), "1,234,567 studs, 50%, 1:15")
	assert_eq(BFBinding.group_digits(-1000), "-1,000")


func test_conditions() -> void:
	for truth: String in ["", "test.on", "!test.off", "test.half < 1", "test.half >= 0.5", "test.studs != 5", "test.on == true"]:
		assert_true(BFBinding.check(truth), truth)
	for lie: String in ["test.off", "!test.on", "test.half > 1", "test.missing", "test.missing > 0"]:
		assert_false(BFBinding.check(lie), lie)


func test_widget_placement() -> void:
	var data: BFWidgetData = BFWidgetData.make(&"core.label", "x", BFWidgetData.Anchor.BOTTOM_RIGHT, Vector2(10, 20), Vector2(100, 50))
	assert_eq(data.get_rect_in(Vector2(1000, 500)), Rect2(890, 430, 100, 50))
	data.anchor = BFWidgetData.Anchor.TOP
	assert_eq(data.get_rect_in(Vector2(1000, 500)), Rect2(460, 20, 100, 50))
