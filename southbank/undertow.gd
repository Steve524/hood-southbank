extends Node

# The Undertow: a sunken street below block 22, with tunnels to Cinders (16)
# and Night Bloom (20). Each of those two keeps SHAFT, measured from its block's
# centre, free for the stairs. They come up facing north, at the low z end.
const SHAFT := Rect2(9,6,5,10)
const F := -4.2
const CEILING := -0.6
const WALL := 0.28
const PIT := Rect2(60,379,26,26)
const N_TUNNEL := Rect2(71,365,4,14)
const N_HALL := Rect2(71,360,16,5)
const CINDERS_SHAFT := Rect2(82,350,5,10)
const W_TUNNEL_A := Rect2(43,390,17,4)
const BAR := Rect2(15,382,28,20)
const W_TUNNEL_B := Rect2(-5,390,20,4)
const W_HALL_TOP := Rect2(-14,408,9,4)
const W_HALL_LEG := Rect2(-9,390,4,22)
const BLOOM_SHAFT := Rect2(-14,398,5,10)
const ROOMS := [N_TUNNEL,N_HALL,CINDERS_SHAFT,W_TUNNEL_A,BAR,W_TUNNEL_B,W_HALL_TOP,W_HALL_LEG,BLOOM_SHAFT]
var city
var rooms := []

func setup(main):
	city = main
	rooms = []
	for r in ROOMS:
		# AABB is deliberately a little wider than the solid floor. The camera
		# switches fog before the player can see the wall thickness.
		rooms.append(AABB(Vector3(r.position.x-0.08,F-0.12,r.position.y-0.08),
			Vector3(r.size.x+0.16,CEILING-F+0.24,r.size.y+0.16)))

# Subtract axis-aligned holes from a rectangle. Keeping this here means the
# asphalt, visual underlay and block sidewalk use the exact same cuts.
func cut_rects(area: Rect2, holes: Array, grow := 0.0) -> Array:
	var left := [area]
	for raw in holes:
		var hole: Rect2 = raw.grow(grow)
		var next := []
		for r in left:
			if !r.intersects(hole):
				next.append(r)
				continue
			var hit = r.intersection(hole)
			if hit.position.x>r.position.x:
				next.append(Rect2(r.position.x,r.position.y,hit.position.x-r.position.x,r.size.y))
			if hit.end.x<r.end.x:
				next.append(Rect2(hit.end.x,r.position.y,r.end.x-hit.end.x,r.size.y))
			if hit.position.y>r.position.y:
				next.append(Rect2(hit.position.x,r.position.y,hit.size.x,hit.position.y-r.position.y))
			if hit.end.y<r.end.y:
				next.append(Rect2(hit.position.x,hit.end.y,hit.size.x,r.end.y-hit.end.y))
		left = next
	return left

func asphalt_holes() -> Array:
	return [PIT,CINDERS_SHAFT,BLOOM_SHAFT]

func underlay_holes() -> Array:
	return ROOMS

func sidewalk_holes(i: int) -> Array:
	if i==22: return [PIT]
	return []

# Ground only: a joining player needs it before their body arrives.
func dig():
	# The pit has no roof. Its four retaining walls still come from room(), so a
	# missing side cannot silently expose the underlay.
	room(PIT,F,null,{
		"n":[[63.5,68.5],[71.0,75.0]], "s":[77.5,82.5],
		"w":[396.0,399.0], "e":[396.0,399.0]})
	room(N_TUNNEL,F,CEILING,{"n":[71.0,75.0],"s":[71.0,75.0]})
	room(N_HALL,F,CEILING,{"s":[71.0,75.0],"n":[82.0,87.0]})
	room(CINDERS_SHAFT,F,null,{"n":[82.0,87.0],"s":[82.0,87.0]})
	room(W_TUNNEL_A,F,CEILING,{"e":[390.0,394.0],"w":[390.0,394.0]})
	room(BAR,F,CEILING,{"e":[390.0,394.0],"w":[390.0,394.0]})
	room(W_TUNNEL_B,F,CEILING,{"e":[390.0,394.0],"w":[390.0,394.0]})
	room(W_HALL_TOP,F,CEILING,{"n":[-14.0,-9.0],"e":[408.0,412.0]})
	room(W_HALL_LEG,F,CEILING,{"w":[398.0,408.0],"e":[390.0,394.0],"n":[-9.0,-5.0]})
	room(BLOOM_SHAFT,F,null,{"n":[-14.0,-9.0],"e":[398.0,408.0]})
	stairs(63.5,375.2,9,0.64,0.52,5.0,1)
	stairs(77.5,403.8,9,0.64,0.52,5.0,-1)
	stairs(82.3,350.45,8,0.88,0.52,4.4,1)
	stairs(-13.7,398.45,8,0.88,0.52,4.4,1)
	# One level footbridge keeps the pit a street, rather than a dead-end hole.
	city.box(Vector3(73,0.10,397.5),Vector3(28.4,0.20,2.5),"dt_kerb")
	city.box(Vector3(73,1.05,396.35),Vector3(28.4,1.9,0.16),"19232b")
	city.box(Vector3(73,1.05,398.65),Vector3(28.4,1.9,0.16),"19232b")

