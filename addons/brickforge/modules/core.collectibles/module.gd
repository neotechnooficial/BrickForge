@tool
extends BFModule


func _register(api: BFApi) -> void:
	api.events.declare(&"studs_collecting", {&"character": TYPE_OBJECT, &"value": TYPE_INT}, true)
	api.events.declare(&"studs_collected", {&"character": TYPE_OBJECT, &"value": TYPE_INT})
	api.events.declare(&"stud_target_reached", {&"studs": TYPE_INT})
	api.events.declare(&"collectible_found", {
		&"type": TYPE_STRING_NAME, &"key": TYPE_STRING, &"reward": TYPE_STRING_NAME, &"character": TYPE_OBJECT, &"is_new": TYPE_BOOL,
	})
	var economy: BFEconomy = BFEconomy.new()
	economy.apply_settings(BFEconomySettings.get_current())
	api.services.provide(&"economy", economy, BFEconomy)
	var minikit: BFCollectibleType = BFCollectibleType.make(&"core.minikit", "Minikit", "Minikits", Color("e8f0ff"), "minikit")
	minikit.gold_bricks_when_complete = 1
	var gold: BFCollectibleType = BFCollectibleType.make(&"core.gold_brick", "Gold Brick", "Gold Bricks", Color("f2b705"), "brick")
	var red: BFCollectibleType = BFCollectibleType.make(&"core.red_brick", "Red Brick", "Red Bricks", Color("d01e1e"), "brick")
	var token: BFCollectibleType = BFCollectibleType.make(&"core.token", "Character Token", "Character Tokens", Color("40c8e8"), "token")
	var peril: BFCollectibleType = BFCollectibleType.make(&"core.peril", "Character in Peril", "Characters in Peril", Color("ff8a3c"), "ring")
	peril.gold_bricks_when_complete = 1
	token.scope = BFCollectibleType.Scope.GLOBAL
	red.scope = BFCollectibleType.Scope.GLOBAL
	for type: BFCollectibleType in [minikit, gold, red, token, peril] as Array[BFCollectibleType]:
		api.registry.register(&"collectible_types", type.id, type)
		api.content.add(&"collectible_types", type)
	api.objects.register(&"core.collectible", "Collectible", "Collectibles", BFCollectible)
	api.objects.register(&"core.stud_trail", "Studs", "Collectibles", BFStudTrail)
	api.events.subscribe(&"player_penalty_applied", _drop_studs)


func _drop_studs(event: BFEvent) -> void:
	var session: BFSession = BFSession.current
	if session == null or BFStudField.current == null:
		return
	var character: BFCharacter = event.data[&"character"]
	var fraction: float = event.data[&"fraction"]
	var maximum: int = event.data[&"maximum"]
	# Whole silver studs only, so the player can pick up everything that was lost.
	var lost: int = mini(int(session.studs * fraction), maximum)
	var economy: BFEconomy = BF.service(&"economy")
	lost -= lost % economy.get_value(economy.stud_kinds.size() - 1)
	var player: BFPlayer = character.downed_player if character.downed_player != null else character.get_player()
	session.add_studs(-lost, player.index if player != null else 0)
	BFStudField.current.drop(character.global_position + Vector3.UP, lost, 0.9)
