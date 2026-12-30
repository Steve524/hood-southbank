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
	pass
