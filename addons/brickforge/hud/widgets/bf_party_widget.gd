@tool
class_name BFPartyWidget
extends BFWidget
## Faces of the whole party. The current character is highlighted.

@export_range(16.0, 120.0) var picture_size: float = 40.0
@export var highlight: Color = Color("ffd23c")

var value: String = ""


func _refresh(_delta: float) -> void:
	var id: Variant = BFBinding.read("player.id", player_index)
	value = str(id) if id != null else ""
	queue_redraw()


func _draw() -> void:
	var members: Variant = BFBinding.read("player.party", player_index)
	if members is not Array:
		return
	var place: float = 0.0
	for member: Dictionary in members:
		var center: Vector2 = Vector2(place + picture_size * 0.5, picture_size * 0.5)
		var def: BFCharacterDef = BF.api.content.get_item(&"characters", member["id"] as StringName) as BFCharacterDef
		var border: Color = highlight if str(member["id"]) == value else BFPortraits.get_border(def, look if look != null else BFHudTheme.new())
		BFPortraits.draw_badge(self, member["portrait"] as Texture2D, center, picture_size * 0.5, Color("2a5bd7"), border)
		place += picture_size + 6.0
