extends Node

# The Undertow: a sunken street in block 22, an underground bar, and tunnels to
# Cinders (16) and Night Bloom (20). Rooms are rectangles on the ground plan. Where
# two of them touch there is an opening; every other edge gets a wall by itself.
const F := -4.2      # floor
const CEIL := -0.6   # just below the roads
const TOP := 0.12    # sidewalk level
const T := 0.3       # wall thickness
const STEPS := 14
const RUN := 0.42
const PIT := Rect2(60,379,26,26)
const SHAFTS := [Rect2(82,350,5,10),Rect2(-14,398,5,10)]
const BAR := Rect2(15,382,28,20)
const TUNNELS := [Rect2(71,365,4,14),Rect2(71,360,16,5),Rect2(43,390,17,4),Rect2(-4,390,19,4),Rect2(-8,390,4,22),Rect2(-14,408,6,4)]
const APT := "res://assets/Furniture/ApartmentFurniturePSX/props/"
const IRON := "25252b"
const WARM := "ffbd76"
const TEAL := "49d9d2"
var city
var street
var rooms := []   # world boxes with clear air, see air.gd
var shaky := []   # tired lamps

func setup(main):
	city = main
	for r in TUNNELS+SHAFTS+[BAR]:
		rooms.append(AABB(Vector3(r.position.x,F,r.position.y),Vector3(r.size.x,CEIL-F,r.size.y)))

# The parts of a rectangle that are left around some holes.
func around(area: Rect2, holes: Array) -> Array:
	var left = [area]
	for hole in holes:
		var next = []
		for r in left:
			var hit = r.intersection(hole)
			if !hit.has_area():
				next.append(r)
				continue
			for part in [Rect2(r.position,Vector2(hit.position.x-r.position.x,r.size.y)),
				Rect2(hit.end.x,r.position.y,r.end.x-hit.end.x,r.size.y),
				Rect2(hit.position.x,r.position.y,hit.size.x,hit.position.y-r.position.y),
				Rect2(hit.position.x,hit.end.y,hit.size.x,r.end.y-hit.end.y)]:
				if part.has_area(): next.append(part)
		left = next
	return left

# What must be cut from the ground: the places open to the sky, or everything.
func holes(all := false) -> Array:
	return ([PIT]+SHAFTS+(TUNNELS+[BAR] if all else [])).map(func(r): return r.grow(T))

func ground(area: Rect2, y: float, thick: float, look: String, all := false):
	for r in around(area,holes(all)):
		var n = city.box(Vector3(r.get_center().x,y,r.get_center().y),Vector3(r.size.x,thick,r.size.y),look,!all)
		n.visibility_range_end = 0

func paint():
	for key in ["wall","floor","ceiling"]:
		if city.mats.has("uw_"+key): continue
		var mat = load("res://scenes/world/sewers/kit/sw_%s.tscn" % key).instantiate()
		var look = (mat.find_children("*","MeshInstance3D",true,false)+([mat] if mat is MeshInstance3D else []))[0].get_active_material(0).duplicate()
		mat.free()
		if look is StandardMaterial3D:
			look.uv1_triplanar = true
			look.uv1_world_triplanar = true
			look.uv1_scale = Vector3.ONE*0.25
			look.uv1_offset = Vector3.ZERO
		city.mats["uw_"+key] = look
	for row in [["uw_brick","kit_wallBrick","9a8478"],["uw_dark","kit_wallBrick","94797a"],["uw_boards","kit_floorWood","b08e78"]]:
		if city.mats.has(row[0]): continue
		var mat = city.material(row[1]).duplicate()
		mat.albedo_color = Color(row[2])
		city.mats[row[0]] = mat
	for row in [["uw_amber",WARM],["uw_teal",TEAL],["uw_pink","ff5d9b"],["uw_white","fff0d0"]]:
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(row[1])
		mat.emission_enabled = true
		mat.emission = Color(row[1])
		mat.emission_energy_multiplier = 1.3
		city.mats[row[0]] = mat
	var wet = StandardMaterial3D.new()
	wet.albedo_color = Color(0.05,0.07,0.09,0.45)
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.roughness = 0.05
	wet.metallic = 0.5
	city.mats["uw_wet"] = wet

