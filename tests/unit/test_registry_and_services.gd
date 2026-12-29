extends GutTest

var _registry: BFRegistryService


func before_each() -> void:
	_registry = autofree(BFRegistryService.new())


func test_register_and_read() -> void:
	assert_eq(_registry.register(&"abilities", &"core.laser", 1), OK)
	assert_eq(_registry.register(&"ability_tags", &"grapple", 2), OK)
	assert_eq(_registry.get_entry(&"abilities", &"core.laser"), 1)
	assert_eq(_registry.get_ids(&"abilities"), [&"core.laser"] as Array[StringName])
	assert_null(_registry.get_entry(&"abilities", &"core.none"))


func test_bad_ids_duplicates_and_categories() -> void:
	assert_eq(_registry.register(&"abilities", &"laser", 1), ERR_INVALID_PARAMETER)
	assert_eq(_registry.register(&"nothing", &"core.x", 1), ERR_DOES_NOT_EXIST)
	_registry.register(&"abilities", &"core.x", 1)
	assert_eq(_registry.register(&"abilities", &"core.x", 2), ERR_ALREADY_EXISTS)
	assert_push_error_count(3)
	assert_eq(_registry.register(&"abilities", &"core.x", 2, true), OK)
	assert_eq(_registry.get_entry(&"abilities", &"core.x"), 2)


func test_services_can_be_replaced_with_the_same_interface() -> void:
	var services: BFServices = BFServices.new()
	assert_eq(services.provide(&"camera", BFCameraFollow.new(), BFCameraMode), OK)
	var rail: BFCameraRail = BFCameraRail.new()
	assert_eq(services.replace(&"camera", rail), OK)
	assert_same(services.get_service(&"camera"), rail)
	assert_eq(services.replace(&"camera", Resource.new()), ERR_INVALID_PARAMETER)
	assert_eq(services.replace(&"unknown", rail), ERR_DOES_NOT_EXIST)
	assert_push_error_count(2)
