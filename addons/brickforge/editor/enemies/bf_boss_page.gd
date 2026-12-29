@tool
class_name BFBossPage
extends BFFighterPage
## Makes boss battles: phases with attack blocks, weaknesses, arena changes and helpers.

var selected_phase: int = 0

var _phase_panel: VBoxContainer = VBoxContainer.new()
var _rules: VBoxContainer = VBoxContainer.new()


func _ready() -> void:
	_suggest.extra[&"behavior"] = func() -> PackedStringArray: return PackedStringArray(BF.api.registry.get_ids(&"boss_behaviors"))
	_suggest.extra[&"action"] = func() -> PackedStringArray: return PackedStringArray(["open", "close", "show", "hide", "spawn", "destroy", "activate", "start", "stop"])
	setup_fighter(&"bosses", "boss", [["Phases", _phase_panel], ["Battle", _rules]])


func _make_new() -> Resource:
	var def: BFBossDefinition = BFBossDefinition.new()
	def.figure.height = 2.6
	def.figure.radius = 0.6
	def.figure.appearance.scale = 1.4
	var phase: BFBossPhase = BFBossPhase.new()
	phase.attacks = [BFMeleeAttack.new(), BFSlamAttack.new()]
	def.phases = [phase]
	return def


func get_def() -> BFBossDefinition:
	return item as BFBossDefinition


func _show_item() -> void:
	super()
	selected_phase = 0


func _refresh_tabs() -> void:
	var def: BFBossDefinition = get_def()
	selected_phase = clampi(selected_phase, 0, maxi(def.phases.size() - 1, 0))
	BFEditorUI.clear(_rules)
	make_panel(_rules, def, [&"id", &"figure", &"phases"] as Array[StringName])
	BFEditorUI.clear(_phase_panel)
	_phase_panel.add_child(BFEditorUI.label("The battle runs from left to right while the health goes down.", true))
	var bar: BFPhaseBar = BFPhaseBar.new()
	bar.show_boss(def, selected_phase)
	bar.phase_clicked.connect(func(index: int) -> void:
		selected_phase = index
		queue_refresh())
	_phase_panel.add_child(bar)
	_phase_panel.add_child(BFEditorUI.row([
		BFEditorUI.button("Add phase", add_phase), BFEditorUI.button("Copy phase", copy_phase),
		BFEditorUI.button("◀", move_phase.bind(-1), "Earlier"), BFEditorUI.button("▶", move_phase.bind(1), "Later"), BFEditorUI.button("Delete", delete_phase),
	]))
	if def.phases.is_empty():
		return
	var phase: BFBossPhase = def.phases[selected_phase]
	var hidden: Array[StringName] = []
	if selected_phase == 0:
		hidden = [&"trigger", &"at_health", &"after_seconds", &"trigger_name"]
	else:
		hidden = [&"at_health", &"after_seconds", &"trigger_name"]
		match phase.trigger:
			BFBossPhase.Trigger.HEALTH:
				hidden.erase(&"at_health")
			BFBossPhase.Trigger.TIME:
				hidden.erase(&"after_seconds")
			_:
				hidden.erase(&"trigger_name")
	if phase.vulnerable != BFBossPhase.Vulnerable.ONLY_TAGS:
		hidden.append(&"needed_tags")
	if phase.vulnerable != BFBossPhase.Vulnerable.WEAK_POINTS:
		hidden.append_array([&"weak_points", &"weak_point_hits", &"weak_point_damage"])
	make_panel(_phase_panel, phase, hidden)


func _set_phases(list: Array[BFBossPhase], select: int) -> void:
	selected_phase = select
	change(get_def(), &"phases", list)


## The new phase starts at half of the health that is left.
func add_phase() -> void:
	var list: Array[BFBossPhase] = get_def().phases.duplicate()
	var phase: BFBossPhase = BFBossPhase.new()
	if not list.is_empty():
		phase.at_health = snappedf((list[-1].at_health if list.size() > 1 else 1.0) * 0.5, 0.05)
	phase.attacks = [BFChargeAttack.new()]
	list.append(phase)
	_set_phases(list, list.size() - 1)


func copy_phase() -> void:
	if get_def().phases.is_empty():
		return
	var list: Array[BFBossPhase] = get_def().phases.duplicate()
	var copy: BFBossPhase = list[selected_phase].duplicate(true) as BFBossPhase
	copy.at_health = snappedf((list[selected_phase].at_health if selected_phase > 0 else 1.0) * 0.5, 0.05)
	list.insert(selected_phase + 1, copy)
	_set_phases(list, selected_phase + 1)


func move_phase(step: int) -> void:
	var goal: int = selected_phase + step
	if goal < 0 or goal >= get_def().phases.size():
		return
	var list: Array[BFBossPhase] = get_def().phases.duplicate()
	var phase: BFBossPhase = list[selected_phase]
	list.remove_at(selected_phase)
	list.insert(goal, phase)
	_set_phases(list, goal)


func delete_phase() -> void:
	if get_def().phases.is_empty():
		return
	var list: Array[BFBossPhase] = get_def().phases.duplicate()
	list.remove_at(selected_phase)
	_set_phases(list, maxi(selected_phase - 1, 0))


func add_attack(script: GDScript, values: Dictionary = {}) -> BFEnemyAttack:
	var phase: BFBossPhase = get_def().phases[selected_phase]
	var attack: BFEnemyAttack = script.new()
	for key: StringName in values:
		attack.set(key, values[key])
	var list: Array[BFEnemyAttack] = phase.attacks.duplicate()
	list.append(attack)
	change(phase, &"attacks", list)
	return attack
