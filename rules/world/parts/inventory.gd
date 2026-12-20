class_name Inventory
extends Part
## Entity ids carried, in pick-up order.

var items: PackedStringArray = []
var wielded := ""  # the carried item held as a weapon, or ""
