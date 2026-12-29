@tool
class_name BFQuestPage
extends BFContentPage
## Side quests: conversation, tasks and reward.

const TEMPLATES: Array[Array] = [
	["Find things", &"core.event", "Find the lost bread", 3, &"collected"], ["Bring somebody", &"core.escort", "Bring the cat home", 1, &""],
	["Win a race", &"core.race", "Win the race", 1, &""], ["Defeat enemies", &"core.defeat", "Chase the troublemakers away", 5, &""],
	["Build something", &"core.event", "Build the fountain", 1, &"built"], ["Take a picture", &"core.event", "Photograph the rare bird", 1, &"photographed"],
	["Rescue somebody", &"core.event", "Free the prisoner", 1, &"rescued"], ["Talk to somebody", &"core.talk", "Talk to the mayor", 1, &""],
]

var _talk: VBoxContainer = VBoxContainer.new()
var _tasks: VBoxContainer = VBoxContainer.new()
var _reward: VBoxContainer = VBoxContainer.new()


func _ready() -> void:
	setup_page(&"quests", "quest")
	_suggest.extra[&"kind"] = func() -> PackedStringArray: return PackedStringArray(BF.api.registry.get_ids(&"objectives"))
	_suggest.extra[&"event"] = func() -> PackedStringArray:
		var result: PackedStringArray = PackedStringArray(["collected", "built", "photographed", "rescued", "activated", "destroyed"])
		if _suggest.level != null:
			for object: BFObjectData in _suggest.level.objects:
				result.append(object.name)
		return result
	var add: MenuButton = MenuButton.new()
	add.text = "Add task ▾"
	add.flat = false
	for template: Array in TEMPLATES:
		add.get_popup().add_item(str(template[0]))
	add.get_popup().index_pressed.connect(add_task)
	add_child(BFEditorUI.row([_title, BFEditorUI.button("Save", save), add]))
	var split: HSplitContainer = HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(split)
	split.add_child(library)
	var columns: HBoxContainer = HBoxContainer.new()
	columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(columns)
	for box: VBoxContainer in [_talk, _tasks, _reward] as Array[VBoxContainer]:
		var scroll: ScrollContainer = BFEditorUI.scroll(box)
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		columns.add_child(scroll)
	add_child(_status)
	open_first()


func _make_new() -> Resource:
	var quest: BFQuest = BFQuest.new()
	quest.start_lines = [BFDialogueLine.make("Hello! Can you help me?")]
	quest.waiting_lines = [BFDialogueLine.make("Any luck yet?")]
	quest.thanks_lines = [BFDialogueLine.make("Wonderful! Thank you!")]
	var worlds: Array[StringName] = BF.api.content.get_ids(&"worlds")
	quest.world = worlds[0] if not worlds.is_empty() else &""
	return quest


func add_task(index: int) -> void:
	var quest: BFQuest = item as BFQuest
	var task: BFObjectiveData = BFObjectiveData.new()
	task.id = StringName("task_%d" % (quest.objectives.size() + 1))
	task.kind = TEMPLATES[index][1]
	task.text = TEMPLATES[index][2]
	task.amount = TEMPLATES[index][3]
	task.event = TEMPLATES[index][4]
	task.step = quest.objectives.size()
	change(quest, &"objectives", quest.objectives + ([task] as Array[BFObjectiveData]))


func _refresh() -> void:
	var quest: BFQuest = item as BFQuest
	var world: BFLevelDef = BF.api.content.get_item(&"worlds", quest.world) as BFLevelDef
	_suggest.level = world.load_section(0) if world != null else null
	BFEditorUI.clear(_talk)
	BFEditorUI.clear(_tasks)
	BFEditorUI.clear(_reward)
	_talk.add_child(BFEditorUI.heading("Conversation"))
	make_panel(_talk, quest, [], [&"display_name", &"description", &"world", &"start_lines", &"waiting_lines", &"thanks_lines"] as Array[StringName])
	_tasks.add_child(BFEditorUI.heading("Tasks"))
	make_panel(_tasks, quest, [], [&"objectives", &"shows", &"returns_to_giver", &"time_limit"] as Array[StringName])
	_reward.add_child(BFEditorUI.heading("Reward and rules"))
	make_panel(_reward, quest, [], [&"studs", &"gives_gold_brick", &"unlock_characters", &"unlock_vehicles", &"after_quest", &"after_level"] as Array[StringName])
	var problems: PackedStringArray = check(quest)
	_status.text = "✔ Ready to play" if problems.is_empty() else "✘ " + "   ✘ ".join(problems)


## Mistakes that would make a quest impossible.
static func check(quest: BFQuest) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	var world: BFLevelDef = BF.api.content.get_item(&"worlds", quest.world) as BFLevelDef
	var data: BFLevelData = world.load_section(0) if world != null else null
	if data == null:
		result.append("Choose a world.")
		return result
	if quest.objectives.is_empty():
		result.append("There are no tasks.")
	if not data.objects.any(func(object: BFObjectData) -> bool: return object.type == &"core.npc" and str(object.properties.get(&"quest", "")) == String(quest.id)):
		result.append("Nobody in the world gives this quest. Choose it at a Person.")
	for task: BFObjectiveData in quest.objectives:
		if task.kind in [&"core.defeat", &"core.collect", &"core.smash", &"core.no_defeat", &"core.time"] or (task.kind == &"core.race" and task.target.is_empty()):
			continue
		var wanted: String = String(task.target)
		var count: int = data.objects.filter(func(object: BFObjectData) -> bool:
			return object.name == wanted or (wanted.ends_with("*") and object.name.begins_with(wanted.trim_suffix("*")))).size()
		if count == 0:
			result.append("'%s' needs an object named '%s'." % [task.text, wanted])
		elif wanted.ends_with("*") and count < task.amount:
			result.append("'%s' needs %d objects, there are %d." % [task.text, task.amount, count])
		if task.kind == &"core.escort" and data.find(String(task.event)) == null:
			result.append("'%s' needs a destination. Write its name into 'event'." % task.text)
	return result
