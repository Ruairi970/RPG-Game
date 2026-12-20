class_name Hidden
extends Part
## Something you have not found yet (Caves of Qud's hidden objects). You find it by standing
## next to it when Dexterity + Ethera reaches `difficulty`, or by searching (+2), or by
## learning the secret named in `secret`. Until then it is not on its tile for you.

var difficulty := 8
var found := false
var secret := ""  # a secret id that, once you know it, finds this
