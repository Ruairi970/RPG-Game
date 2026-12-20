class_name MissileWeapon
extends Part
## A sling or a bow (Caves of Qud's missile weapons): load one piece of its ammunition, then
## loose it along an exact line. Penetration against the struck part's armour, as in melee.

var name := ""
var ammo := ""  # the blueprint id it fires
var damage := 1
var pv := 1
var max_pv := 3
var range := 8
var loaded := ""  # the entity id of the loaded ammunition, or ""
