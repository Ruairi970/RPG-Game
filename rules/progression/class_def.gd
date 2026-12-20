class_name ClassDef
extends Resource
## A class the System can offer at the class gate. Earned by recorded deeds
## (the journal), except the archetype's baseline, which is always offered.
##
## Requirement strings: "kind|count|distinct_field|after_kind|label"
##   kind: journal event kind; count: how many needed;
##   distinct_field: count different values of this field instead of events ("" = events);
##   after_kind: only events recorded after the first event of this kind ("" = any);
##   label: plain words for the player.

@export var id: String = ""
@export var archetype: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var baseline: bool = false
@export var requirements: PackedStringArray = []
## Strength, Dexterity, Constitution, Ethera, Regeneration per level from 6. Sums to 5.
@export var growth: PackedInt32Array = [1, 1, 1, 1, 1]
@export var actions: PackedStringArray = []
@export_multiline var hint: String = ""
@export_multiline var trade_off: String = ""
