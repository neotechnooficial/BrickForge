@tool
class_name BFCutscenePage
extends BFContentPage
## Cutscene timeline with a preview at any time.

const KINDS: Array[String] = ["camera", "actor", "prop", "subtitle", "sound", "music", "fade", "effect", "event"]

var timeline: BFTimeline = BFTimeline.new()
var view: BFEditor3DView = BFEditor3DView.new()
var stage: BFCutsceneStage
var is_playing: bool = false

var _inspector: VBoxContainer = VBoxContainer.new()
var _cover: ColorRect = ColorRect.new()
var _subtitle: Label = Label.new()
var _free_camera: CheckBox = CheckBox.new()
var _scenery: Node3D
var _scenery_id: String = ""
var _track: BFCutsceneTrack
var _play_button: Button


func _ready() -> void:
	# This page has its own switch.
	view.set_camera_button_visible(false)
	setup_page(&"cutscenes", "cutscene")
	_make_toolbar()
	var split: HSplitContainer = HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(split)
	split.add_child(library)
	var rows: VSplitContainer = VSplitContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(rows)
	var top: HSplitContainer = HSplitContainer.new()
	top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top.size_flags_stretch_ratio = 1.8
	rows.add_child(top)
	view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view.distance = 12.0
	top.add_child(view)
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(_cover)
	_subtitle.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 16)
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.add_theme_font_size_override(&"font_size", 20)
	_subtitle.add_theme_constant_override(&"outline_size", 6)
	view.add_child(_subtitle)
	var scroll: ScrollContainer = BFEditorUI.scroll(_inspector)
	scroll.custom_minimum_size.x = 340.0 * BFEditorUI.scale()
	top.add_child(scroll)
	var area: ScrollContainer = ScrollContainer.new()
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	timeline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	timeline.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.add_child(timeline)
	rows.add_child(area)
	timeline.clip_selected.connect(func(track: BFCutsceneTrack, _clip: BFCutsceneClip) -> void:
		_track = track
		_refresh_inspector())
	timeline.clip_changed.connect(move_clip)
	timeline.add_requested.connect(add_clip)
	timeline.time_chosen.connect(func(time: float) -> void: show_time(time))
	add_child(_status)
	open_first()


func _make_toolbar() -> void:
	var add: MenuButton = MenuButton.new()
	add.text = "Add track ▾"
	add.flat = false
	for kind: String in KINDS:
		add.get_popup().add_item(kind.capitalize())
	add.get_popup().index_pressed.connect(func(index: int) -> void: add_track(KINDS[index]))
	_play_button = BFEditorUI.button("▶ Play", toggle_play)
	_free_camera.text = "Free camera"
	_free_camera.tooltip_text = "Look around instead of through the camera of the cutscene"
	_free_camera.toggled.connect(func(_on: bool) -> void: show_time(timeline.time))
	var bar: HFlowContainer = HFlowContainer.new()
	add_child(bar)
	for control: Control in [
		_title, BFEditorUI.button("Save", save), _play_button, _free_camera, add,
		BFEditorUI.button("Add clip", func() -> void: add_clip(_track, timeline.time), "Or double-click an empty place in the track"),
		BFEditorUI.button("Copy view to clip", copy_view, "The camera clip uses the view of the free camera"),
		BFEditorUI.button("Delete", delete_selected),
	] as Array[Control]:
		bar.add_child(control)


func _make_new() -> Resource:
	var film: BFCutscene = BFCutscene.new()
	var camera: BFCutsceneTrack = BFCutsceneTrack.new()
	var shot: BFCutsceneClip = BFCutsceneClip.new()
	shot.seconds = 4.0
	shot.from = Vector3(-3.0, 2.0, 6.0)
	shot.to = Vector3(3.0, 2.0, 6.0)
	camera.clips = [shot]
	film.tracks = [camera]
	var levels: Array[StringName] = BF.api.content.get_ids(&"levels")
	film.stage_level = levels[0] if not levels.is_empty() else &""
	return film


