@tool
class_name BFLanguagePage
extends VBoxContainer
## Translations of all texts in the game.

const ROWS: int = 60

var locale: String = ""
var texts: Dictionary[String, String] = {}

var _choice: OptionButton
var _list: GridContainer = GridContainer.new()
var _status: Label
var _only_missing: CheckBox = CheckBox.new()
var _page: int = 0


func _ready() -> void:
	_choice = BFEditorUI.option(PackedStringArray(), -1, func(index: int) -> void: open(_choice.get_item_text(index)))
	_only_missing.text = "Only missing"
	_only_missing.toggled.connect(func(_on: bool) -> void:
		_page = 0
		refresh())
	add_child(BFEditorUI.row([
		_choice, BFEditorUI.button("Add language…", func() -> void: BFEditorUI.ask_text(self, "Language code, such as de, fr or pt_BR", "", add_language)),
		BFEditorUI.button("Save", save), _only_missing,
		BFEditorUI.button("◀", func() -> void: _turn(-1)), BFEditorUI.button("▶", func() -> void: _turn(1)),
	]))
	add_child(BFEditorUI.label("Left: the text of the game. Right: the translation. Keep words in {curly braces} as they are.", true))
	_list.columns = 2
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(BFEditorUI.scroll(_list))
	_status = BFEditorUI.label("", true)
	add_child(_status)
	_fill_choice()


func _fill_choice() -> void:
	_choice.clear()
	var locales: PackedStringArray = BFTranslations.get_locales(BF.api.config)
	for id: String in locales:
		_choice.add_item(id)
	if not locales.is_empty():
		open(locale if locale in locales else locales[0])
	else:
		_status.text = "No other languages yet."


func add_language(code: String) -> void:
	var clean: String = TranslationServer.standardize_locale(code.strip_edges())
	if clean.is_empty() or TranslationServer.get_language_name(clean.get_slice("_", 0)).is_empty() or not clean.is_valid_filename():
		_status.text = "'%s' is not a language code." % code
		return
	if clean not in BFTranslations.get_locales(BF.api.config):
		BFTranslations.save_texts(BF.api.config, clean, {} as Dictionary[String, String])
	locale = clean
	_fill_choice()
	open(clean)


func open(id: String) -> void:
	locale = id
	texts = BFTranslations.load_texts(BF.api.config, id)
	for index: int in _choice.item_count:
		if _choice.get_item_text(index) == id:
			_choice.select(index)
	_page = 0
	refresh()


func _turn(step: int) -> void:
	_page = maxi(_page + step, 0)
	refresh()


func refresh() -> void:
	BFEditorUI.clear(_list)
	if locale.is_empty():
		return
	var all: PackedStringArray = BFTranslations.collect(BF.api)
	var missing: int = 0
	var shown: PackedStringArray = PackedStringArray()
	for text: String in all:
		var is_missing: bool = str(texts.get(text, "")).is_empty()
		missing += int(is_missing)
		if is_missing or not _only_missing.button_pressed:
			shown.append(text)
	_page = clampi(_page, 0, maxi(ceili(float(shown.size()) / ROWS) - 1, 0))
	for text: String in shown.slice(_page * ROWS, (_page + 1) * ROWS):
		var source: Label = BFEditorUI.label(text)
		source.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		source.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_list.add_child(source)
		var input: LineEdit = LineEdit.new()
		input.text = str(texts.get(text, "")).c_escape()
		input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		input.text_changed.connect(func(value: String) -> void: texts[text] = value.c_unescape())
		_list.add_child(input)
	_status.text = "%s: %d texts, %d missing. Page %d." % [TranslationServer.get_locale_name(locale), all.size(), missing, _page + 1]


func save() -> void:
	if not locale.is_empty() and BFTranslations.save_texts(BF.api.config, locale, texts) == OK:
		refresh()
		_status.text = "Saved. " + _status.text