# Ground and walls: a joining player needs these before their body arrives.
func dig():
	street = city.street
	shaky.clear()
	paint()
	var all = [PIT]+SHAFTS+[BAR]+TUNNELS
	for r in all:
		var open = r==PIT or r in SHAFTS
		var look = "uw_brick" if r==PIT else "uw_dark" if r==BAR else "uw_wall"
		var mid = r.get_center()
		city.box(Vector3(mid.x,F-0.1,mid.y),Vector3(r.size.x,0.2,r.size.y),"dt_pave" if r==PIT else "uw_boards" if r==BAR else "uw_floor")
		if !open: city.box(Vector3(mid.x,CEIL+0.05,mid.y),Vector3(r.size.x,0.1,r.size.y),"uw_ceiling")
		for side in 4: edge(all,r,side,open,look)
	flight(62,66,379,1)
	flight(80,84,405,-1)
	for r in SHAFTS: flight(r.position.x,r.end.x,r.position.y,1)
	# The footbridge.
	city.box(Vector3(73,TOP-0.11,388),Vector3(26,0.22,2.4),"dt_pave")

# One side of a room: 0 north, 1 east, 2 south, 3 west.
func edge(all, r: Rect2, side: int, open: bool, look: String):
	var flat = side%2==0
	var line = [r.position.y,r.end.x,r.end.y,r.position.x][side]
	var low = r.position.x if flat else r.position.y
	var high = r.end.x if flat else r.end.y
	var gaps = []
	for o in all:
		if o==r: continue
		var theirs = [o.end.y,o.position.x,o.position.y,o.end.x][side]
		if !is_equal_approx(theirs,line): continue
		var a = maxf(low,o.position.x if flat else o.position.y)
		var b = minf(high,o.end.x if flat else o.end.y)
		if b-a>0.01: gaps.append([a,b])
	gaps.sort()
	var top = TOP if open else CEIL+0.1
	var from = low
	for gap in gaps+[[high,high]]:
		if gap[0]-from>0.01: panel(all,side,line,from,gap[0],F-0.2,top,look)
		# Under open sky the way into a tunnel needs a beam over it.
		if open and gap[1]>gap[0]: panel([],side,line,gap[0],gap[1],CEIL-0.25,TOP,"dt_kerb")
		from = gap[1]

func panel(all, side: int, line: float, a: float, b: float, low: float, high: float, look: String):
	var flat = side%2==0
	var y = line-T if side in [0,3] else line
	# Reach round each corner, unless that end would stand in another room. There it
	# stops a hair short, so two walls never share a face and flicker.
	for s in [-1,1]:
		var at = a-T if s<0 else b
		var bit = Rect2(at,y,T,T) if flat else Rect2(y,at,T,T)
		var clear = !all.is_empty() and !all.any(func(o): return o.grow(-0.01).intersects(bit))
		var by = T if clear else -0.012
		if s<0: a -= by
		else: b += by
	var grown = Rect2(a,y,b-a,T) if flat else Rect2(y,a,T,b-a)
	city.box(Vector3(grown.get_center().x,(low+high)/2,grown.get_center().y),Vector3(grown.size.x,high-low,grown.size.y),look)

# Steps down from the street, starting at z and going south (1) or north (-1).
func flight(x0: float, x1: float, z: float, way: int):
	var rise = (TOP-F)/(STEPS+1)
	for i in STEPS:
		var high = TOP-F-rise*(i+1)
		city.box(Vector3((x0+x1)/2,F+high/2,z+way*(i+0.5)*RUN),Vector3(x1-x0,high,RUN),"dt_pave")

func place():
	for part in [rim,pit,passages,bar,heads]:
		part.call()
		await city.pace()
		if !is_instance_valid(city.district): return

# ---------------------------------------------------------------- the pit

# Kerb and railing round the hole, open at the stairs and the bridge.
func rim():
	for row in [[0,379.0,60.0,62.0],[0,379.0,66.0,86.0],[0,405.0,60.0,80.0],[0,405.0,84.0,86.0],
		[1,60.0,379.0,386.8],[1,60.0,389.2,405.0],[1,86.0,379.0,386.8],[1,86.0,389.2,405.0]]:
		rail(row[0]==0,row[1]+(-0.15 if row[1] in [379.0,60.0] else 0.15),row[2],row[3])
	for z in [386.9,389.1]: rail(true,z,60.0,86.0,TOP)
	for s in [-1,1]:
		for x in [66.5,79.5]: city.box(Vector3(x,(F+TOP)/2-0.1,388+s*0.9),Vector3(0.3,TOP-F-0.2,0.3),IRON)
		city.box(Vector3(73,TOP-0.32,388+s*0.9),Vector3(26,0.24,0.2),IRON,false)