func room(rect: Rect2, floor_y: float, ceiling_y, openings := {}):
	city.box(Vector3(rect.get_center().x,floor_y-0.06,rect.get_center().y),
		Vector3(rect.size.x,0.12,rect.size.y),"dt_pave")
	var wall_top = ceiling_y if ceiling_y!=null else 0.12
	var wall_height = wall_top-floor_y
	var wall_mid = floor_y+wall_height/2.0
	wall_side(rect,"n",wall_mid,wall_height,openings.get("n",[]))
	wall_side(rect,"s",wall_mid,wall_height,openings.get("s",[]))
	wall_side(rect,"w",wall_mid,wall_height,openings.get("w",[]))
	wall_side(rect,"e",wall_mid,wall_height,openings.get("e",[]))
	if ceiling_y!=null:
		city.box(Vector3(rect.get_center().x,ceiling_y-0.10,rect.get_center().y),
			Vector3(rect.size.x+WALL,0.20,rect.size.y+WALL),"kit_ceilingConcrete")

func wall_side(rect: Rect2, side: String, mid_y: float, height: float, openings: Array):
	var low = rect.position.x if side in ["n","s"] else rect.position.y
	var high = rect.end.x if side in ["n","s"] else rect.end.y
	var spans := []
	var ranges = [openings] if openings.size()>=2 and openings[0] is float else openings
	for opening in ranges:
		if opening is Array and opening.size()>=2:
			var a = clampf(float(opening[0]),low,high)
			var b = clampf(float(opening[1]),low,high)
			if b>a: spans.append(Vector2(a,b))
	spans.sort_custom(func(a,b): return a.x<b.x)
	var cursor = low
	for span in spans:
		wall_piece(rect,side,cursor,span.x,mid_y,height)
		cursor = maxf(cursor,span.y)
	wall_piece(rect,side,cursor,high,mid_y,height)

func wall_piece(rect: Rect2, side: String, low: float, high: float, mid_y: float, height: float):
	if high-low<0.05: return
	var at: Vector3
	var size: Vector3
	if side in ["n","s"]:
		at = Vector3((low+high)/2.0,mid_y,rect.position.y-WALL/2.0 if side=="n" else rect.end.y+WALL/2.0)
		size = Vector3(high-low,height,WALL)
	else:
		at = Vector3(rect.position.x-WALL/2.0 if side=="w" else rect.end.x+WALL/2.0,mid_y,(low+high)/2.0)
		size = Vector3(WALL,height,high-low)
	city.box(at,size,"kit_wallBrick")

func stairs(x: float, z: float, count: int, run: float, rise: float, width: float, direction: int):
	for j in count:
		var top = -rise*(j+1) if direction>0 else F+rise*(j+1)
		var at_z = z+direction*(run*j+run/2.0)
		city.box(Vector3(x,top-0.06,at_z),Vector3(width,rise,run),"dt_kerb")

func place():
	# Dress the open pit in pieces that read at street level first.
	pit_dress()
	await city.pace()
	if !is_instance_valid(city.district): return
	shaft_dress(Vector3(84,0,350),"sign_cinders_shaft",Color("ff7447"))
	shaft_dress(Vector3(-11.5,0,398),"sign_bloom_shaft",Color("c88cff"))
	await city.pace()
	if !is_instance_valid(city.district): return
	tunnel_dress()
	await city.pace()
	if !is_instance_valid(city.district): return
	bar_dress()
	await city.pace()
	if !is_instance_valid(city.district): return
	# Staff are deliberately placed last so their bodies stream after the room.
	city.people.post(&"sb_undertow_vendor",Vector3(67,-4.08,390.8),0.0)
	city.people.post(&"sb_undertow_bar",Vector3(25,-4.08,386.0),PI)
	city.people.crowd(Vector3(28,-4.08,396),4,1.15,3.5)
	city.people.crowd(Vector3(35,-4.08,388),3,1.0,2.5)
	city.people.crowd(Vector3(79,-4.08,391),2,0.8)

