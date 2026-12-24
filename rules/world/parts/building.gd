class_name Building
extends Part
## The core of something built at a hub: which kind it is, who built it, where it stands. Its kind's properties
## (BuildingDef) say what it does.

var kind := ""
var owner := ""
var residents: PackedStringArray = []  # who lives here (a shelter's beds), by entity id
var worker := ""  # who works here each day, by entity id ("" for nobody)
var note := ""  # why its last dawn's work did nothing, in words ("" when it worked)
var tiles: Array = []  # every tile it stands on (Vector2i)
var ground: Array = []  # [{"at": Vector2i, "was": terrain}] for its walls and doorways, given back when it comes down
var pieces: PackedStringArray = []  # its other pieces, by entity id
var turn := 0  # quarter turns clockwise