func rail(flat: bool, line: float, a: float, b: float, base := TOP+0.2):
	var put = func(y,along,size,solid): city.box(Vector3(along,y,line) if flat else Vector3(line,y,along),size if flat else Vector3(size.z,size.y,size.x),IRON if size.x<0.1 or size.y<0.1 else "dt_kerb",solid)
	var mid = (a+b)/2
	if base>TOP: put.call(TOP+0.1,mid,Vector3(b-a,0.2,0.36),true)
	for y in [0.45,0.95]: put.call(base+y,mid,Vector3(b-a,0.06,0.06),false)
	var n = maxi(1,roundi((b-a)/1.6))
	for i in n+1: put.call(base+0.48,lerpf(a+0.04,b-0.04,i/float(n)),Vector3(0.07,0.96,0.07),false)
	street.block(Vector3(mid,base+0.5,line) if flat else Vector3(line,base+0.5,mid),Vector3(b-a,1.0,0.1) if flat else Vector3(0.1,1.0,b-a),0.0)

func pit():
	# Stair rails.
	for row in [[61.9,379,1],[66.1,379,1],[79.9,405,-1],[84.1,405,-1]]:
		var n = city.box(Vector3(row[0],(F+TOP)/2+0.95,row[1]+row[2]*STEPS*RUN/2),Vector3(0.07,0.07,Vector2(STEPS*RUN,TOP-F).length()),IRON,false)
		n.rotation.x = row[2]*atan2(TOP-F,STEPS*RUN)
		for i in [1,5,9,13]:
			city.box(Vector3(row[0],TOP-0.288*(i+1)+0.4,row[1]+row[2]*(i+0.5)*RUN),Vector3(0.07,1.1,0.07),IRON,false)
	# Graffiti concrete and iron sheeting against the brick, as in the old town.
	var sheet = "Props/MetalGrafittiWall"
	var slab = "Props/ConcreteGrafitty_wall_4"
	lean(sheet,85.6,391.5,-PI/2)
	lean(slab,66.4,404.6,PI)
	lean(sheet,60.4,384.6,PI/2,0.45)
	# Lock-ups along the east and south sides.
	for z in [382.8,401.2]: shutter(85.93,z,-PI/2)
	shutter(74.2,404.93,PI)
	shutter(80.8,379.07,0.0)
	shutter(68.7,379.07,0.0,0.45)
	for row in [[60.07,397.6,PI/2],[60.07,402.6,PI/2],[78.6,404.93,PI],[77.0,379.07,0.0]]: door(row[0],row[1],row[2])
	# Moth's stall by the west wall, and two more that opened round it.
	for row in [[62.0,399.9,PI/2],[68.0,403.2,PI],[84.0,396.4,-PI/2]]:
		thing("market_stall",row[0],row[1],row[2])
	city.people.post(&"sb_moth",Vector3(61.7,F+0.05,397.6),-PI/2)
	# A pole in the middle of it all, with its wires going up and out.
	still("Props/StreetLightPoll_5",76.4,392.6,0.0)
	street.block(Vector3(76.4,F+3,392.6),Vector3(0.3,6,0.3),0.0)
	for to in [Vector3(60,2.2,379),Vector3(86,2.4,383),Vector3(86,2.0,405),Vector3(60,2.2,401)]:
		wire(Vector3(76.4,F+7.2,392.6),to)
	lamp(Vector3(75.4,F+3.7,392.6),WARM,2.6,11)
	# Bulbs over the stalls.
	for row in [[Vector3(60.2,-0.7,394.6),Vector3(76.4,-0.5,392.6)],[Vector3(76.4,-0.5,392.6),Vector3(85.8,-0.7,400)],[Vector3(60.2,-0.7,403),Vector3(76.4,-0.5,392.6)]]:
		wire(row[0],row[1])
		for i in range(1,8):
			var at = row[0].lerp(row[1],i/8.0)-Vector3.UP*(0.12+0.5*sin(PI*i/8.0))
			city.box(at,Vector3(0.14,0.18,0.14),"uw_pink" if i%3==0 else "uw_white",false)
	for at in [Vector3(66,-1.6,396),Vector3(82,-1.6,396),Vector3(82,-1.4,382.5)]: lamp(at,WARM,1.5,8)
	# Things nobody carried back up.
	thing("res://scenes/props/dumpster.tscn",69.2,381.0,PI)
	thing("Buildings/StoreContainer",84.7,386.5,0.0)
	for row in [["fridge",80.4,381.2,0.0],["washingMachine",78.7,381.0,0.3],["ladder",61.0,386.6,PI/2]]: thing(APT+row[0]+".glb",row[1],row[2],row[3])
	for row in [[63.5,387.4],[63.8,387.0],[82.8,389.6]]: still("Props/Pallet",row[0],row[1],row[1])
	for row in [["Box01",63.5,387.3,0.2],["Box02",63.9,387.9,0.0],["Box02",82.8,389.5,0.2],["Box01",70.2,403.4,0.0]]: still("Props/"+row[0],row[1],row[2],row[1],row[3])
	for row in [[67.5,380.4],[71.2,382.0],[84.9,404.2],[60.9,404.3],[79.0,403.9]]: still("Props/TrashBag",row[0],row[1],row[0]*3)
	for row in [[70.0,396.5,2.6,1.5],[80.4,391.0,1.8,2.4],[64.4,391.9,2.2,1.2],[73.2,383.6,1.6,2.8]]: puddle(row[0],row[1],row[2],row[3])
	# The couch corner, under the bridge.
	thing("res://scenes/props/couch_pattern.tscn",70.2,386.6,0.0)
	thing("res://scenes/props/armchair.tscn",72.8,387.6,-PI/2)
	thing("res://scenes/props/table_small.tscn",70.4,388.6,0.0)
	still(APT+"carpet4.glb",70.6,388.0,0.0)
	city.radio(Vector3(70.4,F+0.62,388.6))
	city.piece("res://scenes/world/vfx/steam_vent.tscn",Vector3(78.6,F+0.02,398.4))
	city.people.crowd(Vector3(66.2,F+0.05,398.6),3,1.1)
	city.people.crowd(Vector3(80.6,F+0.05,393.8),3,1.2)
	city.people.crowd(Vector3(73,F+0.05,398),4,1.0,6.0)
	for x in [-1,1]: city.picture("sign_undertow",Vector3(73,-1.35 if x>0 else 1.75,386.72 if x<0 else 389.27),Vector2(6.4,1.6) if x<0 else Vector2(4.8,1.2),PI if x<0 else 0.0)
	city.box(Vector3(73,1.75,386.82),Vector3(6.6,1.8,0.12),IRON,false)
	city.picture("sign_undertow",Vector3(73,1.75,386.9),Vector2(6.4,1.6))
	city.box(Vector3(73,-1.35,389.17),Vector3(5.0,1.4,0.12),IRON,false)
	for x in [70.2,75.8]: city.box(Vector3(x,1.3,386.86),Vector3(0.14,2.6,0.14),IRON,false)
	for x in [71.4,74.6]: city.box(Vector3(x,-0.4,389.1),Vector3(0.08,0.8,0.08),IRON,false)

