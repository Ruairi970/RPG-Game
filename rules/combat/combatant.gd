class_name Combatant
extends RefCounted
## Anything on the line that has a body and a team: the hero, enemies, allies.

const TEAM_PLAYER := "player"
const TEAM_ENEMY := "enemy"
const TEAM_ALLY := "ally"

var id: String
var kind: String
var team: String
var body: Body
var slot: int = 0
var depth: int = CombatLine.FRONT
var tags: PackedStringArray = []
var attack_damage: int = 1
## Parts this attacker aims at, cycling by turn. Empty means the torso.
var aim_parts: PackedStringArray = []
## Higher acts earlier in the round.
var speed: int = 3
## Bleeding parts: part id -> rounds left. Each round end costs that part 1 hp.
var bleeding: Dictionary = {}


func _init(combatant_id: String = "", combatant_kind: String = "", combatant_team: String = TEAM_ENEMY, combatant_body: Body = null) -> void:
	id = combatant_id
	kind = combatant_kind
	team = combatant_team
	body = combatant_body if combatant_body != null else Body.humanoid()


func is_alive() -> bool:
	return not body.is_dead()


func has_tag(tag: String) -> bool:
	return tags.has(tag)
