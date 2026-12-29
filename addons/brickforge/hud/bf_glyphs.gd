@tool
class_name BFGlyphs
extends RefCounted
## Names and colors of keys and gamepad buttons. They follow the device a player uses.

const XBOX: Dictionary[int, String] = {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_START: "Menu", JOY_BUTTON_BACK: "View", JOY_BUTTON_LEFT_STICK: "LS", JOY_BUTTON_RIGHT_STICK: "RS",
	JOY_BUTTON_DPAD_UP: "Up", JOY_BUTTON_DPAD_DOWN: "Down", JOY_BUTTON_DPAD_LEFT: "Left", JOY_BUTTON_DPAD_RIGHT: "Right",
	BFInputBindings.TRIGGER_LEFT: "LT", BFInputBindings.TRIGGER_RIGHT: "RT",
}
const SHAPES: Dictionary[int, String] = {JOY_BUTTON_A: "✕", JOY_BUTTON_B: "○", JOY_BUTTON_X: "□", JOY_BUTTON_Y: "△", JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1", JOY_BUTTON_START: "Options", BFInputBindings.TRIGGER_LEFT: "L2", BFInputBindings.TRIGGER_RIGHT: "R2"}
const SWITCHED: Dictionary[int, String] = {JOY_BUTTON_A: "B", JOY_BUTTON_B: "A", JOY_BUTTON_X: "Y", JOY_BUTTON_Y: "X", JOY_BUTTON_LEFT_SHOULDER: "L", JOY_BUTTON_RIGHT_SHOULDER: "R", JOY_BUTTON_START: "+", BFInputBindings.TRIGGER_LEFT: "ZL", BFInputBindings.TRIGGER_RIGHT: "ZR"}
const COLORS: Dictionary[int, Color] = {JOY_BUTTON_A: Color("3fae49"), JOY_BUTTON_B: Color("d6403a"), JOY_BUTTON_X: Color("2f74c9"), JOY_BUTTON_Y: Color("e0b020")}
const AXIS_NAMES: Dictionary[StringName, String] = {&"move_left": "Stick", &"move_right": "Stick", &"move_up": "Stick", &"move_down": "Stick"}


## Actions such as "jump". An empty text means that nothing is set.
static func get_text(action: StringName, device: int) -> String:
	if device == BFPlayer.KEYBOARD:
		return BFInputBindings.get_key_name(BFInputBindings.get_key(action))
	var button: int = BFInputBindings.get_button(action)
	if button < 0:
		return AXIS_NAMES.get(action, "")
	var pad: String = Input.get_joy_name(device).to_lower() if device >= 0 else ""
	var names: Dictionary[int, String] = XBOX
	if pad.contains("ps") or pad.contains("dualsense") or pad.contains("dualshock"):
		names = SHAPES
	elif pad.contains("switch") or pad.contains("nintendo"):
		names = SWITCHED
	return names.get(button, XBOX.get(button, str(button)))


static func is_round(action: StringName, device: int) -> bool:
	return device != BFPlayer.KEYBOARD and COLORS.has(BFInputBindings.get_button(action))


static func get_color(action: StringName, device: int) -> Color:
	return COLORS.get(BFInputBindings.get_button(action), Color("30343e")) if device != BFPlayer.KEYBOARD else Color("30343e")


static func get_device(player_index: int) -> int:
	var player: BFPlayer = BF.api.players.get_player(player_index)
	return player.device if player != null else BFPlayer.KEYBOARD