func pit_dress():
	# Caps and railings make the hole legible from every stair head.
	for z in [379.0,405.0]:
		city.box(Vector3(73,0.18,z),Vector3(26.7,0.34,0.42),"dt_kerb",false)
		for x in range(61,86,3):
			city.box(Vector3(x,1.0,z),Vector3(0.12,1.65,0.12),"242c31",false)
		for x in range(62,85,3):
			city.box(Vector3(x,1.78,z),Vector3(2.8,0.10,0.10),"242c31",false)
	for x in [60.0,86.0]:
		city.box(Vector3(x,0.18,392),Vector3(0.42,0.34,26.7),"dt_kerb",false)
		for z in range(380,405,3):
			city.box(Vector3(x,1.0,z),Vector3(0.12,1.65,0.12),"242c31",false)
	# Real game wall pieces break up the retaining wall's long material run.
	for z in [382.0,388.0,394.0,400.0]:
		street_piece("UrbanFences/Fence_brick_wall",Vector3(60.12,-1.65,z),PI/2)
		street_piece("UrbanFences/Fence_brick_wall",Vector3(85.88,-1.65,z),-PI/2)
	for x in [69.5,77.0,84.0]:
		street_piece("Props/ConcreteGrafitty_wall_4",Vector3(x,-1.65,379.12),0.0)
		street_piece("Props/ConcreteGrafitty_wall_4",Vector3(x,-1.65,404.88),PI)
	# The two stair heads get framed, art-backed signs instead of floating labels.
	stair_sign(Vector3(66.0,2.18,374.15),"sign_undertow","THE UNDERTOW",PI)
	stair_sign(Vector3(80.0,2.18,409.85),"sign_undertow","THE UNDERTOW",0.0)
	# Awning stalls, junk and puddles give the pit a lived-in street floor.
	for row in [[64.5,388.2,"b6483c"],[70.0,401.0,"3b6a78"],[81.5,386.2,"b78a42"]]:
		city.prop("market_stall",Vector3(row[0],F+0.02,row[1]),PI/2,null,false)
		city.box(Vector3(row[0],-1.75,row[1]),Vector3(3.2,0.12,2.35),row[2],false)
		city.box(Vector3(row[0],-1.55,row[1]),Vector3(0.13,3.1,0.13),"242c31",false)
	for at in [Vector3(63.0,F+0.02,400.4),Vector3(84.0,F+0.02,401.2)]:
		street_piece("res://scenes/props/dumpster.tscn",at,PI/2)
	for at in [Vector3(63.8,F+0.02,391.8),Vector3(84.0,F+0.02,395.0),Vector3(73.0,F+0.02,402.0)]:
		street_piece("Props/Pallet",at,0.0)
	for at in [Vector3(64.6,F+0.18,397.0),Vector3(78.8,F+0.18,400.2)]:
		street_piece("Props/TrashBag",at,0.0)
		city.box(at+Vector3(0,0.04,0),Vector3(1.4,0.035,0.7),"2d5260",false).rotation.y = 0.12
	for x in [62.0,74.0,84.0]:
		city.box(Vector3(x,F+0.04,383.0),Vector3(0.85,0.04,0.22),"20282d",false)
		city.box(Vector3(x,F+0.07,383.0),Vector3(0.18,0.03,0.18),"a8b1a3",false)
	# A pole and slack lines echo the overhead wires in the reference photo.
	city.box(Vector3(82.4,-1.8,392),Vector3(0.26,4.9,0.26),"3e2926",false)
	city.box(Vector3(82.4,0.55,392),Vector3(3.0,0.16,0.16),"3e2926",false)
	cable(Vector3(81.0,0.55,392),Vector3(68.0,1.6,379.0),"242c31")
	cable(Vector3(83.8,0.55,392),Vector3(85.0,1.55,379.0),"242c31")
	for x in [66.0,72.0,78.0,84.0]:
		city.box(Vector3(x,-0.92,390.6),Vector3(0.16,0.18,0.16),"ffd27a",false)
		light(Vector3(x,-1.02,390.6),"ffc36f",1.15,5.8)

