extends GutTest
## Ways of moving that a character brings along.

class Ball:
	extends BFMoveMode
	var log_lines: PackedStringArray = PackedStringArray()
	var is_wanted: bool = true

	func _init() -> void:
		id = &"t_ball"
		grants_tags = [&"tiny"]

	func can_start(_ctx: BFAbilityContext) -> bool:
		return is_wanted

	func on_enter(_ctx: BFAbilityContext) -> void:
		log_lines.append("enter")

	func on_move(ctx: BFAbilityContext, delta: float) -> bool:
		steer(ctx.character, 12.0, 40.0, delta)
		ctx.character.velocity.y -= get_gravity() * delta
		ctx.character.move_and_slide()
		return is_wanted

	func on_exit(_ctx: BFAbilityContext) -> void:
		log_lines.append("exit")


var _bot: BFBot
var _level: BFLevel


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	BF.api.save.new_game(0)
	BF.api.players.join(BFPlayer.KEYBOARD)
	_bot = BFBot.new(get_tree())


func after_each() -> void:
	await _bot.stop()
	if is_instance_valid(_level):
		_level.free()
	BFTestLevel.forget([&"t_one", &"t_two"] as Array[StringName])
	BF.api.save.current_slot = -1


func _open(mode: BFMoveMode, data: BFLevelData = BFTestLevel.data()) -> BFCharacter:
	var def: BFCharacterDef = BFTestLevel.character(&"t_one")
	def.move_modes = [mode] as Array[BFMoveMode]
	BFTestLevel.character(&"t_two")
	_level = BFTestLevel.open(get_tree(), data, [&"t_one", &"t_two"])
	await _bot.frames(10)
	return _bot.character()


func test_mode_replaces_the_classic_movement() -> void:
	var hero: BFCharacter = await _open(Ball.new())
	var ball: Ball = hero.move_mode as Ball
	assert_eq([hero.mode, ball == null], [BFCharacter.Mode.CUSTOM, false])
	assert_ne(ball, hero.def.move_modes[0], "every character has its own copy")
	assert_true(hero.has_tag(&"tiny"))
	assert_true(&"tiny" in hero.def.get_all_tags(), "the checker sees the tag")
	_bot.hold(&"move_right", true)
	await _bot.frames(40)
	assert_gt(Vector2(hero.velocity.x, hero.velocity.z).length(), 11.0, "faster than running")
	_bot.hold(&"move_right", false)
	ball.is_wanted = false
	await _bot.frames(3)
	assert_eq(hero.mode, BFCharacter.Mode.NORMAL)
	assert_eq(ball.log_lines[-1], "exit")
	assert_null(hero.move_mode)


func test_every_interruption_ends_the_mode_once() -> void:
	var hero: BFCharacter = await _open(Ball.new())
	var ball: Ball = hero.move_mode as Ball
	ball.log_lines.clear()
	hero.stun(0.2)
	await _bot.frames(2)
	assert_eq(ball.log_lines, PackedStringArray(["exit"]))
	assert_true(await _bot.wait_for(func() -> bool: return hero.mode == BFCharacter.Mode.CUSTOM, 1.0), "starts again after the stun")
	for mode: BFCharacter.Mode in [BFCharacter.Mode.SEATED, BFCharacter.Mode.LOCKED, BFCharacter.Mode.CARRIED] as Array[BFCharacter.Mode]:
		ball.log_lines.clear()
		hero.mode = mode
		await _bot.frames(2)
		assert_eq(ball.log_lines, PackedStringArray(["exit"]))
		assert_eq(hero.mode, mode, "the mode does not steal the character back")
		hero.mode = BFCharacter.Mode.NORMAL
		await _bot.frames(2)
		assert_eq(hero.mode, BFCharacter.Mode.CUSTOM)
	ball.log_lines.clear()
	hero.defeat()
	assert_eq(ball.log_lines, PackedStringArray(["exit"]))
	assert_true(await _bot.wait_for(func() -> bool: return hero.mode == BFCharacter.Mode.CUSTOM, 4.0), "works after the respawn")
	hero.set_definition(BF.api.content.get_item(&"characters", &"t_two") as BFCharacterDef)
	assert_eq([hero.mode, hero.move_modes.size()], [BFCharacter.Mode.NORMAL, 0])
	hero.mode = BFCharacter.Mode.CUSTOM
	assert_eq(hero.mode, BFCharacter.Mode.NORMAL, "no mode, no custom movement")


func test_fighting_only_when_allowed() -> void:
	var hero: BFCharacter = await _open(Ball.new())
	await _bot.tap(&"attack")
	assert_eq(hero.attack_cooldown, 0.0)
	hero.move_mode.can_fight = true
	await _bot.tap(&"attack", 2)
	assert_gt(hero.attack_cooldown, 0.0)


func test_wall_run() -> void:
	var data: BFLevelData = BFTestLevel.data()
	data.add(&"core.block", "wall", Vector3(1.2, 0, -8), {&"size": Vector3(0.4, 5.76, 16)})
	var hero: BFCharacter = await _open(BFWallRunMode.new(), data)
	hero.global_position = Vector3(0.6, 0.05, -1)
	hero.facing = Vector3.FORWARD
	_bot.hold(&"move_up", true)
	_bot.hold(&"move_right", true)
	await _bot.frames(5)
	_bot.hold(&"jump", true)
	assert_true(await _bot.wait_for(func() -> bool: return hero.mode == BFCharacter.Mode.CUSTOM, 1.0), "holding jump at the wall starts it")
	var start: Vector3 = hero.global_position
	await _bot.frames(35)
	assert_eq(hero.mode, BFCharacter.Mode.CUSTOM)
	assert_lt(hero.global_position.z, start.z - 3.0, "runs along the wall")
	assert_gt(hero.global_position.y, 0.5)
	_bot.hold(&"jump", false)
	await _bot.frames(2)
	assert_eq(hero.mode, BFCharacter.Mode.NORMAL)
	assert_gt(hero.velocity.y, 2.0, "jumps off")


func test_editor_offers_the_modes() -> void:
	BFAbilityPresets.install()
	var choices: Array = BFPropertyPanel.resource_choices[&"BFMoveMode"].call()
	assert_eq(choices[0][0], "Wall Run")
	assert_true((choices[0][1] as Callable).call() is BFWallRunMode)
