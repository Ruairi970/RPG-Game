class_name MeleeWeapon
extends Part
## A natural or held weapon. Penetration against armour sets how many times damage lands.

var name := ""
var damage := 1
var pv := 1
var max_pv := 3
var rider := ""  # "", "bleed", "sever" or "daze" (recorded only in Bones 1)
