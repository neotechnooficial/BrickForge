@tool
class_name BFMusic
extends Node
## Plays music with two layers. The action layer fades in with the intensity, for example during a fight.

const FADE_SECONDS: float = 1.2

## Name -> stream, or an Array of a calm and an action stream. Add your own files here or use a path as the name.
var tracks: Dictionary[StringName, Variant] = {}
var current: StringName = &""
## 0 is calm, 1 is a fight.
var intensity: float = 0.0

## Short phrases for special moments: name -> stream. Replace them with your own files.
var stingers: Dictionary[StringName, AudioStream] = {}
var last_stinger: StringName = &""

var _stinger_player: AudioStreamPlayer = AudioStreamPlayer.new()
## How loud the music is while a stinger plays.
var _duck: float = 1.0
var _players: Array[AudioStreamPlayer] = []
var _volume: float = 0.0
var _wanted: StringName = &""
var _task: int = -1
var _stinger_tasks: Array[int] = []
var _shown_intensity: float = 0.0
## Areas that ask for their own music. The last one wins.
var _overrides: Array[Array] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for index: int in 2:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.bus = &"Music"
		player.volume_db = -80.0
		add_child(player)
		_players.append(player)
	_stinger_player.bus = &"Music"
	add_child(_stinger_player)
	if DisplayServer.get_name() != "headless":
		for id: StringName in BFComposer.STINGERS:
			_stinger_tasks.append(WorkerThreadPool.add_task(func() -> void: _store_stinger.call_deferred(id, BFComposer.compose_stinger(id))))


func _store_stinger(id: StringName, stream: AudioStream) -> void:
	if not stingers.has(id):
		stingers[id] = stream


## Plays a phrase from [member stingers] once. The music becomes quiet for that time.
func play_stinger(id: StringName) -> void:
	last_stinger = id
	if stingers.get(id) != null:
		_stinger_player.stream = stingers[id]
		_stinger_player.play()


func play(id: StringName) -> void:
	_wanted = id


## Plays other music until [method release] is called with the same owner.
func override(music_owner: Object, id: StringName) -> void:
	release(music_owner)
	_overrides.append([music_owner, id])


func release(music_owner: Object) -> void:
	_overrides = _overrides.filter(func(entry: Array) -> bool: return is_instance_valid(entry[0]) and entry[0] != music_owner)


func get_wanted() -> StringName:
	for index: int in range(_overrides.size() - 1, -1, -1):
		if is_instance_valid(_overrides[index][0]):
			return _overrides[index][1]
	return _wanted


func _process(delta: float) -> void:
	var wanted: StringName = get_wanted()
	if wanted != current:
		_volume = move_toward(_volume, 0.0, delta / FADE_SECONDS)
		if _volume <= 0.0 and _is_ready(wanted):
			_start(wanted)
	else:
		_volume = move_toward(_volume, 1.0, delta / FADE_SECONDS)
	_shown_intensity = move_toward(_shown_intensity, intensity, delta / FADE_SECONDS)
	_duck = move_toward(_duck, 0.25 if _stinger_player.playing else 1.0, delta * 4.0)
	if _players.size() == 2:
		_players[0].volume_db = linear_to_db(maxf(_volume * _duck * 0.8, 0.0001))
		_players[1].volume_db = linear_to_db(maxf(_volume * _duck * _shown_intensity * 0.8, 0.0001))


## Tunes are written in the background the first time they are needed.
func _is_ready(id: StringName) -> bool:
	if id.is_empty() or tracks.has(id):
		return true
	if String(id).begins_with("res://"):
		tracks[id] = load(String(id)) as AudioStream if ResourceLoader.exists(String(id)) else null
		return true
	if not BFComposer.TUNES.has(id) or DisplayServer.get_name() == "headless":
		tracks[id] = null
		return true
	if _task == -1:
		_task = WorkerThreadPool.add_task(func() -> void: _store.call_deferred(id, BFComposer.compose(id)))
	elif WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	return false


func _store(id: StringName, layers: Array[AudioStreamWAV]) -> void:
	tracks[id] = layers


func _exit_tree() -> void:
	for task: int in _stinger_tasks:
		WorkerThreadPool.wait_for_task_completion(task)
	_stinger_tasks.clear()
	if _task != -1:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _start(id: StringName) -> void:
	current = id
	var track: Variant = tracks.get(id)
	var streams: Array = track if track is Array else [track, null]
	for index: int in 2:
		_players[index].stream = streams[index] if index < streams.size() else null
		if _players[index].stream != null:
			_players[index].play()
		else:
			_players[index].stop()
