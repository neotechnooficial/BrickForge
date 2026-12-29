@tool
class_name BFDeathPolicy
extends RefCounted
## What happens when a party character loses all hearts. The values come from the game settings.
## Classic: lose some studs, come back at once. Lives: the level starts again when no life is left.
## Downed: wait for a friend first. Being down is no defeat; [method handle_death] runs only when nobody helps in time.


func get_lives() -> int:
	var session: BFSession = BFSession.current
	if session == null or BF.api.config.death_mode != "lives":
		return -1
	return session.variables.get(&"lives", BF.api.config.lives)


## Asked when a party character loses its last heart. True: it goes down and waits for a friend.
func goes_down(character: BFCharacter) -> bool:
	return BF.api.config.death_mode == "downed" and can_be_rescued(character)


## False when no friend is standing. Then waiting makes no sense.
func can_be_rescued(character: BFCharacter) -> bool:
	var level: BFLevel = BFLevel.current
	return level != null and level.get_party().any(func(member: BFCharacter) -> bool:
		return member != character and member.team == character.team and member.is_alive())


## How long a character waits for a friend. INF is without a limit.
func get_downed_seconds(_character: BFCharacter) -> float:
	var seconds: float = BF.api.config.downed_seconds
	return seconds if seconds > 0.0 else INF


## Progress per second while [param helpers] hold special. 1.0 would take one second.
func get_revive_speed(_character: BFCharacter, helpers: Array[BFCharacter]) -> float:
	var pace: float = 1.0 / maxf(BF.api.config.revive_seconds, 0.1)
	return pace * helpers.size() if BF.api.config.helpers_add_up else pace


## Progress lost per second while nobody helps.
func get_revive_drain(_character: BFCharacter) -> float:
	return BF.api.config.revive_drain / maxf(BF.api.config.revive_seconds, 0.1)


func handle_death(character: BFCharacter) -> void:
	var config: BFGameConfig = BF.api.config
	# Mistakes of the partner AI are free.
	if character.get_player() == null and character.downed_player == null:
		character.respawn_after(config.respawn_seconds)
		return
	if BFSession.current != null:
		BFSession.current.deaths += 1
	charge_penalty(character)
	if config.death_mode == "lives" and not _lose_life(character):
		return
	character.respawn_after(config.respawn_seconds)


## Returns false when the level starts again.
func _lose_life(character: BFCharacter) -> bool:
	var session: BFSession = BFSession.current
	if session == null:
		return true
	var left: int = get_lives() - 1
	session.variables[&"lives"] = left
	BF.api.events.emit(&"lives_changed", {&"lives": left})
	if left > 0 or BF.api.events.emit(&"out_of_lives").is_cancelled():
		return true
	BFHud.show_message("No lives left. Once more from the start!")
	var level: BFLevel = BFLevel.current
	if level != null:
		character.get_tree().create_timer(1.5, false).timeout.connect(func() -> void:
			if BFLevel.current == level:
				level.restart())
	return false


## Takes the studs. Also used when a vehicle is destroyed.
func charge_penalty(character: BFCharacter) -> void:
	var event: BFEvent = BF.api.events.emit(&"player_death_penalty", {
		&"character": character, &"fraction": BF.api.config.stud_penalty, &"maximum": BF.api.config.max_stud_penalty,
	})
	if not event.is_cancelled():
		BF.api.events.emit(&"player_penalty_applied", event.data)