func _show_item() -> void:
	timeline.time = 0.0
	timeline.selected = null
	_track = null
	is_playing = false


func _refresh() -> void:
	var film: BFCutscene = item as BFCutscene
	if timeline.selected != null and not film.tracks.any(func(track: BFCutsceneTrack) -> bool: return timeline.selected in track.clips):
		timeline.selected = null
	if _track not in film.tracks:
		_track = film.tracks[0] if not film.tracks.is_empty() else null
	timeline.show_cutscene(film)
	_show_scenery(film)
	if stage != null:
		view.root.remove_child(stage)
		stage.queue_free()
	stage = BFCutsceneStage.new(film)
	view.root.add_child(stage)
	show_time(timeline.time)
	_refresh_inspector()


## The level around the actors. It is built only when another level was chosen.
func _show_scenery(film: BFCutscene) -> void:
	var key: String = "%s:%d" % [film.stage_level, film.stage_section]
	if key == _scenery_id:
		return
	_scenery_id = key
	if _scenery != null:
		view.root.remove_child(_scenery)
		_scenery.queue_free()
	_scenery = Node3D.new()
	view.root.add_child(_scenery)
	var def: BFLevelDef = BF.api.content.get_item(&"levels", film.stage_level) as BFLevelDef
	if def == null:
		def = BF.api.content.get_item(&"worlds", film.stage_level) as BFLevelDef
	var data: BFLevelData = def.load_section(film.stage_section) if def != null else null
	_suggest.level = data
	if data == null:
		return
	view.set_lighting(data.environment, data.fog_density)
	if data.bricks.size() > 0:
		_scenery.add_child(BFBrickBaker.make_node(data.bricks))
	for object: BFObjectData in data.objects:
		var node: BFLevelObject = BF.api.objects.instantiate(object)
		if node != null:
			node.process_mode = Node.PROCESS_MODE_DISABLED
			_scenery.add_child(node)


func show_time(time: float) -> void:
	timeline.time = time
	timeline.queue_redraw()
	if stage == null:
		return
	stage.show_time(time)
	if _free_camera.button_pressed:
		view.update_camera()
		view.camera.fov = 50.0
	else:
		view.camera.transform = stage.camera.transform
		view.camera.fov = stage.camera.fov
	_cover.color = stage.cover if not _free_camera.button_pressed else Color.TRANSPARENT
	_subtitle.text = "%s: %s" % [stage.subtitle["speaker"], stage.subtitle["text"]] if not stage.subtitle.is_empty() else ""


func toggle_play() -> void:
	is_playing = not is_playing
	if is_playing and timeline.time >= (item as BFCutscene).get_length():
		show_time(0.0)


func _process(delta: float) -> void:
	_play_button.text = "■ Stop" if is_playing else "▶ Play"
	if not is_playing or not is_visible_in_tree():
		return
	show_time(timeline.time + delta)
	if timeline.time >= (item as BFCutscene).get_length():
		is_playing = false


func _refresh_inspector() -> void:
	BFEditorUI.clear(_inspector)
	var clip: BFCutsceneClip = timeline.selected
	if clip != null and _track != null:
		_inspector.add_child(BFEditorUI.heading("%s clip" % _track.kind.capitalize()))
		var fields: Array[StringName] = [&"start", &"seconds"]
		fields.append_array(BFCutsceneTrack.FIELDS[_track.kind])
		_suggest.extra[&"follow"] = func() -> PackedStringArray:
			return PackedStringArray((item as BFCutscene).tracks.filter(func(track: BFCutsceneTrack) -> bool: return track.kind == "actor").map(func(track: BFCutsceneTrack) -> String: return track.title))
		_suggest.extra[&"action"] = func() -> PackedStringArray: return PackedStringArray(["open", "close", "activate", "show", "hide", "remove", "spawn", "enable", "disable"])
		make_panel(_inspector, clip, [], fields)
	if _track != null:
		_inspector.add_child(BFEditorUI.heading("Track"))
		var fields: Array[StringName] = [&"title"]
		if _track.kind == "actor":
			fields.append(&"character")
		elif _track.kind == "prop":
			fields.append(&"prop")
		make_panel(_inspector, _track, [], fields)
		_inspector.add_child(BFEditorUI.button("Delete track", func() -> void: _change_tracks(func(list: Array[BFCutsceneTrack]) -> void: list.erase(_track))))
	_inspector.add_child(BFEditorUI.heading("Cutscene"))
	make_panel(_inspector, item, [&"id", &"tracks"] as Array[StringName])


