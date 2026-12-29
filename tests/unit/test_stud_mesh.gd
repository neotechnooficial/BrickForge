extends GutTest
## Studs look like round 1 x 1 plates and keep the colors of the settings.


func test_shape_is_the_round_plate() -> void:
	var box: AABB = BFStudKind.get_mesh().get_aabb()
	assert_almost_eq(box.size, Vector3(0.4, 0.24, 0.4), Vector3.ONE * 0.01)
	assert_almost_eq(box.get_center(), Vector3.ZERO, Vector3.ONE * 0.001, "it turns around its middle")


func test_colors_come_from_the_settings() -> void:
	BF.api = (BFKernel as BFKernelService).api
	var economy: BFEconomy = BF.service(&"economy")
	var before: Array[Array] = economy.stud_kinds
	economy.stud_kinds = [[&"pink", 50, Color.HOT_PINK], [&"green", 5, Color.LIME_GREEN]]
	var field: BFStudField = BFStudField.new(null)
	field.set_physics_process(false)
	add_child_autofree(field)
	field.set_physics_process(false)
	economy.stud_kinds = before
	for index: int in 2:
		var node: MultiMeshInstance3D = field.get_child(index) as MultiMeshInstance3D
		assert_eq(node.multimesh.mesh, BFStudKind.get_mesh())
		assert_eq((node.material_override as StandardMaterial3D).albedo_color, [Color.HOT_PINK, Color.LIME_GREEN][index])
