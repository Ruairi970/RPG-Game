class_name ItemContainer
extends Part
## A chest, crate or locker (Caves of Qud's containers): it holds things in its own Inventory.
## Someone may own it; taking from it while they see you is theft.

var owner := ""  # the entity id of whoever owns it, or ""