# A long wall piece from the old town. Its origin is one end, so centre it.
func lean(key, x, z, yaw, wide := 1.0):
	var mid = street.baked(key).get_aabb().get_center()*Vector3(wide,0,0)
	street.still(key,Vector3(x,F-0.02,z)-mid.rotated(Vector3.UP,yaw),yaw,Vector3(wide,0.95,1),120)

# A roller door with a frame round it, on a wall that faces yaw.
func shutter(x, z, yaw, wide := 1.0):
	var at = Vector3(x,F,z)
	var out = Vector3.BACK.rotated(Vector3.UP,yaw)
	var w = 4.6*wide
	street.still("res://scenes/props/industrial_door.tscn",at+out*0.08,yaw-PI/2,Vector3(1,0.62,w/9.66),120)
	for part in [[0.0,3.32,w+0.4,0.26],[-w/2-0.1,1.6,0.2,3.3],[w/2+0.1,1.6,0.2,3.3]]:
		city.box(at+Vector3(part[0],part[1],0.1).rotated(Vector3.UP,yaw),Vector3(part[2],part[3],0.24),IRON,false).rotation.y = yaw
	city.box(at+out*0.3+Vector3.UP*3.6,Vector3(0.5,0.12,0.3),"uw_amber",false).rotation.y = yaw

