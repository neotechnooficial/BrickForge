@tool
class_name BFArena
extends BFLevelObject
## Turns a level into a battle of the players against each other.

static var current: BFArena

@export_enum("defeats", "studs") var goal: String = "defeats"
## Defeats that win the battle.
@export_range(1, 50) var needed: int = 5
## Most points win when the time is over.
@export_range(10, 900, 5) var seconds: int = 120

var scores: Dictionary[int, int] = {}
var time_left: float = 0.0
var is_running: bool = false
var _reminder: float = 0.0


func _enter_tree() -> void:
	if level != null:
		current = self


func _exit_tree() -> void:
	if current == self:
		current = null
	if level != null and BF.api != null and not Engine.is_editor_hint():
		BF.api.events.unsubscribe(&"character_defeated", _on_defeated)
		BF.api.events.unsubscribe(&"studs_collected", _on_studs)
		BF.api.events.unsubscribe(&"player_death_penalty", _keep_studs)


func _ready() -> void:
	if level == null or Engine.is_editor_hint():
		add_child(BFShape.label("Arena Battle", 1.0))
		return
	time_left = seconds
	BF.api.events.subscribe(&"character_defeated", _on_defeated)
	BF.api.events.subscribe(&"studs_collected", _on_studs)
	BF.api.events.subscribe(&"player_death_penalty", _keep_studs)


func _keep_studs(event: BFEvent) -> void:
	event.cancel()


func _physics_process(delta: float) -> void:
	if level == null or Engine.is_editor_hint():
		return
	var players: Array[BFPlayer] = BF.api.players.get_players()
	if not is_running:
		_reminder -= delta
		if players.size() >= 2:
			is_running = true
			BFHud.show_message("Go!", 1.5)
			send(&"started")
		elif _reminder <= 0.0:
			_reminder = 5.0
			BFHud.show_message("Player two: press Start", 4.0)
		return
	for player: BFPlayer in players:
		var character: BFCharacter = player.active_character as BFCharacter
		if character != null and character.team != _get_team(player.index):
			character.team = _get_team(player.index)
			character.hurtbox.team = character.team
	for member: BFCharacter in level.get_party():
		# Characters without a player only stand around.
		if member.get_player() == null and member.visible:
			member.visible = false
			member.is_invincible = true
			member.hurtbox.is_active = false
		elif member.get_player() != null and not member.visible:
			member.visible = true
			member.is_invincible = false
			member.hurtbox.is_active = true
	time_left -= delta
	if time_left <= 0.0:
		_finish()


static func _get_team(index: int) -> StringName:
	return StringName("player_%d" % (index + 1))


func _on_defeated(event: BFEvent) -> void:
	var loser: BFPlayer = (event.data[&"character"] as BFCharacter).get_player()
	if not is_running or loser == null or goal != "defeats":
		return
	for player: BFPlayer in BF.api.players.get_players():
		if player != loser:
			_score(player.index, 1)


func _on_studs(event: BFEvent) -> void:
	var character: BFCharacter = event.data[&"character"]
	if is_running and goal == "studs" and character != null and character.get_player() != null:
		_score(character.get_player().index, int(event.data[&"value"]))


func _score(index: int, points: int) -> void:
	scores[index] = scores.get(index, 0) + points
	if goal == "defeats" and scores[index] >= needed:
		_finish()


func _finish() -> void:
	is_running = false
	set_physics_process(false)
	var winner: int = -1
	var best: int = 0
	for index: int in scores:
		if scores[index] > best:
			best = scores[index]
			winner = index
		elif scores[index] == best:
			winner = -1
	BFHud.show_message(tr("Player %d wins!") % (winner + 1) if winner >= 0 else tr("A draw!"), 4.0)
	BF.api.events.emit(&"arena_finished", {&"winner": winner})
	send(&"finished")
	(level as BFLevel).complete()


static func read_hud(_index: int) -> Variant:
	if not is_instance_valid(current):
		return {"active": false, "score_1": 0, "score_2": 0, "time": 0}
	return {"active": true, "score_1": current.scores.get(0, 0), "score_2": current.scores.get(1, 0), "time": ceili(current.time_left)}


func get_logic_events() -> Array[StringName]:
	return [&"started", &"finished"]
