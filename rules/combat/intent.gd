class_name Intent
extends RefCounted
## A telegraphed enemy action, visible to the player before it resolves.

const ATTACK := "attack"
const WAIT := "wait"

## Why an intent aims where it does. Player-made noise gives the player credit.
const CAUSE_PREFERENCE := "preference"
const CAUSE_PLAYER_NOISE := "player_noise"

var actor_id: String
var kind: String = WAIT
var target_slot: int = -1
var target_part: String = "torso"
var damage: int = 0
var cause: String = CAUSE_PREFERENCE
## Who the attack was meant for when it was aimed. Used to detect interceptions.
var intended_victim_id: String = ""


func to_dict() -> Dictionary:
	return {
		"actor_id": actor_id, "kind": kind, "target_slot": target_slot,
		"target_part": target_part, "damage": damage, "cause": cause,
		"intended_victim_id": intended_victim_id,
	}
