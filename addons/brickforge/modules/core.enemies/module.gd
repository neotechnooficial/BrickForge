@tool
extends BFModule


func _register(api: BFApi) -> void:
	api.registry.add_category(&"enemy_behaviors")
	api.registry.add_category(&"enemy_attacks")
	for entry: Array in [
		[&"core.melee", BFMeleeBehavior], [&"core.ranged", BFRangedBehavior], [&"core.shielded", BFShieldedBehavior], [&"core.flying", BFFlyingBehavior],
		[&"core.swarm", BFSwarmBehavior], [&"core.turret", BFTurretBehavior], [&"core.spawner", BFSpawnerBehavior], [&"core.mini_boss", BFMiniBossBehavior],
	]:
		api.registry.register(&"enemy_behaviors", entry[0] as StringName, entry[1])
	for entry: Array in [
		[&"core.blows", BFMeleeAttack], [&"core.charge", BFChargeAttack], [&"core.slam", BFSlamAttack], [&"core.volley", BFVolleyAttack],
		[&"core.beam_sweep", BFBeamSweepAttack], [&"core.summon", BFSummonAttack], [&"core.jump", BFJumpAttack], [&"core.grab", BFGrabAttack],
		[&"core.danger_zones", BFHazardAttack], [&"core.shield", BFShieldAttack], [&"core.retreat", BFRetreatAttack],
	]:
		api.registry.register(&"enemy_attacks", entry[0] as StringName, entry[1])
	api.events.declare(&"enemy_defeated", {&"enemy": TYPE_OBJECT, &"id": TYPE_STRING_NAME, &"loot": TYPE_DICTIONARY, &"position": TYPE_VECTOR3})
	var system: BFEnemySystem = BFEnemySystem.new()
	system.name = "Enemies"
	api.host.add_child(system)
	api.services.provide(&"enemies", system, BFEnemySystem)
	api.objects.register(&"core.enemy", "Enemies", "Enemies", BFEnemySpawn)
	api.objects.register(&"core.enemy_vehicle", "Enemy Vehicle", "Enemies", BFEnemyVehicle)
	api.registry.register(&"objectives", &"core.defeat", BFDefeatObjective)
	api.registry.register(&"objectives", &"core.survive", BFSurviveObjective)