func door(x, z, yaw):
	var at = Vector3(x,F,z)
	var mid = street.baked("res://scenes/world/underground/sewer_door.tscn").get_aabb().get_center()*Vector3(1,0,0)
	street.still("res://scenes/world/underground/sewer_door.tscn",at+Vector3(0,0,0.1).rotated(Vector3.UP,yaw)-mid.rotated(Vector3.UP,yaw),yaw)
	city.box(at+Vector3(0,2.6,0.12).rotated(Vector3.UP,yaw),Vector3(0.44,0.16,0.2),"uw_teal" if int(x+z)%2 else "uw_amber",false).rotation.y = yaw

# ---------------------------------------------------------------- the tunnels

func passages():
	# Each run: its rectangle, and where the lamps change colour.
	for r in TUNNELS:
		var flat = r.size.x>r.size.y
		var long = r.size.x if flat else r.size.y
		var wide = r.size.y if flat else r.size.x
		var mid = r.get_center()
		var at = func(along, across, y): return Vector3(mid.x+along,y,mid.y+across) if flat else Vector3(mid.x+across,y,mid.y+along)
		var size = func(along, high, across): return Vector3(along,high,across) if flat else Vector3(across,high,along)
		var n = maxi(1,roundi(long/4.5))
		for i in n:
			var along = -long/2+(i+0.5)*long/n
			# A steel rib, then a lamp between this one and the next.
			city.box(at.call(along,0,CEIL-0.11),size.call(0.22,0.22,wide),IRON,false)
			var tone = [WARM,"d8e6c0",TEAL][i%3]
			var spot = at.call(along+long/n*0.42,0,CEIL-0.12)
			city.box(spot,size.call(1.1,0.08,0.2),{WARM:"uw_amber",TEAL:"uw_teal"}.get(tone,"uw_white"),false)
			var light = lamp(spot-Vector3.UP*0.5,tone,1.7,7.5)
			if (i+int(mid.x))%4==1: shaky.append(light)
		if long<8: continue
		for s in [-1,1]:
			pipe(at.call(-long/2,s*(wide/2-0.22),CEIL-0.35),at.call(long/2,s*(wide/2-0.22),CEIL-0.35),0.11,"6b3a2a" if s>0 else "4a5350")
			pipe(at.call(-long/2,s*(wide/2-0.13),CEIL-0.72),at.call(long/2,s*(wide/2-0.13),CEIL-0.72),0.05,"3a3f40")
		puddle(at.call(-long*0.2,0.5,0).x,at.call(-long*0.2,0.5,0).z,1.9,1.2)
		puddle(at.call(long*0.3,-0.6,0).x,at.call(long*0.3,-0.6,0).z,1.3,1.6)
	# Paint, always on a stretch of plain wall.
	for row in [[48.2,390.03,0.0,1],[55.6,393.97,PI,3],[2.0,393.97,PI,2],[9.5,390.03,0.0,4]]:
		city.picture("mural_%d" % row[3],Vector3(row[0],F+1.75,row[1]),Vector2(4.2,2.1),row[2])
	for row in [[71.03,371.5,PI/2,2],[-4.03,401.0,-PI/2,1]]:
		city.picture("mural_%d" % row[3],Vector3(row[0],F+1.75,row[1]),Vector2(4.2,2.1),row[2])
	# Which way is out.
	for row in [["sign_cinders_shaft",73.0,378.4,0.0],["sign_low_water",59.4,392.0,PI/2],["sign_low_water",-3.4,392.0,-PI/2],["sign_bloom_shaft",14.4,392.0,PI/2],["sign_undertow",43.6,392.0,-PI/2]]:
		var at = Vector3(row[1],CEIL-0.55,row[2])
		city.box(at,Vector3(2.1,0.56,0.08),IRON,false).rotation.y = row[3]
		for s in [0.0,PI]: city.picture(row[0],at+Vector3(0,0,0.05).rotated(Vector3.UP,row[3]+s),Vector2(2.0,0.5),row[3]+s)
	# Somebody sleeps here, somebody stores things there.
	still(APT+"bed2.glb",-7.1,405.2,0.0)
	still(APT+"bookStack.glb",-7.2,403.4,0.4)
	still("res://scenes/props/cozy_lantern.tscn",-7.4,403.0,0.0)
	lamp(Vector3(-7.0,F+0.8,403.2),WARM,1.0,4)
	for row in [[86.2,361.0],[85.4,360.7],[78.4,364.4]]: still("Props/Box01",row[0],row[1],row[0])
	still("Props/Box02",86.1,361.0,0.3,0.42)
	for row in [[76.0,364.3],[12.6,390.6],[-13.3,411.4]]: thing("res://assets/Buildings/Physics_Props/prop_barrel.tscn",row[0],row[1],0.0)
	for row in [[46.0,393.4],[6.0,390.6],[74.4,366.0]]: still("Props/TrashBag",row[0],row[1],row[0])
	for at in [Vector3(52.5,F+0.02,391.2),Vector3(5.2,F+0.02,392.8),Vector3(73,F+0.02,369)]: city.piece("res://scenes/world/vfx/steam_vent.tscn",at)
	city.people.crowd(Vector3(79.5,F+0.05,362.4),2,0.9,0.0,true)
	city.people.crowd(Vector3(-6,F+0.05,397.5),2,0.8)

