class_name Wearable
extends Part
## Something worn on the body (Caves of Qud's equipment slots). It goes in the first of `slots`
## that the wearer's body has free, and adds `av` armour to each part in `covers`; with no
## `covers` it guards the part its slot is on (a buckler on the left arm guards that arm).

var slots: Array = []
var covers: Array = []
var av := 0
