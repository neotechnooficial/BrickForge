@tool
class_name BFCutsceneStage
extends Node3D
## Shows a cutscene at any time. The game and the timeline of the editor both use it.

var cutscene: BFCutscene
var level: BFLevelBase
var camera: Camera3D = Camera3D.new()
## Black cover of the picture, 0 to 1.
var cover: Color = Color(0.0, 0.0, 0.0, 0.0)
var subtitle: Dictionary = {}

var _actors: Dictionary[BFCutsceneTrack, Node3D] = {}
var _animations: Dictionary[BFCutsceneTrack, BFCutsceneClip] = {}
var _last_time: float = 0.0


func _init(data: BFCutscene, in_level: BFLevelBase = null) -> void:
	cutscene = data
	level = in_level


func _ready() -> void:
	add_child(camera)
	for track: BFCutsceneTrack in cutscene.tracks:
		if track.kind == "actor":
			var def: BFCharacterDef = BF.api.content.get_item(&"characters", track.character) as BFCharacterDef
			if def == null:
				BFLog.warn(&"cutscenes", "'%s' needs the unknown character '%s'." % [cutscene.id, track.character])
				continue
			var actor: BFCharacter = BFCharacter.create(def)
			add_child(actor)
			actor.set_physics_process(false)
			actor.collision_layer = 0
			actor.remove_from_group(BFCharacter.GROUP)
			actor.is_posing = true
			_actors[track] = actor
		elif track.kind == "prop":
			var node: Node3D = BFObjectVisuals.make(track.prop, Vector3.ONE * 0.8, Color("9ba19d"))
			add_child(node)
			_actors[track] = node
	show_time(0.0)


func get_actor(title: String) -> Node3D:
	for track: BFCutsceneTrack in _actors:
		if track.title == title:
			return _actors[track]
	return null


## Moves everything to where it is at this time.
func show_time(time: float) -> void:
	var delta: float = clampf(time - _last_time, 0.0, 0.1)
	_last_time = time
	cover = Color(0.0, 0.0, 0.0, 0.0)
	subtitle = {}
	for track: BFCutsceneTrack in cutscene.tracks:
		if track.kind in ["actor", "prop"]:
			_show_actor(track, time, delta)
	for track: BFCutsceneTrack in cutscene.tracks:
		match track.kind:
			"camera":
				_show_camera(track.get_clip(time), time)
			"fade":
				var fade: BFCutsceneClip = track.get_clip(time)
				if fade != null and time >= fade.start:
					cover = Color(fade.color, lerpf(fade.cover_from, fade.cover_to, fade.get_progress(time)))
			"subtitle":
				var line: BFCutsceneClip = track.get_running(time)
				if line != null:
					subtitle = {"text": tr(line.text), "speaker": line.speaker}


func _show_actor(track: BFCutsceneTrack, time: float, delta: float) -> void:
	var node: Node3D = _actors.get(track)
	var clip: BFCutsceneClip = track.get_clip(time)
	if node == null or clip == null:
		return
	node.position = clip.from.lerp(clip.to, clip.get_progress(time))
	var way: Vector3 = (clip.to - clip.from) * Vector3(1.0, 0.0, 1.0)
	var is_moving: bool = way.length() > 0.05 and time >= clip.start and time < clip.get_end()
	var yaw: float = deg_to_rad(lerpf(clip.yaw, clip.yaw_to, clip.get_progress(time)))
	var actor: BFCharacter = node as BFCharacter
	if actor == null:
		node.rotation.y = yaw
		return
	var direction: Vector3 = way.normalized() if way.length() > 0.05 and time >= clip.start else Vector3(sin(yaw), 0.0, cos(yaw))
	actor.velocity = way / clip.seconds if is_moving else Vector3.ZERO
	actor.facing = direction
	if clip.animation.is_empty() or time < clip.start or time >= clip.get_end():
		if _animations.has(track):
			_animations.erase(track)
			actor.visual.play_action(&"", 0.0)
	else:
		if _animations.get(track) != clip:
			_animations[track] = clip
			actor.visual.play_action(clip.animation, clip.seconds)
		# Scrubbing jumps to the matching pose.
		actor.visual.action = clip.animation
		actor.visual.action_length = clip.seconds
		actor.visual.action_time = clip.get_end() - time + delta
	actor.visual.set_facing(direction, true)
	actor.visual.update_pose(actor, delta)


