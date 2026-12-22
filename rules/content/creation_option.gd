class_name CreationOption
extends Resource
## One choice in the character creator: an origin, a body, a trait, a bloodline or an archetype.
## Rules read `effects` tags; text is for the player.
##
## Effect tags: "speed:N", "torso:N", "pack:N", "light:N", "bandage:N", "limb_strike:N",
## "breakaway:N", "verb:<action>", or a flag such as "no_ambush", "loud", "bad_knee",
## "metal_sensed", "shortcut_both_ways", "safe_cables".

const KIND_ORIGIN := "origin"
const KIND_BODY := "body"
const KIND_TRAIT := "trait"
const KIND_BLOODLINE := "bloodline"
const KIND_ARCHETYPE := "archetype"
const KINDS: PackedStringArray = [KIND_ORIGIN, KIND_BODY, KIND_TRAIT, KIND_BLOODLINE, KIND_ARCHETYPE]
const ASPECTS: PackedStringArray = ["wild", "learned", "martial", "craft"]

@export var id: String = ""
@export var kind: String = KIND_TRAIT
@export var display_name: String = ""
@export_multiline var description: String = ""
## For traits: points it costs (bad traits are negative and give points back).
## For bodies: trait points it adds.
@export var points: int = 0
@export var effects: PackedStringArray = []
## Archetypes: the starting kit (Caves of Qud's callings). `equipped` are blueprint ids held or
## worn from the start; `gear` is what goes in the pack, as "item:count".
## (Origins carried gear in the retired side view; Q6 reads only archetypes' gear.)
@export var equipped: PackedStringArray = []
@export var gear: PackedStringArray = []
## Archetypes: the recipes and mods (RecipeDef ids) the kit's owner knows from the start.
@export var recipes: PackedStringArray = []
## Origins: skill uses ("skill:uses").
@export var skills: PackedStringArray = []
## Origins: the Aspects your history gives. Archetypes: the Aspects they need (all of them).
@export var aspects: PackedStringArray = []
## Bloodlines: the price, and two awakenings chosen by conduct at the threshold.
@export_multiline var price: String = ""
@export var awakenings: PackedStringArray = []  # "id|Name|evidence type|effect tag|description"
