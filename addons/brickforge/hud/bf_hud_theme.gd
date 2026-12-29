@tool
class_name BFHudTheme
extends Resource
## Fonts, colors and sounds of the HUD and all menus.

@export var id: StringName = &"theme"
@export var display_name: String = "Classic"
@export var font: Font
@export var title_font: Font
@export_range(8, 64) var font_size: int = 20
@export var text_color: Color = Color.WHITE
## Text on buttons and lists.
@export var button_text_color: Color = Color.WHITE
@export var outline_color: Color = Color(0.05, 0.06, 0.1)
@export_range(0, 16) var outline_size: int = 6
@export var accent: Color = Color("f2b705")
@export var panel_color: Color = Color(0.09, 0.12, 0.2, 0.88)
@export var button_color: Color = Color("2a5bd7")
@export var button_focus_color: Color = Color("f28c05")
@export_range(0, 40) var corner_radius: int = 10
@export var panel_texture: Texture2D
@export var move_sound: StringName = &"menu_move"
@export var accept_sound: StringName = &"menu_accept"

@export_group("Character icons")
## The ring around the icons of characters. A character can have its own.
@export var icon_border: bool = true
@export var icon_border_color: Color = Color("b9bbc4")
## The ring of the selected character.
@export var icon_selected_color: Color = Color("8f93d8")


func make_theme() -> Theme:
	var theme: Theme = Theme.new()
	theme.default_font_size = font_size
	if font != null:
		theme.default_font = font
	for type: StringName in [&"Label", &"Button", &"CheckButton", &"RichTextLabel"] as Array[StringName]:
		var is_button: bool = type == &"Button"
		theme.set_color(&"font_color", type, button_text_color if is_button else text_color)
		for state: StringName in [&"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color"] as Array[StringName]:
			theme.set_color(state, type, button_text_color if is_button else text_color)
		theme.set_color(&"font_focus_color", type, get_focus_text_color() if is_button else text_color)
		theme.set_color(&"font_outline_color", type, outline_color)
		# Dark text needs no dark outline.
		theme.set_constant(&"outline_size", type, 0 if is_button and button_text_color.get_luminance() < 0.4 else outline_size)
	theme.set_stylebox(&"panel", &"PanelContainer", make_panel(panel_color))
	theme.set_stylebox(&"panel", &"Panel", make_panel(panel_color))
	theme.set_stylebox(&"normal", &"Button", make_panel(button_color))
	theme.set_stylebox(&"hover", &"Button", make_panel(button_color.lightened(0.15)))
	theme.set_stylebox(&"pressed", &"Button", make_panel(button_color.darkened(0.2)))
	theme.set_stylebox(&"disabled", &"Button", make_panel(Color(0.3, 0.3, 0.35, 0.8)))
	var focus: StyleBoxFlat = make_panel(button_focus_color) as StyleBoxFlat
	focus.border_color = Color.WHITE
	focus.set_border_width_all(3)
	theme.set_stylebox(&"focus", &"Button", focus)
	return theme


## The text color that is easier to read on the selected button.
func get_focus_text_color() -> Color:
	var back: float = button_focus_color.get_luminance()
	return button_text_color if absf(button_text_color.get_luminance() - back) >= absf(text_color.get_luminance() - back) else text_color


func make_panel(color: Color) -> StyleBox:
	if panel_texture != null:
		var textured: StyleBoxTexture = StyleBoxTexture.new()
		textured.texture = panel_texture
		textured.set_texture_margin_all(panel_texture.get_width() / 3.0)
		textured.set_content_margin_all(10.0)
		textured.modulate_color = color
		return textured
	var flat: StyleBoxFlat = StyleBoxFlat.new()
	flat.bg_color = color
	flat.set_corner_radius_all(corner_radius)
	flat.set_content_margin_all(10.0)
	return flat
