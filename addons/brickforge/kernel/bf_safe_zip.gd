@tool
class_name BFSafeZip
extends RefCounted
## Reads zip files from other people. Checks names and unpacked sizes before anything is unpacked.

const MAX_FILES: int = 4000
const MAX_FILE_BYTES: int = 64 * 1024 * 1024
const MAX_TOTAL_BYTES: int = 512 * 1024 * 1024

## File name -> unpacked size.
var files: Dictionary[String, int] = {}
var error: String = ""

var _reader: ZIPReader = ZIPReader.new()


static func open(path: String) -> BFSafeZip:
	var zip: BFSafeZip = BFSafeZip.new()
	zip.error = zip._read_directory(path)
	if zip.error.is_empty() and zip._reader.open(path) != OK:
		zip.error = "The file is not a readable zip."
	return zip


func is_ok() -> bool:
	return error.is_empty()


func read(name: String) -> PackedByteArray:
	return _reader.read_file(name) if is_ok() and files.has(name) else PackedByteArray()


func read_text(name: String) -> String:
	return read(name).get_string_from_utf8()


func close() -> void:
	_reader.close()


static func is_safe_name(name: String) -> bool:
	if name.is_empty() or name.begins_with("/") or name.contains("\\") or name.contains(":") or name.contains("\n"):
		return false
	for step: String in name.trim_suffix("/").split("/"):
		if step in ["", ".", ".."]:
			return false
	return true


## The list at the end of a zip holds the unpacked size of every file.
func _read_directory(path: String) -> String:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return "The file cannot be opened."
	var tail_size: int = mini(file.get_length(), 66000)
	file.seek(file.get_length() - tail_size)
	var tail: PackedByteArray = file.get_buffer(tail_size)
	var end: int = -1
	for at: int in range(tail.size() - 22, -1, -1):
		if tail.decode_u32(at) == 0x06054b50:
			end = at
			break
	if end < 0:
		return "The file is not a zip."
	var count: int = tail.decode_u16(end + 10)
	var size: int = tail.decode_u32(end + 12)
	var start: int = tail.decode_u32(end + 16)
	if count > MAX_FILES or count == 0xffff:
		return "The zip has too many files."
	if start + size > file.get_length() or size > 16 * 1024 * 1024:
		return "The zip is damaged."
	file.seek(start)
	var list: PackedByteArray = file.get_buffer(size)
	var at: int = 0
	var total: int = 0
	for index: int in count:
		if at + 46 > list.size() or list.decode_u32(at) != 0x02014b50:
			return "The zip is damaged."
		var bytes: int = list.decode_u32(at + 24)
		var name_size: int = list.decode_u16(at + 28)
		var skip: int = 46 + name_size + list.decode_u16(at + 30) + list.decode_u16(at + 32)
		var name: String = list.slice(at + 46, at + 46 + name_size).get_string_from_utf8()
		at += skip
		if not is_safe_name(name):
			return "The zip contains the unsafe file name '%s'." % name.left(80)
		total += bytes
		if bytes > MAX_FILE_BYTES or total > MAX_TOTAL_BYTES:
			return "The zip is too large when unpacked."
		if not name.ends_with("/"):
			files[name] = bytes
	return ""
