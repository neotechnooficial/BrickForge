extends GutTest
## Props survive export and import. Damaged and hostile files are refused.

const FILE: String = "user://test_prop.bfprop"


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api


func after_each() -> void:
	DirAccess.remove_absolute(FILE)


func _make_prop() -> BFPropData:
	var prop: BFPropData = BFPropData.new()
	prop.id = &"lamp"
	prop.display_name = "Lamp"
	prop.bricks.add("3001", 4, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, 0.48, 0)))
	prop.bricks.add("3005", 14, Transform3D(Basis.IDENTITY, Vector3(0, 0.96, 0)), 1)
	var group: BFPropGroup = BFPropGroup.new()
	group.name = &"bulb"
	prop.groups = [group]
	var light: BFPropLight = BFPropLight.new()
	light.pattern = "cycle"
	light.color = Color.RED
	prop.lights = [light]
	prop.sockets[&"seat"] = Transform3D(Basis.IDENTITY, Vector3(1, 2, 3))
	prop.object_type = &"core.destructible"
	prop.properties = {&"kind": "silver", &"studs": 500, &"required": BFTagRequirement.all([&"magic"] as Array[StringName])}
	return prop


func test_round_trip() -> void:
	assert_eq(BFPropPackage.export_prop(_make_prop(), FILE), OK)
	var package: BFPropPackage = BFPropPackage.open(FILE)
	assert_eq(package.error, "")
	var copy: BFPropData = package.prop
	assert_eq(copy.id, &"lamp")
	assert_eq(copy.bricks.size(), 2)
	assert_eq(copy.bricks.get_part_id(1), "3005")
	assert_true(copy.bricks.get_transform(0).is_equal_approx(_make_prop().bricks.get_transform(0)))
	assert_eq(copy.groups[0].name, &"bulb")
	assert_eq(copy.lights[0].pattern, "cycle")
	assert_eq(copy.lights[0].color, Color.RED)
	assert_eq(copy.sockets[&"seat"].origin, Vector3(1, 2, 3))
	assert_eq(copy.properties[&"studs"], 500)
	assert_eq((copy.properties[&"required"] as BFTagRequirement).all_of, [&"magic"] as Array[StringName])


func test_custom_parts_travel_with_the_prop() -> void:
	var triangles: PackedVector3Array = BFMeshPart.parse_obj("v 0 0 0\nv 1 0 0\nv 1 1 0\nv 0 1 1\nf 1 2 3 4\n")
	assert_eq(triangles.size(), 6)
	var part: BFPart = BFMeshPart.make("mesh_test_part", "Test", triangles, Vector3i(2, 3, 1), true)
	assert_eq(part.studs.size(), 2)
	assert_almost_eq(part.body.size, Vector3(0.8, 0.48, 0.4), Vector3.ONE * 0.001)
	var copy: BFPart = BFPropPackage.decode_part(JSON.parse_string(JSON.stringify(BFPropPackage.encode_part(part))))
	assert_not_null(copy)
	assert_eq(copy.mesh.surface_get_array_len(0), part.mesh.surface_get_array_len(0))
	assert_eq(copy.studs.size(), 2)


func _write(entries: Dictionary) -> BFPropPackage:
	var zip: ZIPPacker = ZIPPacker.new()
	zip.open(FILE)
	for name: String in entries:
		zip.start_file(name)
		zip.write_file(str(entries[name]).to_utf8_buffer())
		zip.close_file()
	zip.close()
	return BFPropPackage.open(FILE)


func test_hostile_files_are_refused() -> void:
	assert_ne(_write({"../evil.gd": "x", "prop.json": "{}"}).error, "", "path traversal")
	assert_ne(_write({"prop.json": "[1,2"}).error, "", "broken JSON")
	assert_ne(_write({"prop.json": JSON.stringify({"format": "bfprop", "version": 99, "prop": {}})}).error, "", "newer version")
	var bricks: Dictionary = {"palette": {"$ps": ["../../x"]}, "part_index": {"$pi": [0]}, "colors": {"$pi": [1]}, "groups": {"$pi": [0]}, "transforms": {"$pf": [1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0]}}
	assert_ne(_write({"prop.json": JSON.stringify({"format": "bfprop", "version": 1, "prop": {"bricks": bricks}})}).error, "", "part name")
	bricks["palette"] = {"$ps": ["3001"]}
	bricks["part_index"] = {"$pi": [7]}
	assert_ne(_write({"prop.json": JSON.stringify({"format": "bfprop", "version": 1, "prop": {"bricks": bricks}})}).error, "", "index out of range")
	assert_ne(_write({"prop.json": JSON.stringify({"format": "bfprop", "version": 1, "prop": {}}), "parts/x.json": "{}"}).error, "", "damaged part")
	var file: FileAccess = FileAccess.open(FILE, FileAccess.WRITE)
	file.store_string("not a zip")
	file.close()
	assert_ne(BFPropPackage.open(FILE).error, "", "no zip")


func test_files_cannot_create_other_classes() -> void:
	assert_null(BFSafeData.decode({"$r": "GDScript", "values": {"source_code": "extends Node"}}))
	assert_null(BFSafeData.decode({"$r": "BFCharacterDef", "values": {}}))
	var target: BFPropData = BFPropData.new()
	BFSafeData.decode_into(target, {"display_name": 5.0, "script": "x", "resource_path": "res://x", "collision": "box", "groups": [1.0, "x"]})
	assert_eq(target.display_name, "", "wrong type is ignored")
	assert_eq(target.collision, "box")
	assert_eq(target.groups.size(), 0)
	assert_not_null(target.get_script())


func test_lamp_patterns() -> void:
	var light: BFPropLight = BFPropLight.new()
	light.pattern = "cycle"
	light.seconds = 10.0
	light.on_from = 0.5
	light.on_to = 0.6
	assert_eq(light.get_brightness(2.0), 0.0)
	assert_eq(light.get_brightness(5.5), 1.0)
	assert_eq(light.get_brightness(16.5), 0.0)


func test_ldraw_model_import() -> void:
	var model: BFModelImport = BFModelImport.new()
	model.read_text("0 Test\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n1 1 0 -24 0 1 0 0 0 1 0 0 0 1 3003.dat\n1 1 0 -24 0 1 0 0 0 1 0 0 0 1 nope123.dat\n")
	assert_eq(model.bricks.size(), 2)
	assert_eq(model.missing, PackedStringArray(["nope123.dat"]))
	assert_almost_eq(model.bricks.get_aabb().position.y, 0.0, 0.001)
	assert_almost_eq(model.bricks.get_brick_aabb(1).position.y, BF.BRICK, 0.01, "the second brick is on top")
