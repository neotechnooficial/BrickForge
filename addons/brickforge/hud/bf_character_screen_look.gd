@tool
class_name BFCharacterScreenLook
extends Resource
## How the character screen of Free Play looks. Made on the page "HUD & Menus", tab "Character screen".

@export_group("Layout")
## Where the large picture, the name and the abilities are.
@export_enum("top", "bottom", "left", "right") var details: String = "top"
## Text above everything, such as "Choose your hero". Empty shows none.
@export var title: String = ""
## Largest size of the icons. Many characters get smaller icons, so everything fits.
@export_range(60, 260, 4) var icon_size: int = 140
## Icons in one row. 0 chooses it automatically.
@export_range(0, 20) var columns: int = 0
@export var show_studs: bool = true
@export var show_picture: bool = true
@export var show_name: bool = true
## Abilities of the selected character: with explanation, only names, or nothing.
@export_enum("full", "names", "none") var abilities: String = "full"
@export var show_buttons: bool = true

@export_group("Icons")
@export_enum("round", "rounded", "square") var icon_shape: String = "round"
## Empty space between two icons. 0.1 is a tenth of an icon.
@export_range(0.0, 0.5, 0.01) var icon_gap: float = 0.1
@export var icon_background: Color = Color(0.02, 0.02, 0.03)
## How much larger the selected icon is.
@export_range(1.0, 1.8, 0.02) var selected_scale: float = 1.42

@export_group("Characters")
@export_enum("group", "name", "unlocked_first") var sort_by: String = "group"
## Ids of characters that come first, in this order.
@export var first_characters: Array[StringName] = []
## Characters that can be bought now.
@export_enum("padlock", "dark_shape", "picture") var for_sale_icon: String = "padlock"
## Characters that cannot be had yet.
@export_enum("dark_shape", "question_mark", "picture", "hidden") var locked_icon: String = "dark_shape"
## Asks once more before studs are spent. Only when characters are sold on this screen.
@export var ask_before_buying: bool = true

@export_group("Colors")
@export var background: Color = Color(0.0, 0.0, 0.0, 0.9)
## Fills the screen behind the icons. The background color lies on top of it.
@export var background_picture: Texture2D
## Off uses the colors of the theme.
@export var own_colors: bool = false
@export var name_color: Color = Color.WHITE
@export var text_color: Color = Color.WHITE
@export var ability_color: Color = Color("f2b705")
@export var selected_color: Color = Color("8f93d8")
@export var border_color: Color = Color("b9bbc4")
@export_range(0.6, 1.4, 0.05) var text_scale: float = 1.0


## The look of the project, or the default one.
static func get_current() -> BFCharacterScreenLook:
	var chosen: BFCharacterScreenLook = BF.api.config.character_screen as BFCharacterScreenLook
	return chosen if chosen != null else BFCharacterScreenLook.new()


## 1 is a circle, 0 a square.
func get_corner() -> float:
	return {"rounded": 0.45, "square": 0.0}.get(icon_shape, 1.0)