func _show_camera(clip: BFCutsceneClip, time: float) -> void:
	if clip == null:
		return
	var progress: float = clip.get_progress(time)
	var place: Vector3 = clip.from.lerp(clip.to, progress)
	var target: Vector3 = clip.look_from.lerp(clip.look_to, progress)
	var actor: Node3D = get_actor(clip.follow) if not clip.follow.is_empty() else null
	if actor != null:
		target = actor.position + Vector3.UP * 1.2
	camera.transform = BFCameraMode.look(place, target)
	camera.fov = lerpf(clip.fov, clip.fov_to, progress)


## Starts everything that begins between two times: sounds, effects and events.
func fire(from: float, to: float) -> void:
	for track: BFCutsceneTrack in cutscene.tracks:
		for clip: BFCutsceneClip in track.clips:
			if clip.start >= from and clip.start < to:
				_fire_clip(track, clip)


func _fire_clip(track: BFCutsceneTrack, clip: BFCutsceneClip) -> void:
	match track.kind:
		"sound":
			BFAudio.get_default().play(clip.sound, clip.pitch)
		"music":
			BFAudio.get_default().music.override(self, clip.music)
		"subtitle":
			if cutscene.voices == "silent":
				return
			if cutscene.voices == "voiced" and not clip.voice.is_empty() and ResourceLoader.exists(clip.voice):
				_play_voice(load(clip.voice) as AudioStream)
			else:
				BFAudio.get_default().play(clip.sound if not clip.sound.is_empty() else &"voice", clip.pitch)
		"effect":
			_play_effect(clip)
		"event":
			run_event(clip)


func _play_voice(stream: AudioStream) -> void:
	var speaker: AudioStreamPlayer = AudioStreamPlayer.new()
	speaker.stream = stream
	speaker.bus = &"Voices" if AudioServer.get_bus_index(&"Voices") >= 0 else &"Master"
	add_child(speaker)
	speaker.play()
	speaker.finished.connect(speaker.queue_free)


func _play_effect(clip: BFCutsceneClip) -> void:
	var place: Vector3 = global_transform * clip.from
	match clip.effect:
		"bricks":
			BFVfx.get_default().brick_burst(place, [clip.color, clip.color.lightened(0.3)] as Array[Color], int(12.0 * clip.strength))
		"ring":
			BFVfx.get_default().ring(place, clip.color, clip.strength)
		"explosion":
			BFVfx.get_default().explosion(place, clip.strength)
		"shake":
			BF.api.camera.shake(clip.strength)
		_:
			BFVfx.get_default().sparkle(place, clip.color, int(14.0 * clip.strength))


func run_event(clip: BFCutsceneClip) -> void:
	var target: BFLevelObject = level.find_object(clip.object) if level != null and not clip.object.is_empty() else null
	if target != null:
		target.run_action(clip.action)
	if not clip.signal_name.is_empty():
		BF.api.events.emit(&"cutscene_event", {&"id": cutscene.id, &"name": clip.signal_name})
		BF.api.events.emit(&"logic_signal", {&"name": String(clip.signal_name), &"character": null})


## Runs the events that a skipped cutscene did not reach, so no door stays closed.
func fire_missing_events(from: float) -> void:
	for track: BFCutsceneTrack in cutscene.tracks:
		if track.kind == "event":
			for clip: BFCutsceneClip in track.clips:
				if clip.start >= from:
					run_event(clip)


func _exit_tree() -> void:
	if not Engine.is_editor_hint() and BFAudio.get_default() != null:
		BFAudio.get_default().music.release(self)