func _process(_delta):
	for n in shaky:
		if is_instance_valid(n) and randf()<0.08: n.light_energy = randf_range(0.3,1.7)

# ---------------------------------------------------------------- the bar

func bar():
	# Brick piers and beams carry the ceiling, clear of the way through.
	for x in [20.6,29.0,37.4]:
		for z in [388.8,395.2]:
			city.box(Vector3(x,(F+CEIL)/2,z),Vector3(0.7,CEIL-F,0.7),"uw_brick")
			city.box(Vector3(x,F+0.2,z),Vector3(0.86,0.4,0.86),IRON,false)
		city.box(Vector3(x,CEIL-0.16,392),Vector3(0.36,0.32,19.9),IRON,false)
	for z in [382.06,401.94]: city.box(Vector3(29,F+0.55,z),Vector3(27.9,1.1,0.1),"uw_boards",false)
	# The counter. Rattle works behind it and faces the room.
	city.box(Vector3(29,F+0.53,386.5),Vector3(11,1.06,0.8),"uw_boards")
	city.box(Vector3(29,F+1.1,386.5),Vector3(11.3,0.08,1.05),IRON,false)
	city.box(Vector3(29,F+0.16,386.94),Vector3(10.8,0.05,0.05),"uw_amber",false)
	for i in 6: thing("res://assets/Furniture/KITCHEN/stool_red.glb",24.6+i*1.75,387.7,0.0)
	for y in [1.25,1.85,2.45]:
		city.box(Vector3(29,F+y,382.32),Vector3(8.6,0.06,0.42),"uw_boards",false)
		city.box(Vector3(29,F+y-0.05,382.5),Vector3(8.6,0.03,0.03),"uw_teal",false)
		for i in 17:
			var key = ["res://assets/Furniture/CASINO/Whisky.glb",APT+"bottle.glb",APT+"bottle2.glb"][(i*7+int(y*4))%3]
			still(key,25.0+i*0.5,382.34,i,y+0.03,1.5 if i*7%3==0 else 1.0)
	for x in [22.9,35.1]: thing("res://assets/Furniture/KITCHEN/Fridge_Drinks.glb",x,382.7,0.0)
	city.box(Vector3(29,CEIL-0.5,382.2),Vector3(6.4,0.02,0.1),"uw_amber",false)
	city.picture("sign_low_water",Vector3(29,CEIL-0.5,382.62),Vector2(5.2,1.3),0.0)
	city.people.post(&"sb_undertow_bar",Vector3(29,F+0.05,384.8),PI)
	# Lamps between the beams, and light on the bottles.
	for x in [16.8,24.8,33.2,41.2]:
		for z in [384.4,392.0,399.6]:
			city.box(Vector3(x,CEIL-0.05,z),Vector3(1.4,0.08,0.24),"uw_white" if z==392 else "uw_amber",false)
			lamp(Vector3(x,CEIL-0.8,z),"ffe2b4" if z==392 else WARM,1.5,8.5)
	for x in [26.6,31.4]: lamp(Vector3(x,F+2.5,383.4),"ffd9a0",1.8,4.5)
	for x in [25.4,29.0,32.6]:
		city.box(Vector3(x,CEIL-0.7,386.5),Vector3(0.03,1.2,0.03),IRON,false)
		city.box(Vector3(x,CEIL-1.35,386.5),Vector3(0.4,0.16,0.4),"uw_amber",false)
		lamp(Vector3(x,CEIL-1.7,386.7),WARM,1.7,5.5)
	# The ring, in the south-west corner.
	city.box(Vector3(20.5,F+0.2,398.6),Vector3(5.4,0.4,5.4),"uw_dark")
	city.box(Vector3(20.5,F+0.42,398.6),Vector3(5.2,0.04,5.2),"8c8475",false)
	for x in [18.0,23.0]:
		for z in [396.1,401.1]: city.box(Vector3(x,F+1.05,z),Vector3(0.16,1.4,0.16),"af2328" if x==18.0 else "2a6f86")
	for y in [0.95,1.3,1.65]:
		for s in [-2.5,2.5]:
			city.box(Vector3(20.5,F+y,398.6+s),Vector3(5,0.04,0.04),"d8cdb4",false)
			city.box(Vector3(20.5+s,F+y,398.6),Vector3(0.04,0.04,5),"d8cdb4",false)
	for s in [-1,1]: street.block(Vector3(20.5+s*2.6,F+1.0,398.6),Vector3(0.1,1.6,5.2),0.0)
	for s in [-1,1]: street.block(Vector3(20.5,F+1.0,398.6+s*2.6),Vector3(5.2,1.6,0.1),0.0)
	thing(APT+"chair3.glb",18.6,400.6,PI*0.75,0.44)
	city.box(Vector3(20.5,CEIL-0.4,398.6),Vector3(1.6,0.12,1.6),"uw_white",false)
	lamp(Vector3(20.5,CEIL-1.0,398.6),"ffe9c9",2.6,6.5)
	city.picture("mural_4",Vector3(15.03,F+2.1,398.6),Vector2(5.0,2.5),PI/2)
	# Pool, slots and booths.
	thing("res://scenes/props/billiard_table.tscn",29.4,398.2,0.0)
	city.box(Vector3(29.4,CEIL-0.95,398.2),Vector3(2.0,0.12,0.5),"uw_teal",false)
	lamp(Vector3(29.4,CEIL-1.3,398.2),TEAL,2.2,6.0)
	for i in 4: thing("res://assets/Furniture/CASINO/SlotMachine%d.glb" % (1+i%3),42.3,396.0+i*1.45,-PI/2)
	lamp(Vector3(40.6,F+2.4,398.2),"ff5d9b",1.8,6.0)
	for x in [27.4,32.6,37.0]:
		thing("res://assets/Furniture/OFFICE/couches/couch_large_red.glb",x,401.1,PI)
		thing("res://scenes/props/table_small.tscn",x,399.9 if x>28 and x<33 else 399.7,0.0)
	for z in [383.6,385.2]: thing("arcade_cabinet",15.7,z,PI/2)
	thing("res://scenes/props/soda_vending_machine.tscn",42.4,384.2,-PI/2)
	thing("res://scenes/props/couch_large.tscn",40.4,382.8,0.0)
	thing("res://scenes/props/table_small.tscn",40.4,384.6,0.0)
	lamp(Vector3(40.0,F+2.4,385.4),WARM,1.3,5.5)
	lamp(Vector3(17.5,F+2.4,385.4),TEAL,1.6,5.5)
	for row in [["poster_1",42.97,388.0,-PI/2],["poster_3",15.03,388.2,PI/2],["poster_4",24.6,401.88,PI],["poster_2",35.0,401.88,PI]]:
		city.picture(row[0],Vector3(row[1],F+1.95,row[2]),Vector2(0.95,1.42),row[3])
	city.radio(Vector3(33.6,F+1.14,386.4))
	city.people.crowd(Vector3(20.5,F+0.05,394.6),4,1.3)
	city.people.crowd(Vector3(25.6,F+0.05,397.4),3,1.0)
	city.people.crowd(Vector3(33.4,F+0.05,389.8),3,1.1)
	city.people.crowd(Vector3(38.6,F+0.05,397.0),2,0.9)

