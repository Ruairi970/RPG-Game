class_name Merchant
extends Part
## Someone who trades for a living. Each dawn they restock the goods they started with
## (by blueprint), never beyond that count.

var stock := PackedStringArray()  # blueprint ids, one per item they started with
var restocked := -1  # the dawn (days since the first 06:00) they last restocked at
