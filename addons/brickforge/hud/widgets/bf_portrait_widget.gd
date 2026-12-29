@tool
class_name BFPortraitWidget
extends BFWidget
## Face of the character the player controls.

@export var value: String = ""
@export var skin: Color = Color("f2cd37")
@export var hair: Color = Color("582a12")
@export var picture: Texture2D
## Behind the face. The ring around it belongs to the theme and to the character.
@export var frame_color: Color = Color("2a5bd7")


func _refresh(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var extent: float = minf(size.x, size.y)
	var center: Vector2 = Vector2.ONE * extent * 0.5
	var def: BFCharacterDef = BF.api.content.get_item(&"characters", StringName(value)) as BFCharacterDef if BF.api != null else null
	BFPortraits.draw_badge(self, picture, center, extent * 0.5, frame_color, BFPortraits.get_border(def, look if look != null else BFHudTheme.new()))
	if picture != null:
		return
	draw_rect(Rect2(center - Vector2(0.22, 0.2) * extent, Vector2(0.44, 0.44) * extent), skin)
	draw_rect(Rect2(center - Vector2(0.24, 0.28) * extent, Vector2(0.48, 0.14) * extent), hair)
	draw_circle(center + Vector2(-0.09, 0.0) * extent, extent * 0.035, Color.BLACK)
	draw_circle(center + Vector2(0.09, 0.0) * extent, extent * 0.035, Color.BLACK)
	draw_arc(center + Vector2(0.0, 0.05) * extent, extent * 0.1, 0.4, PI - 0.4, 10, Color.BLACK, extent * 0.025)
