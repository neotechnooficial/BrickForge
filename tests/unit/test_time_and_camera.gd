extends GutTest


func after_each() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0


func test_pause_needs_every_reason_resumed() -> void:
	var time: BFTimeService = add_child_autofree(BFTimeService.new())
	time.pause(&"menu")
	time.pause(&"cutscene")
	time.resume(&"menu")
	assert_true(get_tree().paused)
	time.resume(&"cutscene")
	assert_false(get_tree().paused)


func test_group_scale() -> void:
	var time: BFTimeService = add_child_autofree(BFTimeService.new())
	time.set_group_scale(&"enemies", 0.0)
	assert_eq(time.scaled_delta(&"enemies", 0.5), 0.0)
	assert_eq(time.scaled_delta(&"players", 0.5), 0.5)


func test_slow_motion_ends() -> void:
	var time: BFTimeService = add_child_autofree(BFTimeService.new())
	time.slow_motion(0.1, 0.05)
	assert_almost_eq(Engine.time_scale, 0.1, 0.001)
	OS.delay_msec(70)
	time._process(0.0)
	assert_eq(Engine.time_scale, 1.0)


func test_camera_follows_and_survives_freed_targets() -> void:
	var service: BFCameraService = add_child_autofree(BFCameraService.new())
	var camera: Camera3D = add_child_autofree(Camera3D.new())
	var target: Node3D = add_child_autofree(Node3D.new())
	var doomed: Node3D = Node3D.new()
	add_child(doomed)
	service.attach(camera)
	service.add_target(target)
	service.add_target(doomed)
	doomed.free()
	target.global_position = Vector3(10, 0, 0)
	for step: int in 200:
		service.update_camera(0.05)
	assert_almost_eq(camera.global_position, Vector3(10, 5, 8), Vector3.ONE * 0.01)
	assert_gt(camera.global_basis.z.dot(Vector3(0, 5, 8).normalized()), 0.99, "looks at the target")


func test_camera_look_handles_vertical_view() -> void:
	assert_true(BFCameraMode.look(Vector3.UP * 5.0, Vector3.ZERO).is_finite())
	assert_true(BFCameraMode.look(Vector3.ZERO, Vector3.ZERO).is_finite())
