@tool
class_name BFModulePackages
extends RefCounted
## Installs, exports and remembers modules. Nothing here runs code of a module.

const LOCK_FILE: String = "modules.lock"
const MAX_FILES: int = 4000
const MAX_TOTAL_BYTES: int = 512 * 1024 * 1024
## Written again by Godot, so they do not count as changes.
const GENERATED: PackedStringArray = ["uid", "import"]
## Line ends of these files differ between computers.
const TEXT_TYPES: PackedStringArray = ["gd", "json", "md", "tres", "tscn", "txt", "cfg", "gdshader", "gdshaderinc", "svg", "csv", "cs"]

## Folder of the modules of this project. Tests use another one.
var root: String = BFModuleResolver.PROJECT_ROOT
var staging: String = "user://brickforge_staging"
var backups: String = "user://brickforge_backups"
## Modules that all projects of this computer user can install with one click.
var library: String = get_library_folder()


## A module that waits for a decision.
class Package:
	extends RefCounted
	var manifest: BFModuleManifest
	var folder: String
	var source: String
	var findings: Array[Dictionary] = []
	var sha256: String
	var error: String = ""
	## Version that is installed now, or empty.
	var replaces: String = ""


## user:// belongs to one project, so the library lives beside it.
static func get_library_folder() -> String:
	return OS.get_data_dir().path_join("BrickForge").path_join("library")


# --- Look at a package -------------------------------------------------------------------------

func inspect_zip(path: String) -> Package:
	var package: Package = Package.new()
	package.source = path.get_file()
	var zip: BFSafeZip = BFSafeZip.open(path)
	if not zip.is_ok():
		package.error = zip.error
		return package
	var manifests: Array[String] = []
	for name: String in zip.files:
		if name.get_file() == BFModuleManifest.FILE_NAME and name.count("/") <= 1:
			manifests.append(name)
	if manifests.size() != 1:
		package.error = "The zip must contain exactly one module, with module.json at the top or in one folder."
		zip.close()
		return package
	var prefix: String = manifests[0].trim_suffix(BFModuleManifest.FILE_NAME)
	var id: String = _read_id(zip.read_text(manifests[0]))
	if id.is_empty():
		package.error = "module.json has no valid id."
		zip.close()
		return package
	var target: String = _prepare_staging(id)
	for name: String in zip.files:
		if not name.begins_with(prefix):
			package.error = "The zip contains files beside the module: %s" % name
			break
		package.error = _write(target.path_join(name.trim_prefix(prefix)), zip.read(name))
		if not package.error.is_empty():
			break
	zip.close()
	return _finish(package, target)


func inspect_folder(path: String) -> Package:
	var package: Package = Package.new()
	package.source = path
	var file: FileAccess = FileAccess.open(path.path_join(BFModuleManifest.FILE_NAME), FileAccess.READ)
	var id: String = _read_id(file.get_as_text()) if file != null and file.get_length() <= BFModuleManifest.MAX_BYTES else ""
	if id.is_empty():
		package.error = "The folder has no module.json with a valid id."
		return package
	var target: String = _prepare_staging(id)
	package.error = copy_folder(path, target)
	return _finish(package, target)


static func _read_id(text: String) -> String:
	var data: Variant = BFSafeData.parse_json(text)
	var id: String = str((data as Dictionary).get("id", "")) if data is Dictionary else ""
	return id if BFIds.is_namespaced(StringName(id)) and BFSafeZip.is_safe_name(id) and not id.contains("/") else ""


func _finish(package: Package, folder: String) -> Package:
	package.folder = folder
	if not package.error.is_empty():
		return package
	package.manifest = BFModuleManifest.from_folder(folder)
	if not package.manifest.is_valid():
		package.error = " ".join(package.manifest.errors)
	elif FileAccess.file_exists(BFModuleResolver.BUILT_IN_ROOT.path_join(String(package.manifest.id)).path_join(BFModuleManifest.FILE_NAME)):
		package.error = "'%s' is the id of a built-in module." % package.manifest.id
	package.findings = BFModuleScanner.scan_folder(folder)
	package.sha256 = hash_folder(folder)
	var current: String = root.path_join(String(package.manifest.id))
	if FileAccess.file_exists(current.path_join(BFModuleManifest.FILE_NAME)):
		package.replaces = BFModuleManifest.from_folder(current).version
	return package


func _prepare_staging(id: String) -> String:
	var target: String = staging.path_join(id)
	_delete_folder(target, staging)
	return target


# --- Install and export ------------------------------------------------------------------------

## Copies an inspected package into the project. Returns an error text, or nothing.
func install(package: Package) -> String:
	if not package.error.is_empty():
		return package.error
	# The files could have changed while the dialog was open.
	if hash_folder(package.folder) != package.sha256:
		return "The files changed while you were reading. Try again."
	var id: String = String(package.manifest.id)
	var target: String = root.path_join(id)
	if DirAccess.dir_exists_absolute(target):
		var kept: String = backups.path_join("%s_%s" % [id, Time.get_datetime_string_from_system().replace(":", "-")])
		var problem: String = copy_folder(target, kept)
		if not problem.is_empty():
			return "The old version could not be backed up: %s" % problem
		_delete_folder(target, root)
	var error: String = copy_folder(package.folder, target)
	if not error.is_empty():
		return error
	_delete_folder(package.folder, staging)
	var lock: Dictionary = read_lock()
	lock[id] = {"version": package.manifest.version, "sha256": package.sha256, "source": package.source.get_file(), "installed": Time.get_date_string_from_system()}
	return _write_lock(lock)


