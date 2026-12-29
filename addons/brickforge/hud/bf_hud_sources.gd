@tool
class_name BFHudSources
extends RefCounted
## Data that HUD bindings can read.

const CREDITS_FILE: String = "res://addons/brickforge/ldraw/CREDITS.txt"


static func register(api: BFApi) -> void:
	api.hud.register_source(&"player", read_player)
	api.hud.register_source(&"level", read_level)
	api.hud.register_source(&"collectibles", read_collectibles)
	api.hud.register_source(&"save", func(_index: int) -> Variant: return api.save.get_all())
	api.hud.register_source(&"game", read_game)
	api.hud.register_source(&"subtitle", func(_index: int) -> Variant: return BFHud.subtitle if BFOptions.get_default().get_value("subtitles") else null)
	api.hud.register_source(&"loading", func(_index: int) -> Variant: return {"progress": api.flow.loading_progress})
	api.hud.register_source(&"options", func(_index: int) -> Variant: return BFOptions.get_default().values)
	api.hud.register_source(&"credits", func(_index: int) -> Variant: return {"text": get_credits()})
	api.hud.register_source(&"prompt", read_prompts)


static func read_player(index: int) -> Variant:
	var player: BFPlayer = BF.api.players.get_player(index)
	if player == null or not is_instance_valid(player.active_character):
		return null
	var character: BFCharacter = player.active_character as BFCharacter
	var look: BFFigureAppearance = character.get_appearance()
	# Hits go to the vehicle while riding, so its hearts are shown.
	var vehicle: BFVehicle = character.riding as BFVehicle if is_instance_valid(character.riding) else null
	var health: int = vehicle.health if vehicle != null else character.health
	var maximum: int = vehicle.get_max_health() if vehicle != null else character.get_max_health()
	return {
		"id": character.def.id, "name": character.def.display_name,
		"health": health, "max_health": maximum, "health_share": float(health) / maxi(maximum, 1), "health_text": BFHealthModel.get_default().get_text(health, maximum),
		"is_down": character.is_down(), "downed_time": character.downed_time if character.is_down() and character.has_downed_limit() else 0.0,
		"has_downed_limit": character.is_down() and character.has_downed_limit(), "give_up_share": character.give_up_share if character.is_down() else 0.0,
		"vehicle": vehicle.def.display_name if vehicle != null else "",
		"can_leave_vehicle": vehicle != null and vehicle.can_leave, "leave_vehicle_text": "Get out" if vehicle != null and vehicle.can_get_out() else "Land to get out",
		"skin": look.skin, "portrait": BFPortraits.get_character(character.def, look),
		"party": player.party.filter(func(member: Variant) -> bool: return is_instance_valid(member)).map(func(member: BFCharacter) -> Dictionary:
			return {"id": member.def.id, "portrait": BFPortraits.get_character(member.def, member.get_appearance())}),
		"hair": look.hair, "number": index + 1, "stats": character.stats, "tags": character.get_tags(),
		"studs": BFSession.current.studs_by_player.get(index, 0) if BFSession.current != null else 0,
	}


static func read_level(_index: int) -> Variant:
	var level: BFLevel = BFLevel.current
	if level == null or level.session == null:
		return null
	return {
		"id": level.def.id, "name": level.def.display_name, "studs": level.session.studs if BF.api.config.shared_studs else level.session.studs_by_player.get(_index, 0),
		"stud_target": level.session.stud_target, "stud_meter": level.session.get_stud_meter(),
		"seconds": level.session.seconds, "free_play": level.is_free_play,
		"objective": level.get_objective_text(),
		"variables": level.session.variables,
	}


static func read_collectibles(_index: int) -> Variant:
	var result: Dictionary = {}
	for id: StringName in BF.api.content.get_ids(&"collectible_types"):
		var type: BFCollectibleType = BFCollectibleType.find(id)
		var session: BFSession = BFSession.current
		result[String(id)] = {
			"count": session.get_count(id) if session != null else 0, "total": session.get_total(id) if session != null else 0,
			"name": type.display_name, "plural": type.plural_name, "color": type.color, "icon": type.icon,
		}
	return result


static func read_game(_index: int) -> Variant:
	var progress: BFProgress = BF.service(&"progress")
	return {
		"name": BF.api.config.game_name, "studs": progress.get_studs(), "gold_bricks": progress.get_gold_bricks(),
		"stud_meter_name": BFEconomySettings.get_current().stud_meter_name,
	}


## Names of keys and buttons for texts, such as "Press {prompt.jump}". Names with a dot need brackets: "{prompt[me.hook]}".
static func read_prompts(index: int) -> Variant:
	var result: Dictionary = {}
	for action: StringName in BFInputBindings.get_actions():
		result[String(action)] = BFGlyphs.get_text(action, BFGlyphs.get_device(index))
	return result


## The authors of the brick parts must be named in every game.
static func get_credits() -> String:
	var parts: PackedStringArray = PackedStringArray([BF.api.config.game_name.to_upper(), ""])
	if not BF.api.config.credits.is_empty():
		parts.append(BF.api.config.credits + "\n")
	parts.append("Made with BrickForge and Godot Engine\n")
	var files: String = BFCredits.get_text(BF.api.config.content_root)
	if not files.is_empty():
		parts.append(files + "\n")
	parts.append(FileAccess.get_file_as_string(CREDITS_FILE))
	return "\n".join(parts)