# ---------------------------------------------------------------- stair heads

# A small brick house over each shaft, open to the north, and a sign at the pit's stairs.
func heads():
	for i in 2:
		var r = SHAFTS[i]
		var x = r.get_center().x
		var z = r.position.y
		for s in [-1,1]:
			var side = x+s*(r.size.x/2+T/2)
			city.box(Vector3(side,TOP+1.35,z+5),Vector3(T,2.7,10),"uw_brick")
			city.box(Vector3(side,TOP+1.35,z-0.05),Vector3(0.5,2.7,0.5),"uw_brick")
			city.box(Vector3(side,TOP+0.16,z+4.9),Vector3(0.44,0.32,10.4),"dt_kerb",false)
			for along in [2.6,7.0]:
				for t in [-1,1]: city.picture("cinders_glass",Vector3(side+t*(T/2+0.02),TOP+1.7,z+along),Vector2(2.4,0.9),t*PI/2)
		city.box(Vector3(x,TOP+1.35,z+10+T/2),Vector3(r.size.x+2*T,2.7,T),"uw_brick")
		city.box(Vector3(x,TOP+2.8,z+4.9),Vector3(r.size.x+1.4,0.2,11.4),"kit_capRoofMetal")
		city.box(Vector3(x,TOP+2.98,z+4.9),Vector3(r.size.x+0.4,0.18,10.4),"kit_capRoofMetal",false)
		city.box(Vector3(x,TOP+3.35,z-0.45),Vector3(4.7,1.24,0.14),IRON,false)
		city.picture(["sign_cinders_shaft","sign_bloom_shaft"][i],Vector3(x,TOP+3.35,z-0.54),Vector2(4.5,1.12),PI)
		for y in [z+1.2,z+5.0,z+8.6]:
			city.box(Vector3(x,TOP+2.62,y),Vector3(0.9,0.1,0.24),"uw_amber",false)
			lamp(Vector3(x,TOP+1.9 if y<z+6 else -1.6,y),[WARM,"d9a2ff"][i],1.9,6.5)
	for row in [[64.0,378.4,PI],[82.0,405.6,0.0]]:
		for s in [-1,1]: city.box(Vector3(row[0]+s*2.3,TOP+1.7,row[1]),Vector3(0.18,3.4,0.18),IRON)
		city.box(Vector3(row[0],TOP+3.0,row[1]),Vector3(4.8,1.24,0.14),IRON,false)
		for s in [0.0,PI]: city.picture("sign_undertow",Vector3(row[0],TOP+3.0,row[1])+Vector3(0,0,0.09).rotated(Vector3.UP,row[2]+s),Vector2(4.6,1.15),row[2]+s)
		lamp(Vector3(row[0],TOP+2.0,row[1]),WARM,1.6,6)

