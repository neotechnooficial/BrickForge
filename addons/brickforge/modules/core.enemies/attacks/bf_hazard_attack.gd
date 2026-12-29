@tool
class_name BFHazardAttack
extends BFEnemyAttack
## Circles on the ground turn into fire, or debris falls into them.

@export_enum("fire", "debris", "ice", "lightning") var kind: String = "debris"
@export_range(1, 30) var places: int = 5
@export_range(0.5, 8.0, 0.1) var radius: float = 1.6
## Seconds between the red circle and the damage.
@export_range(0.2, 5.0, 0.1) var delay: float = 1.2
@export_range(0.0, 2.0, 0.05) var pause: float = 0.25
## Share of the circles that are placed on heroes.
@export_range(0.0, 1.0, 0.05) var aimed: float = 0.5

const TAGS: Dictionary[String, StringName] = {"fire": &"heat", "ice": &"ice", "lightning": &"electric"}
const COLORS: Dictionary[String, Color] = {"fire": Color("ff7a1a"), "ice": Color("9fe8ff"), "lightning": Color("ffe95a"), "debris": Color("8a8f98")}

## [place, time]
var _marks: Array[Array] = []
var _made: int = 0


func get_title() -> String:
	return "Danger Zones"


func _begin(brain: BFEnemyBrain) -> void:
	brain.character.play_action(&"cast", 0.6)


func _tick(brain: BFEnemyBrain, _delta: float) -> bool:
	while _made < places and time >= _made * pause:
		_made += 1
		var point: Vector3 = pick_point(brain)
		var heroes: Array[BFCharacter] = brain.level.get_party().filter(func(hero: BFCharacter) -> bool: return hero.is_alive())
		if randf() < aimed and not heroes.is_empty():
			point = (heroes.pick_random() as BFCharacter).global_position
		point = BFDangerMark.find_ground(brain.character, point)
		BFDangerMark.show_at(brain.level, point, radius, delay)
		_marks.append([point, time + delay])
	for mark: Array in _marks.duplicate():
		if time >= float(mark[1]):
			_marks.erase(mark)
			_strike(brain, mark[0] as Vector3)
	return _made >= places and _marks.is_empty()


func _strike(brain: BFEnemyBrain, point: Vector3) -> void:
	var hit: BFHit = make_hit(brain, 3.0)
	if TAGS.has(kind):
		hit.tags.append(TAGS[kind])
	(BF.service(&"combat") as BFCombatSystem).hit_area(point + Vector3.UP * 0.5, radius, hit)
	var color: Color = COLORS[kind]
	if kind == "debris":
		BFVfx.get_default().brick_burst(point + Vector3.UP * 0.6, [color, color.darkened(0.3)], 8, 3.0)
	elif kind == "lightning":
		BFVfx.get_default().beam(point + Vector3.UP * 12.0, point, color, 0.15, 0.25)
	else:
		BFVfx.get_default().explosion(point, radius)
	BFVfx.get_default().ring(point, color, radius)
	BFAudio.get_default().play_at(&"break" if kind == "debris" else &"explosion", point, 1.2)
