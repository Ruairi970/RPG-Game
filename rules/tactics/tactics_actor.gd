class_name TacticsActor
extends RefCounted
## Anything with a body on the grid: the hero, enemies, allies.

const TEAM_PLAYER := "player"
const TEAM_ENEMY := "enemy"
const TEAM_ALLY := "ally"

var id: String
var kind: String
var team: String
var body: Body
var pos := Vector2i.ZERO
var speed := 4
var strike := 1
var next_at := 0
var tags: PackedStringArray = []
## Parts this attacker aims at, cycling by attack count. Empty means the torso.
var aim_parts: PackedStringArray = []
var attacks_made := 0
var arrival := 0


func _init(actor_id: String = "", actor_kind: String = "", actor_team: String = TEAM_ENEMY, actor_body: Body = null) -> void:
	id = actor_id
	kind = actor_kind
	team = actor_team
	body = actor_body if actor_body != null else Body.humanoid()


func is_alive() -> bool:
	return not body.is_dead()


func has_tag(tag: String) -> bool:
	return tags.has(tag)
