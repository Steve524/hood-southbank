extends Node

# The Undertow: a sunken street below block 22, with tunnels to Cinders (16)
# and Night Bloom (20). Each of those two keeps SHAFT, measured from its block's
# centre, free for the stairs. They come up facing north, at the low z end.
const SHAFT := Rect2(9,6,5,10)
var city

func setup(main):
	city = main

# Ground only: a joining player needs it before their body arrives.
func dig():
	pass

func place():
	pass
