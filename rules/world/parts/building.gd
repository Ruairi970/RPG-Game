class_name Building
extends Part
## Something built at a hub: which kind it is and who built it. Its kind's properties
## (BuildingDef) say what it does.

var kind := ""
var owner := ""
var residents: PackedStringArray = []  # who lives here (a shelter's beds), by entity id
var worker := ""  # who works here each day, by entity id ("" for nobody)
var note := ""  # why its last dawn's work did nothing, in words ("" when it worked)
