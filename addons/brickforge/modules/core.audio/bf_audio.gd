@tool
class_name BFAudio
extends Node
## Sound service. All built-in sounds are generated in code, so they are original and need no files.

const VOICES: int = 24
## Pickups within this time raise the pitch.
const STREAK_SECONDS: float = 1.0

## Sound id -> stream. Add or replace entries to use your own files.
var sounds: Dictionary[StringName, AudioStream] = {}

var music: BFMusic = BFMusic.new()

var _voices: Array[AudioStreamPlayer3D] = []
var _flat_voices: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
var _streak: int = 0
var _streak_ends: int = 0


static func get_default() -> BFAudio:
	return BF.service(&"audio") as BFAudio


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus: String in ["Music", "Effects", "Voices"]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for index: int in VOICES:
		var voice: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		voice.bus = &"Effects"
		voice.max_distance = 45.0
		voice.unit_size = 14.0
		add_child(voice)
		_voices.append(voice)
	for index: int in 6:
		var voice: AudioStreamPlayer = AudioStreamPlayer.new()
		voice.bus = &"Effects"
		add_child(voice)
		_flat_voices.append(voice)
	music.name = "Music"
	add_child(music)
	sounds.merge(BFSynth.make_default_sounds())


## Above 0 every sound gets a random pitch. Used by the extra "Silly Sounds".
var silliness: float = 0.0


func _change_pitch(pitch: float) -> float:
	return pitch * pow(2.0, randf_range(-silliness, silliness)) if silliness > 0.0 else pitch


## Plays a sound in the world.
func play_at(id: StringName, position: Vector3, pitch: float = 1.0) -> void:
	var stream: AudioStream = sounds.get(id)
	if stream == null:
		return
	_next_voice = (_next_voice + 1) % VOICES
	var voice: AudioStreamPlayer3D = _voices[_next_voice]
	voice.stream = stream
	voice.global_position = position
	voice.pitch_scale = _change_pitch(pitch * randf_range(0.96, 1.04))
	voice.play()


## Plays a sound at full volume, for menus and rewards.
func play(id: StringName, pitch: float = 1.0) -> void:
	var stream: AudioStream = sounds.get(id)
	if stream == null:
		return
	for voice: AudioStreamPlayer in _flat_voices:
		if not voice.playing:
			voice.stream = stream
			voice.pitch_scale = _change_pitch(pitch)
			voice.play()
			return


## The pitch climbs while studs are collected quickly.
func play_stud() -> void:
	var now: int = Time.get_ticks_msec()
	_streak = mini(_streak + 1, 12) if now < _streak_ends else 0
	_streak_ends = now + int(STREAK_SECONDS * 1000.0)
	play(&"stud", pow(2.0, _streak / 12.0))


## Name of a built-in tune, a track added to [member BFMusic.tracks], or the path of a file.
func get_sound_ids() -> PackedStringArray:
	return PackedStringArray(sounds.keys())


func play_music(id: StringName) -> void:
	music.play(id)
