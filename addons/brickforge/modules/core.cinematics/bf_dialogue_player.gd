@tool
class_name BFDialoguePlayer
extends Node
## Shows spoken lines as subtitles while the game goes on. Service "dialogue".

var _lines: Array[BFDialogueLine] = []
var _character: BFCharacter
var _left: float = 0.0
var _done: Callable
var _voice: AudioStreamPlayer = AudioStreamPlayer.new()


static func get_default() -> BFDialoguePlayer:
	return BF.service(&"dialogue") as BFDialoguePlayer


func _ready() -> void:
	add_child(_voice)
	set_process(false)


func is_talking() -> bool:
	return is_processing()


## Replaces what is being said. [param done] runs after the last line.
func say(lines: Array[BFDialogueLine], character: BFCharacter = null, done: Callable = Callable()) -> void:
	var before: Callable = _done
	_lines = lines.duplicate()
	_character = character
	_done = done
	if before.is_valid():
		before.call()
	set_process(true)
	_next()


func _next() -> void:
	if _lines.is_empty():
		_finish()
		return
	var line: BFDialogueLine = _lines.pop_front()
	_left = line.get_seconds()
	var speaker: String = line.speaker
	var is_present: bool = is_instance_valid(_character)
	if speaker.is_empty() and is_present:
		speaker = _character.def.display_name
	BFHud.subtitle = {"text": tr(line.text), "speaker": speaker}
	if is_present and not line.animation.is_empty():
		_character.play_action(line.animation, minf(_left, 3.0))
	if not line.voice.is_empty() and ResourceLoader.exists(line.voice):
		_voice.stream = load(line.voice) as AudioStream
		_voice.play()
	elif is_present:
		BFAudio.get_default().play_at(line.sound if not line.sound.is_empty() else _character.def.voice_sound, _character.global_position, _character.def.voice_pitch)
	elif not line.sound.is_empty():
		BFAudio.get_default().play(line.sound)


## Goes on with the next line at once.
func skip_line() -> void:
	_left = 0.0


func stop() -> void:
	_lines.clear()
	_done = Callable()
	_finish()


func _finish() -> void:
	set_process(false)
	BFHud.subtitle = {}
	var done: Callable = _done
	_done = Callable()
	if done.is_valid():
		done.call()


func _process(delta: float) -> void:
	if BF.api.time.is_paused():
		return
	_left -= delta
	if _left <= 0.0:
		_next()
