class_name MeleeWeapon
extends Part
## A natural or held weapon. Penetration against armour sets how many times damage lands.

var name := ""
var damage := 1
var pv := 1
var max_pv := 3
var rider := ""  # what a crit does, if not the class's: "bleed", "cleave", "daze" or "pierce"
## Caves of Qud's weapon classes: blade, axe, cudgel, long_blade, spear, or "" (natural).
var weapon_class := ""
