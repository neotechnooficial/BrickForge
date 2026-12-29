@tool
class_name BFBossPhase
extends Resource
## One part of a boss battle.

enum Trigger { HEALTH, TIME, OBJECTIVE, EVENT }
enum Vulnerable { ALWAYS, AFTER_ATTACK, WEAK_POINTS, ONLY_TAGS }

@export var display_name: String = ""

@export_group("Start")
## The first phase always starts at once.
@export var trigger: BFBossPhase.Trigger = Trigger.HEALTH
## Starts when this part of the health is left.
@export_range(0.0, 1.0, 0.05) var at_health: float = 0.5
## Seconds after the phase before.
@export var after_seconds: float = 30.0
## Objective id, signal of the Logic Graph, or "object:event".
@export var trigger_name: String = ""
@export var changes: Array[BFArenaChange] = []

@export_group("Attacks")
@export var attacks: Array[BFEnemyAttack] = []
@export_enum("in order", "random") var order: String = "in order"
@export_range(0.0, 10.0, 0.1) var pause: float = 1.2
@export_range(0.2, 3.0, 0.1) var speed_factor: float = 1.0

@export_group("Weakness")
## Always; while it rests after an attack; at glowing points; or only with the tags below, such as "cannon".
@export var vulnerable: BFBossPhase.Vulnerable = Vulnerable.ALWAYS
@export var needed_tags: Array[StringName] = [&"cannon"]
## Places on the figure, in meters from its feet. +Z is the front.
@export var weak_points: PackedVector3Array = PackedVector3Array()
@export_range(1, 20) var weak_point_hits: int = 2
## Half hearts the boss loses for each destroyed point.
@export_range(1, 100) var weak_point_damage: int = 5

@export_group("Helpers")
@export var helper: StringName = &""
@export_range(0, 12) var helper_count: int = 0
## 0 calls them once.
@export_range(0.0, 60.0, 0.5) var helpers_every: float = 0.0

@export_group("Words")
@export var lines: PackedStringArray = PackedStringArray()