func shaft_dress(at: Vector3, title: String, tint: Color):
	# The open north end is a small brick stair house, with a roof carried by
	# corner posts so the daylight remains visible down the stairs.
	var x = at.x
	var z = at.z
	city.box(Vector3(x,-0.25,z+4.6),Vector3(6.0,0.22,0.32),"dt_kerb",false)
	for side in [-1,1]:
		city.box(Vector3(x+side*2.65,1.25,z+4.6),Vector3(0.32,2.5,0.32),"kit_wallBrick",false)
		city.box(Vector3(x+side*2.65,2.58,z+4.6),Vector3(0.32,0.18,0.32),"kit_capRoofMetal",false)
	city.box(Vector3(x,2.55,z+4.6),Vector3(5.8,0.22,3.4),"kit_capRoofMetal",false)
	city.box(Vector3(x,1.05,z+4.64),Vector3(5.2,0.12,0.12),"242c31",false)
	city.picture(title,Vector3(x,2.48,z+2.88),Vector2(4.2,1.2),PI)
	light(Vector3(x,1.62,z+3.5),tint,2.1,7.0)

func tunnel_dress():
	# N tunnel and hall.
	for z in [366.5,370.5,374.5,378.0]: tunnel_frame(Vector3(73,z,0),true)
	for z in [361.2,363.8]: tunnel_frame(Vector3(0,z,0),true,Vector2(71,87))
	for x in [83.0,87.0]:
		city.box(Vector3(x,-0.82,355),Vector3(0.16,0.16,8.0),"242c31",false)
		light(Vector3(x,-1.02,355),"ff9a52",1.2,5.8)
	for x in [83.0,86.0]: city.picture("mural_2",Vector3(x,-2.1,357),Vector2(3.6,2.2),PI/2)
	# Long west runs, with ribs every four metres and a distinct bar threshold.
	for x in [44.5,48.5,52.5,56.5,59.0]: tunnel_frame(Vector3(x,0,0),false,Vector2(390,394))
	for x in [-3.5,0.5,4.5,8.5,12.5]: tunnel_frame(Vector3(x,0,0),false,Vector2(390,394))
	for x in [45.5,51.5,57.5,59.0]:
		light(Vector3(x,-0.95,392),"72e0d5",1.35,6.8)
		city.box(Vector3(x,-0.83,392),Vector3(0.72,0.12,0.72),"263740",false)
	for x in [-3,3,9,14]: light(Vector3(x,-0.95,392),"f5ad5c",1.2,6.2)
	# Brick lower trim, cables, murals and a mattress nook keep the tunnels from
	# reading as bare grey boxes.
	for z in [390.28,393.72]:
		city.box(Vector3(27,-3.35,z),Vector3(68,1.25,0.08),"5b3d36",false)
		city.box(Vector3(27,-2.75,z),Vector3(68,0.08,0.10),"b26d4f",false)
	for x in [47,55,2,10]: city.picture("mural_%d" % (1+int(abs(x))%4),Vector3(x,-2.15,390.14),Vector2(3.2,1.9),PI)
	cable(Vector3(43,-0.82,390.45),Vector3(60,-0.82,390.45),"242c31")
	cable(Vector3(-5,-0.82,390.45),Vector3(15,-0.82,390.45),"242c31")
	street_piece("res://scenes/world/neighborhood/corners/corner_homeless_nook.tscn",Vector3(-2.9,F+0.02,391.3),PI/2)
	street_piece("res://scenes/world/vfx/steam_vent.tscn",Vector3(52,F+0.02,393.0),0.0)
	street_piece("res://scenes/world/vfx/steam_vent.tscn",Vector3(3,F+0.02,393.0),0.0)

func tunnel_frame(at: Vector3, north_run: bool, span := Vector2.ZERO):
	if north_run:
		city.box(Vector3(73,-0.84,at.y),Vector3(4.5,0.16,0.16),"242c31",false)
		for x in [70.9,75.1]: city.box(Vector3(x,-2.30,at.y),Vector3(0.16,3.15,0.16),"242c31",false)
	else:
		var a = span.x if span!=Vector2.ZERO else 390.0
		var b = span.y if span!=Vector2.ZERO else 394.0
		city.box(Vector3(at.x,-0.84,392),Vector3(0.16,0.16,4.5),"242c31",false)
		for z in [a-0.1,b+0.1]: city.box(Vector3(at.x,-2.30,z),Vector3(0.16,3.15,0.16),"242c31",false)