func _change_tracks(edit: Callable) -> void:
	var list: Array[BFCutsceneTrack] = (item as BFCutscene).tracks.duplicate()
	edit.call(list)
	change(item, &"tracks", list)


func add_track(kind: String) -> void:
	var track: BFCutsceneTrack = BFCutsceneTrack.new()
	track.kind = kind
	var number: int = (item as BFCutscene).tracks.filter(func(other: BFCutsceneTrack) -> bool: return other.kind == kind).size() + 1
	track.title = kind.capitalize() + (" %d" % number if number > 1 else "")
	if kind == "actor":
		var ids: Array[StringName] = BF.api.content.get_ids(&"characters")
		track.character = ids[0] if not ids.is_empty() else &""
	_track = track
	_change_tracks(func(list: Array[BFCutsceneTrack]) -> void: list.append(track))


func add_clip(track: BFCutsceneTrack, time: float) -> void:
	if track == null:
		return
	var clip: BFCutsceneClip = BFCutsceneClip.new()
	var last: BFCutsceneClip = track.get_clip(time)
	if last != null:
		# Goes on where the clip before ended.
		clip = last.duplicate() as BFCutsceneClip
		clip.from = last.to
		clip.look_from = last.look_to
		clip.yaw = last.yaw_to
	elif track.kind in ["actor", "prop", "effect"]:
		clip.from = view.pivot.snapped(Vector3.ONE * 0.4)
		clip.to = clip.from
	clip.start = snappedf(time, 0.05)
	timeline.selected = clip
	_track = track
	change(track, &"clips", track.clips + ([clip] as Array[BFCutsceneClip]))


func delete_selected() -> void:
	if timeline.selected != null and _track != null:
		change(_track, &"clips", _track.clips.filter(func(clip: BFCutsceneClip) -> bool: return clip != timeline.selected))


func move_clip(clip: BFCutsceneClip, start: float, seconds: float) -> void:
	history.commit("Move clip", _put_clip.bind(clip, start, seconds), _put_clip.bind(clip, clip.start, clip.seconds))


func _put_clip(clip: BFCutsceneClip, start: float, seconds: float) -> void:
	clip.start = start
	clip.seconds = seconds
	queue_refresh()


## First half of a clip: its start. Second half: its end.
func copy_view() -> void:
	var clip: BFCutsceneClip = timeline.selected
	if clip == null or _track == null or _track.kind != "camera" or not _free_camera.button_pressed:
		_status.text = "Switch on the free camera and select a camera clip."
		return
	var is_start: bool = timeline.time < clip.start + clip.seconds * 0.5
	var fields: Array[StringName] = [&"from", &"look_from"] if is_start else [&"to", &"look_to"]
	var values: Array[Vector3] = [view.camera.position, view.pivot]
	var old: Array[Vector3] = [clip.get(fields[0]), clip.get(fields[1])]
	history.commit("Copy view", _put_view.bind(clip, fields, values), _put_view.bind(clip, fields, old))
	_status.text = "The %s of the shot uses this view." % ("start" if is_start else "end")


func _put_view(clip: BFCutsceneClip, fields: Array[StringName], values: Array[Vector3]) -> void:
	clip.set(fields[0], values[0])
	clip.set(fields[1], values[1])
	queue_refresh()
