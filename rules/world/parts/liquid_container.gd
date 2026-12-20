class_name LiquidContainer
extends Part
## A waterskin or flask (Caves of Qud's liquid containers): it holds up to `capacity` drams of
## one liquid. A flask that `breaks` spills where it lands when thrown; a waterskin doesn't.

var liquid := ""
var drams := 0
var capacity := 32
var breaks := false
