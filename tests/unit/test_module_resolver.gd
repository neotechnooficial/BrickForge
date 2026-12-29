extends GutTest


func _make(id: StringName, depends: Dictionary[StringName, String] = {}, conflicts: Array[StringName] = []) -> BFModuleManifest:
	var manifest: BFModuleManifest = BFModuleManifest.new()
	manifest.id = id
	manifest.version = "1.0.0"
	manifest.api_version = "^1.0"
	manifest.depends = depends
	manifest.conflicts = conflicts
	return manifest


func _ids(resolver: BFModuleResolver) -> Array[StringName]:
	var ids: Array[StringName] = []
	for manifest: BFModuleManifest in resolver.order:
		ids.append(manifest.id)
	return ids


func test_dependencies_load_first_and_order_is_stable() -> void:
	var a: BFModuleManifest = _make(&"t.a", {&"t.c": "*"})
	var b: BFModuleManifest = _make(&"t.b")
	var c: BFModuleManifest = _make(&"t.c", {&"t.b": "^1.0"})
	var expected: Array[StringName] = [&"t.b", &"t.c", &"t.a"]
	assert_eq(_ids(BFModuleResolver.resolve([a, b, c], "1.0.0")), expected)
	assert_eq(_ids(BFModuleResolver.resolve([c, a, b], "1.0.0")), expected)


func test_missing_dependency_also_rejects_dependents() -> void:
	var result: BFModuleResolver = BFModuleResolver.resolve(
		[_make(&"t.a", {&"t.b": "*"}), _make(&"t.b", {&"t.gone": "*"}), _make(&"t.ok")], "1.0.0")
	assert_eq(_ids(result), [&"t.ok"] as Array[StringName])
	assert_true(result.errors.has(&"t.a"))
	assert_string_contains(result.errors[&"t.b"][0], "t.gone")


func test_dependency_version() -> void:
	var result: BFModuleResolver = BFModuleResolver.resolve([_make(&"t.a", {&"t.b": "^2.0"}), _make(&"t.b")], "1.0.0")
	assert_eq(_ids(result), [&"t.b"] as Array[StringName])


func test_loop_is_reported() -> void:
	var result: BFModuleResolver = BFModuleResolver.resolve(
		[_make(&"t.a", {&"t.b": "*"}), _make(&"t.b", {&"t.a": "*"}), _make(&"t.ok")], "1.0.0")
	assert_eq(_ids(result), [&"t.ok"] as Array[StringName])
	assert_string_contains(result.errors[&"t.a"][0], "loop")


func test_conflict_disables_the_declaring_module() -> void:
	var result: BFModuleResolver = BFModuleResolver.resolve([_make(&"t.a", {}, [&"t.b"]), _make(&"t.b")], "1.0.0")
	assert_eq(_ids(result), [&"t.b"] as Array[StringName])


func test_wrong_api_version() -> void:
	var result: BFModuleResolver = BFModuleResolver.resolve([_make(&"t.a")], "2.0.0")
	assert_true(result.order.is_empty())
	assert_string_contains(result.errors[&"t.a"][0], "API")


func test_duplicate_id_keeps_the_first() -> void:
	var first: BFModuleManifest = _make(&"t.a")
	var result: BFModuleResolver = BFModuleResolver.resolve([first, _make(&"t.a")], "1.0.0")
	assert_eq(result.order.size(), 1)
	assert_same(result.order[0], first)
	assert_true(result.errors.has(&"t.a"))