func bar_dress():
	# THE LOW WATER is the warm, dense chamber at the end of the long tunnels.
	city.box(Vector3(25,-3.55,384.0),Vector3(15.0,1.18,0.74),"kit_floorWood",false)
	city.box(Vector3(25,-2.95,384.0),Vector3(15.3,0.12,0.90),"25252b",false)
	for x in range(18,33,2):
		street_piece("res://assets/Furniture/ApartmentFurniturePSX/props/bottle.glb",Vector3(x,-2.72,384.0),0.0)
		city.box(Vector3(x,-1.55,384.2),Vector3(0.08,2.1,0.08),"e8aa68",false)
	city.picture("sign_low_water",Vector3(25,-1.22,383.72),Vector2(7.8,1.8),PI)
	for x in [18.2,21.8,25.4,29.0,32.6]:
		street_piece("res://scenes/props/stool_red.tscn",Vector3(x,-4.12,385.15),0.0)
	# Booths and a pool table sit away from the central through-route.
	for x in [18.5,34.5]:
		city.box(Vector3(x,-3.05,397.2),Vector3(5.0,1.1,1.0),"633b42",false)
		city.box(Vector3(x,-2.42,397.2),Vector3(5.2,0.12,1.12),"c48b65",false)
		street_piece("res://scenes/props/stool_red.tscn",Vector3(x-1.5,-4.12,395.9),PI)
		street_piece("res://scenes/props/stool_red.tscn",Vector3(x+1.5,-4.12,395.9),PI)
	street_piece("res://scenes/props/billiard_table.tscn",Vector3(29,-4.08,397.1),0.0)
	for x in [38.0,40.5]: city.prop("arcade_cabinet",Vector3(x,-4.08,399),PI/2,null,false)
	# A small caged stage gives the crowd a focal point without blocking either tunnel.
	for x in [25.5,30.5]:
		for z in [389.5,394.5]: city.box(Vector3(x,-2.25,z),Vector3(0.16,3.7,0.16),"242c31",false)
	for z in [389.5,394.5]: city.box(Vector3(28,-0.45,z),Vector3(5.0,0.10,0.10),"242c31",false)
	city.box(Vector3(28,-4.04,392),Vector3(5.2,0.14,4.9),"6f3f45",false)
	city.picture("sign_low_water",Vector3(28,-1.55,389.35),Vector2(4.6,1.0),PI)
	for at in [Vector3(20,-4.1,389.0),Vector3(23,-4.1,395.8),Vector3(31,-4.1,389.2)]:
		city.prop("arcade_cabinet",at,PI/2,null,false)
	light(Vector3(25,-1.0,385.7),"ff9d4c",2.2,8.0)
	light(Vector3(34,-1.3,397),"49d9d2",2.0,8.0)
	light(Vector3(28,-1.0,392),"ff5d9b",1.6,6.0)
	street_piece("Props/Pallet",Vector3(39,-4.1,385.4),0.0)
	street_piece("Props/Box02",Vector3(39,-3.72,385.4),0.0)
	street_piece("Props/Box03",Vector3(40,-3.42,385.5),0.0)

func street_piece(key: String, at: Vector3, yaw := 0.0):
	return city.street.still(key,at,yaw,Vector3.ONE,125)

func stair_sign(at: Vector3, key: String, fallback: String, yaw: float):
	city.box(at+Vector3(0,-0.58,0),Vector3(2.9,0.12,0.14),"242c31",false)
	city.box(at+Vector3(-1.35,0,0),Vector3(0.12,2.2,0.12),"242c31",false)
	city.box(at+Vector3(1.35,0,0),Vector3(0.12,2.2,0.12),"242c31",false)
	if city.picture(key,at,Vector2(2.7,1.5),yaw)==null:
		city.sign_at(at,fallback,city.GOLD,0.008,yaw)

func cable(a: Vector3, b: Vector3, color: String):
	var mid = a.lerp(b,0.5)
	var wire = city.box(mid,Vector3(0.035,0.035,a.distance_to(b)),color,false)
	wire.look_at(b,Vector3.UP)

func light(at: Vector3, color: Color, energy: float, reach: float):
	var lamp = OmniLight3D.new()
	lamp.position = at
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = reach
	lamp.light_specular = 0.2
	lamp.shadow_enabled = false
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = reach*0.72
	lamp.distance_fade_length = reach*0.28
	city.district.add_child(lamp)
