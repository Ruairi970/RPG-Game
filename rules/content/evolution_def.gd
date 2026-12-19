class_name EvolutionDef
extends Resource
## Authored data for one evolution the System can offer.

const TIER_UNIVERSAL := 0
const TIER_DEED := 1
const TIER_HYBRID := 2

@export var id: String = ""
@export var display_name: String = ""
## Player-facing explanation, shown with the deeds that earned it.
@export_multiline var explanation: String = ""
## 0 universal fallback, 1 earned from deeds, 2 hybrid of several deeds. Higher tiers rank first.
@export var tier: int = TIER_DEED
## Every key needs at least `min_evidence` total evidence.
@export var requires_all: PackedStringArray = []
@export var min_evidence: int = 1
## If true, all required keys must share at least one encounter.
@export var requires_same_encounter: bool = false
## Owning any of these makes this evolution unavailable.
@export var excludes: PackedStringArray = []
@export var weight: int = 10
## Actions the hero gains on choosing this. A bigger number alone is never a branch.
@export var grants_actions: PackedStringArray = []
## What it costs, shown before confirming.
@export_multiline var cost: String = ""
