@tool
class_name BFFigureAppearance
extends Resource
## Look of a figure: colors, parts and prints.

@export_group("Colors")
@export var skin: Color = Color("f2cd37")
@export var torso: Color = Color("c91a09")
@export var arms: Color = Color("c91a09")
@export var hands: Color = Color("f2cd37")
@export var hips: Color = Color("0055bf")
@export var legs: Color = Color("0055bf")
@export var hair: Color = Color("582a12")
@export var accent: Color = Color("a0a5a9")
## Color of the hat or helmet. Fully transparent uses the hair color.
@export var headgear_color: Color = Color(1.0, 1.0, 1.0, 0.0)
@export_group("Parts")
## LDraw part, or empty for none. Hair, hat or helmet.
@export var headgear: String = ""
@export var right_hand: String = ""
@export var left_hand: String = ""
@export var item_color: Color = Color("a0a5a9")
@export var back: String = ""
## LDraw part around the neck, such as a life vest or bandana.
@export var neck: String = ""
@export var cape: bool = false
@export_enum("none", "feathers", "bat", "insect", "machine") var wings: String = "none"
@export_enum("none", "lizard", "cat", "devil", "fluffy") var tail: String = "none"
## Color of wings and tail.
@export var extra_color: Color = Color("f4f4f4")
@export var short_legs: bool = false
@export_group("Prints")
## "none" leaves the head empty, for a painted face or an image.
@export_enum("smile", "happy", "serious", "angry", "scared", "beard", "moustache", "glasses", "lips", "robot", "skull", "none") var face: String = "smile"
## Faces for moments of the game. Automatic keeps the face when it has no matching mouth.
@export_enum("automatic", "smile", "happy", "serious", "angry", "scared", "lips") var angry_face: String = "automatic"
@export_enum("automatic", "smile", "happy", "serious", "angry", "scared", "lips") var scared_face: String = "automatic"
@export_enum("automatic", "smile", "happy", "serious", "angry", "scared", "lips") var happy_face: String = "automatic"
@export_enum("none", "armor", "jacket", "overalls", "stripes", "belt", "robe", "gear", "crown", "bones", "star") var torso_pattern: String = "none"
@export var torso_print: Texture2D
@export var torso_back_print: Texture2D
@export var legs_print: Texture2D
@export_group("Painted")
## Painted prints lie on top of the others.
@export var face_art: BFPrintArt
@export var torso_art: BFPrintArt
@export var torso_back_art: BFPrintArt
@export var legs_art: BFPrintArt
@export_group("Size")
@export_range(0.5, 3.0, 0.05) var scale: float = 1.0

const CHANGING_FACES: Array[String] = ["smile", "happy", "serious", "angry", "scared", "lips"]


## Name of the face for a mood: "", "angry", "scared" or "happy".
func get_face(mood: String) -> String:
	if mood.is_empty():
		return face
	var chosen: String = get(mood + "_face")
	if chosen != "automatic":
		return chosen
	return mood if face in CHANGING_FACES else face


func get_headgear_color() -> Color:
	return headgear_color if headgear_color.a > 0.0 else hair


## Textures for a side of the figure, lowest first: "torso", "torso_back", "legs" or "face".
func get_prints(side: String) -> Array[Texture2D]:
	var found: Array[Texture2D] = []
	match side:
		"torso":
			found.append(torso_print if torso_print != null else BFFigurePrints.get_torso(torso_pattern, accent))
			found.append(torso_art.get_texture() if torso_art != null else null)
		"torso_back":
			found.append(torso_back_print)
			found.append(torso_back_art.get_texture() if torso_back_art != null else null)
		"legs":
			found.append(legs_print)
			found.append(legs_art.get_texture() if legs_art != null else null)
		"face":
			found.append(face_art.get_texture() if face_art != null else null)
	return found.filter(func(texture: Texture2D) -> bool: return texture != null)
