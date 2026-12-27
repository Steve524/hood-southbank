extends Node

# Moving cars. One clockwise loop round every block, in the right-hand lane:
# neighbouring blocks give each street its other direction, and cars that only
# turn right never cross each other.
const LANE := 21.5    # from the block's centre; the road's centre is at 24
const TURN := 5.0     # corner radius
const CAP := 16       # the game allows 8 cars in the whole city
const PlayerViews := preload("res://scripts/core/player_views.gd")
var director
var normal := 0

func bind(world):
	director = null
	for n in world.find_children("*","Node",true,false):
		if n.get_script() and n.get_script().resource_path.ends_with("mavs_traffic_director.gd"):
			director = n
			normal = n.hard_cap
			return

# The old town keeps its own limit until someone is down here.
func _process(_delta):
	if !is_instance_valid(director): return
	var here = false
	for p in PlayerViews.points(get_tree()): here = here or (p.z>214 and absf(p.x-1)<157)
	director.hard_cap = CAP if here else normal

func place(world, i, p):
	if i>=42: return # the last row fronts the canal walk
	var lane = MavsTrafficPath.new()
	lane.name = "SouthLoop%d" % i
	lane.vehicle_count = 2
	lane.cruise_speed = 9
	lane.auto_link_radius = 0
	lane.curve = Curve3D.new()
	var c = LANE-TURN
	for j in 4:
		for k in 5:
			var v = Vector3(c,0,-c)+Vector3(0,0,-TURN).rotated(Vector3.UP,-PI/8*k)
			lane.curve.add_point(p+v.rotated(Vector3.UP,-PI/2*j)-Vector3.UP*0.09)
	lane.curve.add_point(lane.curve.get_point_position(0))
	world.get_node("VehicleRoutes/Lanes").add_child(lane)