# ---------------------------------------------------------------- helpers

# A game prop as one still mesh, its bottom on the floor.
func still(key, x, z, yaw := 0.0, up := 0.0, grow := 1.0):
	var n = street.still(key,Vector3(x,F+up,z),yaw,Vector3.ONE*grow,70)
	n.position.y -= n.get_aabb().position.y*grow
	return n

# The same, centred, and too solid to walk through.
func thing(key, x, z, yaw := 0.0, up := 0.0):
	var n = still(key,x,z,yaw,up)
	var b = n.get_aabb()
	n.position -= (b.get_center()*Vector3(1,0,1)).rotated(Vector3.UP,yaw)
	street.block(Vector3(x,F+up+b.size.y/2,z),b.size,yaw)
	return n

func lamp(at: Vector3, tone: String, energy: float, reach: float):
	var n = OmniLight3D.new()
	n.position = at
	n.light_color = Color(tone)
	n.light_energy = energy
	n.omni_range = reach
	n.light_specular = 0.3
	n.distance_fade_enabled = true
	n.distance_fade_begin = 45
	n.distance_fade_length = 12
	city.district.add_child(n)
	return n

func pipe(a: Vector3, b: Vector3, thick: float, tone: String):
	var n = MeshInstance3D.new()
	n.mesh = CylinderMesh.new()
	n.mesh.top_radius = thick
	n.mesh.bottom_radius = thick
	n.mesh.height = a.distance_to(b)
	n.mesh.radial_segments = 6
	n.mesh.rings = 0
	n.material_override = city.material(tone)
	n.basis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	n.position = (a+b)/2
	n.visibility_range_end = 90
	city.district.add_child(n)

func wire(a: Vector3, b: Vector3):
	var last = a
	for i in range(1,7):
		var next = a.lerp(b,i/6.0)-Vector3.UP*0.5*sin(PI*i/6.0)
		pipe(last,next,0.018,"17181c")
		last = next

func puddle(x, z, wide, deep):
	for i in 3: # three overlapping ovals, so no edge is straight
		var n = city.box(Vector3(x+[0,wide*0.35,-wide*0.2][i],F+0.012+i*0.004,z+[0,deep*0.25,-deep*0.3][i]),Vector3.ONE,"uw_wet",false)
		n.mesh = CylinderMesh.new()
		n.mesh.height = 0.004
		n.mesh.radial_segments = 9
		n.mesh.rings = 0
		n.scale = Vector3(wide*[1.0,0.6,0.5][i],1,deep*[1.0,0.5,0.6][i])
