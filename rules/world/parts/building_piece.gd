class_name BuildingPiece
extends Part
## One piece of a building that isn't its core (a second bunk, a log stack, a cot): it says which
## building it belongs to, so striking or pointing at it reaches the whole building.

var of := ""  # the core piece's entity id