## Writes a module into a zip that another project can install.
static func export_zip(folder: String, path: String) -> String:
	var packer: ZIPPacker = ZIPPacker.new()
	if packer.open(path) != OK:
		return "The zip could not be created."
	for name: String in BFModuleScanner.list_files(folder):
		packer.start_file(folder.get_file().path_join(name))
		packer.write_file(FileAccess.get_file_as_bytes(folder.path_join(name)))
		packer.close_file()
	return "" if packer.close() == OK else "The zip could not be written."


func add_to_library(manifest: BFModuleManifest) -> String:
	DirAccess.make_dir_recursive_absolute(library)
	return export_zip(manifest.folder, library.path_join("%s-%s.zip" % [manifest.id, manifest.version]))


func list_library() -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for name: String in DirAccess.get_files_at(library) if DirAccess.dir_exists_absolute(library) else PackedStringArray():
		if name.ends_with(".zip"):
			result.append(name)
	return result


# --- Lock file ---------------------------------------------------------------------------------

func read_lock() -> Dictionary:
	var path: String = root.path_join(LOCK_FILE)
	if not FileAccess.file_exists(path):
		return {}
	var data: Variant = BFSafeData.parse_json(FileAccess.get_file_as_string(path))
	return data if data is Dictionary else {}


func _write_lock(lock: Dictionary) -> String:
	return _write(root.path_join(LOCK_FILE), JSON.stringify(lock, "\t", true).to_utf8_buffer())


## "" when nobody installed it from outside, "same" or "changed".
func get_lock_state(manifest: BFModuleManifest) -> String:
	var entry: Variant = read_lock().get(String(manifest.id))
	if entry is not Dictionary:
		return ""
	return "same" if (entry as Dictionary).get("sha256", "") == hash_folder(manifest.folder) else "changed"


## The owner looked at the changes and accepts them.
func accept_changes(manifest: BFModuleManifest) -> String:
	var lock: Dictionary = read_lock()
	var entry: Dictionary = lock.get(String(manifest.id), {})
	entry["sha256"] = hash_folder(manifest.folder)
	entry["version"] = manifest.version
	lock[String(manifest.id)] = entry
	return _write_lock(lock)


## One hash for names and content of all files.
static func hash_folder(folder: String) -> String:
	var context: HashingContext = HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	for name: String in BFModuleScanner.list_files(folder):
		if name.get_extension() in GENERATED:
			continue
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(folder.path_join(name))
		if name.get_extension().to_lower() in TEXT_TYPES:
			bytes = bytes.get_string_from_utf8().replace("\r\n", "\n").to_utf8_buffer()
		# The length keeps the border between two files clear.
		context.update(("%s\n%d\n" % [name, bytes.size()]).to_utf8_buffer())
		if not bytes.is_empty():
			context.update(bytes)
	return context.finish().hex_encode()


# --- Files -------------------------------------------------------------------------------------

static func copy_folder(from: String, to: String) -> String:
	var problem: String = _find_link(from, 0)
	if not problem.is_empty():
		return problem
	var names: PackedStringArray = BFModuleScanner.list_files(from)
	if names.size() > MAX_FILES:
		return "The module has too many files."
	var total: int = 0
	for name: String in names:
		var file: FileAccess = FileAccess.open(from.path_join(name), FileAccess.READ)
		if file == null:
			return "%s cannot be read." % name
		total += file.get_length()
		if total > MAX_TOTAL_BYTES:
			return "The module is too large."
		var error: String = _write(to.path_join(name), file.get_buffer(file.get_length()))
		if not error.is_empty():
			return error
	return ""


static func _find_link(folder: String, depth: int) -> String:
	var directory: DirAccess = DirAccess.open(folder)
	if directory == null:
		return "The folder cannot be opened."
	if depth > 12:
		return "The folders are nested too deeply."
	directory.include_hidden = true
	for name: String in directory.get_files() + directory.get_directories():
		if directory.is_link(name):
			return "'%s' is a link to another place. Links are not allowed." % name
	for name: String in directory.get_directories():
		var problem: String = _find_link(folder.path_join(name), depth + 1)
		if not problem.is_empty():
			return problem
	return ""


static func _write(path: String, bytes: PackedByteArray) -> String:
	if path.ends_with("/"):
		return ""
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return "%s could not be written." % path
	file.store_buffer(bytes)
	return ""


## Deletes only direct children of [param inside], so a wrong name cannot delete anything else.
static func _delete_folder(folder: String, inside: String) -> void:
	if folder.get_base_dir() != inside.trim_suffix("/") or folder.get_file() in ["", ".", ".."] or not DirAccess.dir_exists_absolute(folder):
		return
	_delete_tree(folder)


static func _delete_tree(folder: String) -> void:
	var directory: DirAccess = DirAccess.open(folder)
	if directory == null:
		return
	directory.include_hidden = true
	for name: String in directory.get_directories():
		if directory.is_link(name):
			directory.remove(name)
		else:
			_delete_tree(folder.path_join(name))
	for name: String in directory.get_files():
		directory.remove(name)
	DirAccess.remove_absolute(folder)
