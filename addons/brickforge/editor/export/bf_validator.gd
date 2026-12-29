@tool
class_name BFValidator
extends RefCounted
## Looks for mistakes in the whole project.

enum Kind { ERROR, WARNING, INFO }

## [kind, place, text]
var findings: Array[Array] = []


## [param parent] is any node in the tree; levels are built below it for a moment.
static func run(parent: Node, with_solver: bool = true) -> BFValidator:
	var result: BFValidator = BFValidator.new()
	result._check_modules()
	result._check_files()
	result._check_references()
	for category: StringName in [&"levels", &"worlds"] as Array[StringName]:
		for id: StringName in BF.api.content.get_ids(category):
			result.check_level(BF.api.content.get_item(category, id) as BFLevelDef, parent, with_solver)
	for id: StringName in BF.api.content.get_ids(&"quests"):
		for problem: String in BFQuestPage.check(BFQuests.find(id)):
			result._add(Kind.ERROR, "Quest %s" % id, problem)
	result._check_screens()
	for problem: String in BFEconomyReport.make().problems:
		result._add(Kind.WARNING, "Economy", problem)
	for locale: String in BFTranslations.get_locales(BF.api.config):
		var missing: int = BFTranslations.get_missing(BF.api, locale).size()
		if missing > 0:
			result._add(Kind.WARNING, "Language %s" % locale, "%d texts have no translation." % missing)
	return result


func _add(kind: Kind, place: String, text: String) -> void:
	findings.append([kind, place, text])


func count(kind: Kind) -> int:
	return findings.filter(func(entry: Array) -> bool: return entry[0] == kind).size()


func _check_modules() -> void:
	if BFEditorHost.instance != null:
		for id: StringName in BFEditorHost.instance.errors:
			_add(Kind.ERROR, "Module %s" % id, ", ".join(BFEditorHost.instance.errors[id]))
		for extension: BFEditorExtension in BFEditorHost.instance.extensions:
			for check: Callable in extension.project_checks:
				for problem: String in check.call() as PackedStringArray:
					_add(Kind.WARNING, "Module %s" % extension.manifest.id, problem)
	var packages: BFModulePackages = BFModulePackages.new()
	for manifest: BFModuleManifest in BFModuleResolver.discover(BFModuleResolver.PROJECT_ROOT, false):
		if not BF.api.config.is_module_enabled(manifest):
			continue
		if packages.get_lock_state(manifest) == "changed":
			_add(Kind.WARNING, "Module %s" % manifest.id, "Its files changed since it was installed. Look at it on the Modules page.")
		if BFModuleScanner.uses_network(manifest.folder):
			_add(Kind.WARNING, "Module %s" % manifest.id, "Uses the network. Players of the exported game should know that.")
	if str(ProjectSettings.get_setting("application/run/main_scene", "")).is_empty():
		_add(Kind.ERROR, "Project", "No main scene is set.")


## Resources that mention files which do not exist.
func _check_files() -> void:
	for path: String in BFContent.list_files(BF.api.config.content_root):
		for dependency: String in ResourceLoader.get_dependencies(path):
			var target: String = dependency.get_slice("::", 2) if dependency.contains("::") else dependency
			if not target.is_empty() and not ResourceLoader.exists(target):
				_add(Kind.ERROR, path.get_file(), "Needs the missing file %s" % target)


## Ids that point to nothing.
func _check_references() -> void:
	for category: StringName in BFContent.FOLDERS:
		for id: StringName in BF.api.content.get_ids(category):
			_check_ids(BF.api.content.get_item(category, id), "%s %s" % [String(category).trim_suffix("s").capitalize(), id], 0)


func _check_ids(resource: Resource, place: String, depth: int) -> void:
	if resource == null or depth > 4 or resource is BFBrickSet or resource is BFPropData:
		return
	for property: Dictionary in resource.get_property_list():
		if not int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE or not int(property["usage"]) & PROPERTY_USAGE_EDITOR:
			continue
		var field: StringName = property["name"]
		_check_value(field, resource.get(field), place, depth)


func _check_value(field: StringName, value: Variant, place: String, depth: int) -> void:
	var category: StringName = BFSuggest.CONTENT_FIELDS.get(field, &"")
	if value is Array:
		for entry: Variant in value as Array:
			_check_value(field, entry, place, depth)
	elif value is Resource:
		_check_ids(value as Resource, place, depth + 1)
	elif value is StringName and not category.is_empty() and not str(value).is_empty() and not BF.api.content.has_item(category, value as StringName):
		# A film can take place in a world.
		if field == &"stage_level" and BF.api.content.has_item(&"worlds", value as StringName):
			return
		_add(Kind.ERROR, place, "%s: '%s' does not exist." % [String(field).capitalize(), value])


func check_level(def: BFLevelDef, parent: Node, with_solver: bool) -> void:
	var place: String = def.display_name
	if def.sections.is_empty():
		_add(Kind.ERROR, place, "Has no sections.")
	for index: int in def.sections.size():
		var data: BFLevelData = def.load_section(index) if ResourceLoader.exists(def.sections[index]) else null
		var where: String = "%s, section %s" % [place, char(65 + index)] if def.sections.size() > 1 else place
		if data == null:
			_add(Kind.ERROR, where, "The file of the section is missing.")
			continue
		for object: BFObjectData in data.objects:
			for field: StringName in object.properties:
				_check_value(field, object.properties[field], "%s: %s" % [where, object.name], 0)
		if not with_solver:
			continue
		var solver: BFSolver = BFSolver.new(data, parent)
		if BFEditorHost.instance != null:
			for extension: BFEditorExtension in BFEditorHost.instance.extensions:
				solver.rules.append_array(extension.solver_rules)
		var report: BFSolver.Report = solver.check(def)
		if not report.can_finish:
			_add(Kind.ERROR, where, "The story cast cannot finish it.")
		for name: String in report.unreachable:
			_add(Kind.WARNING, where, "Nobody can reach '%s'." % name)
		for warning: String in report.warnings:
			_add(Kind.WARNING, where, warning)
		if def.stud_target > 0 and def.sections.size() == 1 and report.studs_all < def.stud_target:
			_add(Kind.WARNING, where, "The stud target is %d, but only %d studs can be found." % [def.stud_target, report.studs_all])


func _check_screens() -> void:
	for id: StringName in BF.api.content.get_ids(&"screens"):
		for data: BFWidgetData in BFScreenFlowPage.get_buttons(BF.api.content.get_item(&"screens", id) as BFScreenData):
			for part: String in str(data.properties.get(&"action", "")).split(";", false):
				var target: String = part.strip_edges()
				if target.begins_with("goto:") and not BF.api.content.has_item(&"screens", StringName(target.trim_prefix("goto:"))):
					_add(Kind.ERROR, "Screen %s" % id, "The button '%s' opens a screen that does not exist." % data.name)
