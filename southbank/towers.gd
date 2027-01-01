extends Node

# Walk-in towers. The game's tower meshes are closed shells, so each one loses
# its ground floor and gets a glass lobby. The floors above it are a normal
# HOOD BuildingInterior: stairs, lockable flats, residents and navmesh included.
const STOREY := 3.9
const LOW := 4.0     # height of the lobby cut
const PENT := &"sb_penthouse"
const PENT_PRICE := 48000
const LIFT := &"sb_elevator"
const KIT := "res://assets/Furniture/ApartmentFurniturePSX/props/"
const DOORS := "res://scenes/world/interior/"
const LOBBY := """
+ + + + + + +
 x s s s s m
+D+.+-+-+.+D+
 l l l l l l
+ + + + + + +
 l l l l l l
+ + + + + + +
 l l l l l l
+ + + + + + +
 l l l l l l
+ + + + + + +
 l l l l l l
+.+.+.+.+.+.+"""
# Two flats off a stair hall. Capitals are the mirrored flat next door.
const FLOOR := """
+W+ + + + +W+
 t s s s s T
+D+.+-+-+.+D+
Wb h h h h BW
+ + +P+P+ + +
WbDk k K KDBW
+ +.+.+.+.+ +
WuDr r R RDUW
+ + + + + + +
WnDr r R RDNW
+ + + + + + +
Wn r r R R NW
+W+W+W+W+W+W+"""
const PENTHOUSE := """
+W+W+ + +W+W+
Wb b h h t tW
+ + +P+ +D+ +
Wb bDr r.k kW
+ + + + +.+.+
Wn nDr r r rW
+ + + + + + +
Wn n r r r rW
+.+.+.+.+.+.+"""
# prop, column, row, wall it backs onto, metres along that wall, height.
# "*" stands free: metres east of the cell's middle, height, metres south of it,
# and the way it faces. Written for the left flats and mirrored.
# Prefer plain models (cabinetHigh, sideboard) for show: usable ones cost up to 17
# physics bodies each, and the city is close to the engine's limit of 10240.
# Saves know a fridge or drawer by its place in the list: 10 to 12 and 15 stay put.
const FLAT := [
	["couch_large",1,4,"*",1.0,0,1.96,"E"], ["table_small_2",1,4,"*",2.65,0,1.96,"E"], ["rug_persian",1,4,"*",2.9,0.01,1.96,"S"],
	["armchair",2,5,"*",-0.9,0,0.45,"N"], ["lamp",1,4,"*",0.8,0,0.05,"S"], ["sideboard_doors",2,4,"E",1.96,0], ["tv",2,4,"E",1.96,0.72],
	["painting_1",2,4,"E",1.96,2.35], ["plant_3",2,5,"S",1.3,0],
	["fridge",1,2,"N",-1.35,0], ["stove",1,2,"N",1.63,0], ["cabinet_sink",1,2,"N",0.65,0], ["cabinet_low",1,2,"N",-0.37,0],
	["bed",0,2,"S",-0.7,0], ["drawer",0,1,"W",0,0],
	["cabinetHigh",1,2,"N",-0.37,3.7], ["cabinetHigh",1,2,"N",0.65,3.7], ["clock",1,2,"N",1.63,2.4], ["trashBin",2,2,"N",-1.55,0],
	["rug_doormat",2,2,"N",0,0.01], ["hanger2",2,2,"E",-0.3,0], ["painting_2",2,2,"E",1.0,1.8], ["washingMachine",2,2,"E",1.0,0],
	["table_2",1,3,"*",0.95,0,-0.2,"S"], ["chair_3",1,3,"*",0.45,0,-1.25,"S"], ["chair_3",1,3,"*",1.45,0,-1.25,"S"],
	["chair_3",1,3,"*",0.45,0,0.85,"N"], ["chair_3",1,3,"*",1.45,0,0.85,"N"],
	["bookshelf",2,3,"E",-0.7,0], ["sideboard",2,3,"E",1.05,0], ["painting_4",2,3,"E",1.05,1.9],
	["bookshelf",1,5,"W",-0.2,0], ["plant_2",1,5,"S",-1.3,0], ["painting_2",1,3,"W",2.2,1.8],
	["table_small_3",0,2,"S",0.35,0], ["cozy_lantern",0,2,"S",0.35,0.35], ["painting_1",0,2,"S",-0.7,2.1],
	["cabinetBig",0,1,"E",0.6,0], ["rug_persian",0,1,"*",0,0.01,1.9,"S"], ["plant",0,1,"W",-1.4,0],
	["bathtub",0,0,"N",-0.3,0], ["toilet",0,0,"W",0.25,0], ["bathroomSink2",0,0,"E",0.3,0], ["mirror",0,0,"E",0.3,1.8],
	["bathtub",0,3,"W",0.1,0], ["toilet",0,3,"N",0.15,0], ["bathroomSink2",0,3,"S",0.2,0], ["mirror",0,3,"S",0.2,1.8],
	["bed",0,4,"N",-0.7,0], ["table_small_3",0,4,"N",0.35,0], ["cozy_lantern",0,4,"N",0.35,0.35], ["poster_01",0,4,"N",0.35,1.8],
	["shelf_unit",0,5,"E",-0.4,0], ["desk1",0,5,"S",-0.2,0], ["chair_4",0,5,"*",-0.2,0,0.35,"S"], ["rug_round",0,5,"*",-0.4,0.01,-1.3,"S"], ["plant",0,5,"W",-0.6,0],
]
const HALL := [
	["rug_doormat",2,1,"S",0,0.01], ["rug_doormat",3,1,"S",0,0.01], ["painting_4",2,1,"N",0,1.9], ["painting_3",3,1,"N",0,1.9],
	["armchair",1,1,"W",0.7,0], ["painting_2",1,1,"W",0.7,1.9], ["plant_3",1,1,"S",0.9,0], ["painting_1",4,1,"E",0,1.9],
]
const PENT_ITEMS := [
	["bed",0,0,"N",1.58,0], ["bed",1,0,"N",-1.58,0], ["table_small",0,0,"N",0.4,0], ["table_small",1,0,"N",-0.4,0], ["cozy_lantern",0,0,"N",0.4,0.64], ["cozy_lantern",1,0,"N",-0.4,0.64],
	["painting_4",0,0,"N",2.2,2.2], ["rug_persian",0,0,"*",2.2,0.01,1.9,"E"], ["cabinetBig",0,1,"S",0.2,0], ["cabinetBig",0,1,"S",1.95,0], ["bookshelf",1,1,"S",-0.6,0],
	["couch",0,1,"W",0,0], ["table_small_2",0,1,"*",0.35,0,0,"E"], ["rug_shag",0,1,"*",0.3,0.01,0,"S"], ["lamp",0,1,"W",-1.6,0], ["drawer",1,0,"E",0.3,0], ["mirror2",1,0,"E",0.3,1.7], ["plant_3",1,0,"E",-1.6,0],
	["bathtub",5,0,"N",0,0], ["toilet",4,0,"N",1.25,0], ["bathroomSink",4,0,"W",-0.2,0], ["mirror2",4,0,"W",-0.2,1.9], ["washingMachine",5,0,"E",0.9,0], ["plant",5,0,"S",-1.2,0],
	["cabinet_low",5,1,"N",-1.65,0], ["cabinet_sink",5,1,"N",-0.63,0], ["stove",5,1,"N",0.35,0], ["fridge",5,1,"N",1.3,0], ["cabinetHigh",5,1,"N",-1.65,3.7], ["cabinetHigh",5,1,"N",-0.63,3.7], ["clock",5,1,"N",0.35,2.4],
	["table_2",4,1,"*",1.9,0,1.2,"S"], ["chair_4",4,1,"*",0.55,0,1.2,"E"], ["chair_4",4,1,"*",3.25,0,1.2,"W"], ["chair_4",4,1,"*",1.4,0,2.2,"N"], ["chair_4",4,1,"*",2.4,0,2.2,"N"],
	["billiard_table",2,2,"*",2.5,0,0,"S"], ["bookshelf",2,1,"W",2.25,0], ["sideboard_doors",3,1,"N",0,0], ["painting_4",3,1,"N",0,1.9],
	["armchair",2,3,"*",-0.2,0,0,"S"], ["armchair",2,3,"*",2.4,0,0,"S"], ["table_small",2,3,"*",1.1,0,0.1,"S"], ["plant_3",3,3,"S",0,0],
	["sideboard",5,3,"E",-2.25,0], ["tv",5,3,"E",-2.25,0.93], ["couch_large",4,3,"*",1.2,0,-2.25,"E"], ["table_small_2",5,3,"*",-1.3,0,-2.25,"E"], ["rug_persian",5,3,"*",-1.2,0.01,-2.25,"S"],
	["couch",5,3,"*",-1.0,0,0.3,"N"], ["armchair",5,2,"*",-0.4,0,-0.4,"S"], ["lamp",4,3,"*",1.0,0,-0.1,"S"], ["plant_3",5,3,"S",1.5,0],
	["bed",0,2,"N",-0.62,0], ["bed",0,2,"N",0.62,0], ["table_small",0,2,"N",1.75,0], ["cozy_lantern",0,2,"N",1.75,0.64], ["painting_1",0,2,"N",0,2.1], ["bookshelf",1,2,"N",-0.8,0], ["cabinetBig",1,2,"N",1.05,0],
	["rug_persian",0,2,"*",0,0.01,2.2,"E"], ["couch",0,3,"W",0,0], ["table_small_2",0,3,"*",0.35,0,0,"E"], ["rug_shag",0,3,"*",0.3,0.01,0,"S"], ["lamp",0,3,"W",-1.6,0], ["plant_3",0,3,"S",-1.5,0],
	["desk1",1,3,"E",0,0], ["chair_4",1,3,"*",0.55,0,0,"E"], ["painting_3",1,3,"E",0,1.9], ["plant",1,3,"E",-1.7,0],
]
# Left out now and then, so no two flats match. Never something another item stands on.
const SPARE := ["armchair","plant","plant_2","plant_3","lamp","hanger2","painting_3","chair_4","rug_round","poster_01"]
const SWAPS := {"couch":["couch","couch_pattern"], "rug_persian":["rug_persian","rug_shag"], "painting_1":["painting_1","painting_3","painting_5"], "poster_01":["poster_01","poster_02","poster_03"]}
const FACING := {"S":0.0,"E":PI/2,"N":PI,"W":-PI/2}
# Models whose front is +X instead of +Z.
const SIDEWAYS := ["bed","clock","toilet","mirror","mirror2","bathtub","bathroomSink","bathroomSink2","cabinet_sink","cabinetHigh","washingMachine"]
const DECOR := ["rug","painting","poster"]

var city
var layouts := {}
var glass: StandardMaterial3D
var penthouse: BuildingInterior
var clipped := {}
var floor_menu: Array

func setup(main):
	city = main
	city.api.ui.window(LIFT,"Choose floor",Callable(),{"width":350,"on_open":show_floors})
	city.api.net.on("southbank","floors",open_lift)
	city.api.net.on("southbank","ride",ride)
	city.api.net.on("southbank","arrival",arrive)
	glass = StandardMaterial3D.new()
	glass.albedo_color = Color(0.45,0.62,0.68,0.22)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.15

# spec: scene, at, yaw, half width, front z, depth, floors, sign, tint, pent height (0 = none)
func raise(key, spec):
	var hub = Node3D.new()
	hub.name = key
	hub.position = spec.at
	hub.rotation.y = spec.yaw
	city.district.add_child(hub)
	shell(hub, spec)
	await city.pace()
	lobby(hub, spec)
	var flats = interior(hub, "Flats", plan("flats%d" % spec.floors, spec.floors), Vector3(-11.8,0.02,spec.front-23.9), Vector3(11.8,STOREY*(spec.floors+1),spec.front-0.35), spec.tint)
	for f in range(1,spec.floors+1):
		var pick = RandomNumberGenerator.new()
		pick.seed = hash(key)+f
		for flip in [false,true]: furnish(flats, FLAT, f, 6, 6, flip, pick)
		furnish(flats, HALL, f, 6, 6, false, pick, "h")
		await city.pace()
	lobby_fit(flats)
	hub.add_child(flats)
	open_some(flats)
	await city.pace()
	var stops = []
	var span = flats.interior_max-flats.interior_min
	for f in spec.floors+1:
		# Clear of the flight in the stair hall, against its back wall.
		var spot = flats.interior_min+Vector3(span.x*(4.5/6.0),STOREY*f,span.z*(1.5/6.0))
		if f==0: spot = flats.interior_min+Vector3(span.x*0.92,0,span.z*(2.5/6.0))
		stops.append(["Floor %d" % f if f else "Lobby",spot])
	if spec.pent>0:
		penthouse = interior(hub, "Penthouse", plan("pent",1), Vector3(-13.2,spec.pent-4.0,spec.pent_front-18.4), Vector3(13.2,spec.pent+4.0,spec.pent_front-0.35), Color.WHITE)
		penthouse.lock_entry_doors = true
		penthouse.occupancy = 0.0
		# Seeded, or co-op players would see (and use) different furniture.
		var pick = RandomNumberGenerator.new()
		pick.seed = hash(key)
		furnish(penthouse, PENT_ITEMS, 1, 6, 4, false, pick)
		hub.add_child(penthouse)
		view(hub, spec)
		stops.append(["Penthouse",Vector3(2.2,spec.pent,spec.pent_front-16.2)])
	lifts(hub, stops)
	return hub

# Close the full 27.5 m cut, including the returns to the narrower room.
func view(hub, spec):
	var z = spec.pent_front-0.2
	for s in [-1,1]:
		slab(hub,Vector3(s*13.5,spec.pent+2,z-0.28),Vector3(0.66,4,0.9),spec.stone,false)
	for i in 6:
		slab(hub,Vector3(-11+4.4*i,spec.pent+2,z),Vector3(4.3,3.84,0.06),glass)
	for i in 7:
		slab(hub,Vector3(-13.2+4.4*i,spec.pent+2,z),Vector3(0.14,3.84,0.18),"1d2529",false)
	slab(hub,Vector3(0,spec.pent+1.05,z),Vector3(26.4,0.09,0.16),"1d2529",false)
	for y in [0.0,4.0]:
		slab(hub,Vector3(0,spec.pent+y,z-0.17),Vector3(27.6,0.17,0.8),"1d2529",false)

func plan(key, floors):
	if layouts.has(key): return layouts[key]
	var out = InteriorLayout.new()
	out.columns = 6
	out.light_every = 2
	out.styles = {"u":InteriorLayout.DEFAULT_STYLES.t}
	var maps = [LOBBY]
	for f in floors: maps.append(FLOOR)
	if key=="pent":
		out.rows = 4
		maps = ["",PENTHOUSE]
	else: out.rows = 6
	var plans: Array[InteriorFloorPlan] = []
	for map in maps:
		var one = InteriorFloorPlan.new()
		one.map = map.trim_prefix("\n")
		plans.append(one)
	out.floors = plans
	var flights: Array[InteriorStair] = []
	if key!="pent":
		for f in floors:
			var s = InteriorStair.new()
			s.storey = f
			s.start_cell = Vector2i(3 if f%2 else 2,0)
			s.direction = 3 if f%2 else 1
			s.lane = InteriorStair.Lane.LOW if f%2 else InteriorStair.Lane.HIGH
			s.length_cells = 2
			s.stair_piece = "stairsStone"
			s.guard_piece = "stairsGuardMetal"
			s.rail_piece = "stairsRailMetal"
			flights.append(s)
	out.stairs = flights
	layouts[key] = out
	return out

func interior(_hub, title, layout, low, high, tint):
	var b = BuildingInterior.new()
	b.name = title
	b.layout = layout
	b.interior_min = low
	b.interior_max = high
	b.door_scene = load(DOORS+"kit_door.tscn")
	b.entry_door_scene = load(DOORS+"kit_door_entry.tscn")
	b.lock_entry_doors = true
	b.occupancy = 0.6
	b.finish_tint = tint
	b.walkable_clutter = true
	b.inside_view_distance = 0.0 if title=="Penthouse" else 14.0
	b.bake_static_furnishing = true
	for part in ["Furniture","Decor"]:
		var n = Node3D.new()
		n.name = part
		b.add_child(n)
	return b

# One flat per floor is empty and unlocked, so there is always one to walk into.
func open_some(b):
	b.furnished.connect(func():
		for i in b.apartment_count():
			if i%2 != (i/2)%2: continue
			for door in b.apartment_doors(i):
				door.set("lockpick_only",false)
				door.set("locked",false)
			if b._residents: b._residents._flats[i]["lives"] = false
	, CONNECT_ONE_SHOT)

func furnish(b, items, storey, cols, rows, flip, pick, tag := ""):
	var cell = (b.interior_max-b.interior_min)/Vector3(cols,b.layout.floors.size(),rows)
	var i = 0
	for row in items:
		i += 1
		var item = row[0]
		if pick.randf()<0.12 and item in SPARE: continue
		if SWAPS.has(item): item = SWAPS[item][pick.randi()%SWAPS[item].size()]
		var free = row[3]=="*"
		var side = row[7] if free else row[3]
		var col = cols-1-row[1] if flip else row[1]
		var along = row[4]
		if flip:
			if side in ["E","W"]: side = "W" if side=="E" else "E"
			if free or side in ["N","S"]: along = -along
		var n = make(item)
		if n==null: continue
		# Floors lie 0.05 m above the storey line, wall faces 0.1 m in from the cell's edge.
		var back = SIZES.get(item,0.6)+(0.105 if SIZES.get(item,0.6)==0.0 else 0.18)
		var p = b.interior_min+Vector3((col+0.5)*cell.x,storey*cell.y+row[5]+0.05,(row[2]+0.5)*cell.z)
		var yaw = FACING[side]
		if free: p += Vector3(along,0,row[6])
		else:
			yaw += PI
			match side:
				"N": p += Vector3(along,0,-cell.z/2+back)
				"S": p += Vector3(along,0,cell.z/2-back)
				"W": p += Vector3(-cell.x/2+back,0,along)
				"E": p += Vector3(cell.x/2-back,0,along)
		if item in SIDEWAYS: yaw -= PI/2
		n.position = p
		n.rotation.y = yaw
		n.name = "%s_%d_%d%s" % [item,storey,i,"m" if flip else tag]
		b.get_node("Decor" if n.scene_file_path.ends_with(".glb") else "Furniture").add_child(n)

# Distance from a model's origin to its back. 0 hangs on the wall.
const SIZES := {"toilet":0.67,"bathtub":0.7,"mirror":0.0,"mirror2":0.0,"bathroomSink":0.46,"bathroomSink2":0.28,"couch":0.72,"couch_pattern":0.72,
	"couch_large":0.72,"armchair":0.72,"lamp":0.2,"sideboard":0.29,"sideboard_doors":0.28,"tv":0.4,"fridge":0.42,"stove":0.4,
	"cabinet_sink":0.41,"cabinet_low":0.41,"cabinetHigh":-0.175,"bed":1.23,"drawer":0.33,"painting_1":0.0,"painting_2":0.0,"painting_3":0.0,"painting_4":0.0,"painting_5":0.0,
	"poster_01":0.0,"poster_02":0.0,"poster_03":0.0,"clock":0.0,"plant":0.33,"plant_2":0.63,"plant_3":0.43,"shelf_unit":0.28,"cabinetBig":0.25,"bookshelf":0.3,"desk1":0.55,
	"trashBin":0.28,"washingMachine":0.45,"table_small":0.32,"table_small_3":0.23,"cozy_lantern":0.23,"hanger2":0.29,"rug_doormat":0.6}

func make(item):
	var path = "res://scenes/props/"+("decor/" if item.get_slice("_",0) in DECOR else "")+item+".tscn"
	if !ResourceLoader.exists(path): path = KIT+item+".glb"
	if !ResourceLoader.exists(path): return null
	return load(path).instantiate()

func lobby_fit(b):
	var at = b.interior_min
	var far = b.interior_max
	var spots = [
		["couch",Vector3(at.x+0.95,0,far.z-7),PI/2],["couch_pattern",Vector3(at.x+0.95,0,far.z-10),PI/2],["table_small_2",Vector3(at.x+2.7,0,far.z-8.5),PI/2],
		["plant_3",Vector3(at.x+0.8,0,far.z-4.8),0],["plant_3",Vector3(far.x-0.8,0,far.z-1.6),0],["plant_3",Vector3(at.x+0.8,0,far.z-1.6),0],
		["rug_persian",Vector3(at.x+2.6,0.02,far.z-8.5),0],["rug_persian",Vector3(0,0.02,far.z-4),0],["rug_persian",Vector3(0,0.02,far.z-8),0],
		["soda_vending_machine",Vector3(at.x+0.65,0,far.z-13),PI/2],
		["couch_large",Vector3(-5.2,0,far.z-9.5),0],["couch_large",Vector3(-5.2,0,far.z-5.6),PI],["table_small_2",Vector3(-5.2,0,far.z-7.5),0],
		["rug_persian",Vector3(-5.2,0.02,far.z-7.5),PI/2],["armchair",Vector3(-7.9,0,far.z-7.5),PI/2],["plant_3",Vector3(-2.9,0,far.z-9.6),0],
		["armchair",Vector3(at.x+1.1,0,far.z-16),PI/2],["bookshelf",Vector3(at.x+0.5,0,far.z-18),PI/2],["water_cooler",Vector3(far.x-0.6,0,far.z-15.8),-PI/2],
		["plant",Vector3(far.x-0.7,0,far.z-10.6),0],["painting_1",Vector3(-3,1.9,at.z+4.03),0],["painting_2",Vector3(3,1.9,at.z+4.03),0],
	]
	for i in spots.size():
		var n = make(spots[i][0])
		n.position = Vector3(spots[i][1].x,at.y+0.05+spots[i][1].y,spots[i][1].z)
		n.rotation.y = spots[i][2]
		n.name = "Lobby%d" % i
		b.get_node("Furniture").add_child(n)

func slab(parent, at, size, look, solid := true):
	if solid:
		# All slabs use hub-local coordinates. One body for the whole tower.
		var body = parent.get_node_or_null("Structure")
		if !body:
			body = StaticBody3D.new()
			body.name = "Structure"
			parent.add_child(body)
		var hit = CollisionShape3D.new()
		hit.shape = BoxShape3D.new()
		hit.shape.size = size
		hit.position = at
		body.add_child(hit)
	if look is String and look=="": return
	var mesh = MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.mesh.size = size
	mesh.material_override = look if look is Material else city.material(look)
	mesh.position = at
	parent.add_child(mesh)
	return mesh

func shell(hub, spec):
	var n = load(city.PIECES+"Uptown/Buildings/"+spec.scene+".tscn").instantiate()
	n.name = "Shell"
	# Solid blocks become hollow walls, so there is room for people inside.
	for c in n.find_children("*","CollisionShape3D",true,false):
		if !(c.shape is BoxShape3D): continue
		var size = c.shape.size
		var mid = c.position
		var top = mid.y+size.y/2
		if minf(size.x,size.z)<10:
			if top<LOW+3: c.free()
			continue
		var low = maxf(mid.y-size.y/2,LOW)
		if top>low:
			var tall = Vector3(0,top-low,0)
			var y = (top+low)/2
			for s in [-1,1]:
				slab(hub,Vector3(mid.x+s*size.x/2,y,mid.z),Vector3(0.2,tall.y,size.z),"")
				slab(hub,Vector3(mid.x,y,mid.z+s*size.z/2),Vector3(size.x,tall.y,0.2),"")
			slab(hub,Vector3(mid.x,top-0.15,mid.z),Vector3(size.x,0.3,size.z),"")
		c.free()
	for m in n.find_children("*","MeshInstance3D",true,false):
		m.mesh = cut(m.mesh,spec)
	for o in n.find_children("*","OccluderInstance3D",true,false): o.free()
	hub.add_child(n)

# Cuts the ground floor off a shell, plus a wide opening for the penthouse glass.
# Triangles clear of the cuts keep their vertices; only the ones across a cut are
# rebuilt. A corner is [position, normal, uv, uv2, colour, tangent, tangent sign].
func cut(mesh, spec):
	var key = [mesh,spec.pent]
	if clipped.has(key): return clipped[key]
	var out = ArrayMesh.new()
	for s in mesh.get_surface_count():
		var a = mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ids: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size()))
		var keep = PackedInt32Array()
		var extra = []
		var open_z = spec.pent_front-1.0 if spec.pent>0 else INF
		var sill = spec.pent+0.05
		var head = spec.pent+3.95
		for t in range(0,ids.size(),3):
			var p = v[ids[t]]
			var q = v[ids[t+1]]
			var r = v[ids[t+2]]
			var low = minf(p.y,minf(q.y,r.y))
			var high = maxf(p.y,maxf(q.y,r.y))
			if high<=LOW: continue
			# The old shop shades would hang above the Foundry sign.
			if !spec.pent and low>4.6 and high<4.89 and maxf(p.z,maxf(q.z,r.z))>1.5: continue
			# DecoTower comes with a second luminous canopy and a blue
			# window at the back of its 1.5 m recess. Replace both together.
			if spec.pent>0 and high<7.01 and minf(p.z,minf(q.z,r.z))>=-1.51:
				if low>4.4 and high<5.06: continue
				if maxf(p.z,maxf(q.z,r.z))<-1.49: continue
			var front = p.z>open_z and q.z>open_z and r.z>open_z and high>sill and low<head
			if low>=LOW and !front:
				keep.append(ids[t])
				keep.append(ids[t+1])
				keep.append(ids[t+2])
				continue
			var tri = [corner(a,ids[t]),corner(a,ids[t+1]),corner(a,ids[t+2])]
			var upper = half(tri,LOW,1)
			for poly in ([half(upper,sill,-1),half(upper,head,1)] if front else [upper]):
				for k in range(1,poly.size()-1): extra.append_array([poly[0],poly[k],poly[k+1]])
		if keep.is_empty() and extra.is_empty(): continue
		for c in extra:
			keep.append(v.size())
			v.append(c[0])
			if a[Mesh.ARRAY_NORMAL]: a[Mesh.ARRAY_NORMAL].append(c[1])
			if a[Mesh.ARRAY_TEX_UV]: a[Mesh.ARRAY_TEX_UV].append(c[2])
			if a[Mesh.ARRAY_TEX_UV2]: a[Mesh.ARRAY_TEX_UV2].append(c[3])
			if a[Mesh.ARRAY_COLOR]: a[Mesh.ARRAY_COLOR].append(c[4])
			if a[Mesh.ARRAY_TANGENT]: a[Mesh.ARRAY_TANGENT].append_array(PackedFloat32Array([c[5].x,c[5].y,c[5].z,c[6]]))
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_INDEX] = keep
		for extra_kind in [Mesh.ARRAY_CUSTOM0,Mesh.ARRAY_CUSTOM1,Mesh.ARRAY_CUSTOM2,Mesh.ARRAY_CUSTOM3,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS]: a[extra_kind] = null
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		out.surface_set_material(out.get_surface_count()-1,mesh.surface_get_material(s))
	clipped[key] = out
	return out

func corner(a, i):
	var g = a[Mesh.ARRAY_TANGENT]
	return [a[Mesh.ARRAY_VERTEX][i],
		a[Mesh.ARRAY_NORMAL][i] if a[Mesh.ARRAY_NORMAL] else Vector3.UP,
		a[Mesh.ARRAY_TEX_UV][i] if a[Mesh.ARRAY_TEX_UV] else Vector2.ZERO,
		a[Mesh.ARRAY_TEX_UV2][i] if a[Mesh.ARRAY_TEX_UV2] else Vector2.ZERO,
		a[Mesh.ARRAY_COLOR][i] if a[Mesh.ARRAY_COLOR] else Color.WHITE,
		Vector3(g[i*4],g[i*4+1],g[i*4+2]) if g else Vector3.RIGHT, g[i*4+3] if g else 1.0]

# The part of a polygon above (side 1) or below (side -1) a height.
func half(poly, height, side):
	var out = []
	for k in poly.size():
		var p = poly[k]
		var q = poly[(k+1)%poly.size()]
		var dp = (p[0].y-height)*side
		var dq = (q[0].y-height)*side
		if dp>=0: out.append(p)
		if dp*dq<0:
			var t = dp/(dp-dq)
			var mid = []
			for n in 6: mid.append(p[n].lerp(q[n],t))
			mid.append(p[6])
			out.append(mid)
	return out

# A recessed bay between stone piers. Local +Z faces the street.
const BRONZE := "ad844f"
const METAL := "223438"

func arcade(hub, at, yaw, width, count, stone):
	var wall = Node3D.new()
	wall.position = at
	wall.rotation.y = yaw
	hub.add_child(wall)
	var span = width/count
	if !city.mats.has("tower_panel"):
		var tile = city.material("kit_wallTiles").duplicate()
		tile.albedo_color = Color("45616a")
		city.mats["tower_panel"] = tile
	var panel = city.mats.tower_panel
	slab(wall,Vector3(0,2.12,-0.19),Vector3(width-0.04,2.72,0.08),panel,false)
	slab(wall,Vector3(0,0.35,-0.01),Vector3(width,0.7,0.5),stone,false)
	slab(wall,Vector3(0,0.74,0.02),Vector3(width,0.08,0.54),METAL,false)
	slab(wall,Vector3(0,3.66,0),Vector3(width,0.4,0.48),stone,false)
	slab(wall,Vector3(0,3.94,0.04),Vector3(width,0.16,0.62),METAL,false)
	for i in count:
		var x = -width/2+span*(i+0.5)
		slab(wall,Vector3(x,2.12,-0.06),Vector3(span-0.62,2.66,0.04),glass,false)
		for dx in [-0.24,0.24]:
			slab(wall,Vector3(x+span*dx,2.12,0.0),Vector3(0.09,2.68,0.08),METAL,false)
		slab(wall,Vector3(x,2.89,0.06),Vector3(span-0.52,0.09,0.12),BRONZE,false)
		if i: slab(wall,Vector3(x-span/2,2.12,0.03),Vector3(0.6,2.68,0.54),stone,false)
	for s in [-1,1]: slab(wall,Vector3(s*(width/2-0.17),2.12,0.03),Vector3(0.34,2.68,0.54),stone,false)

func lobby(hub, spec):
	var w = spec.half
	var z = spec.front
	var back = z-spec.depth
	var deco = spec.pent>0
	var stone = spec.stone
	var mid = back/2
	# The upper shell reaches z=0 even where the door is recessed.
	slab(hub,Vector3(0,-0.1,mid),Vector3(w*2,0.22,-back),"dt_pave")
	slab(hub,Vector3(0,2,back+0.08),Vector3(w*2,4,0.16),"")
	arcade(hub,Vector3(0,0,back-(0.0 if deco else 0.24)),PI,w*2-1.6,6 if deco else 5,stone)
	for s in [-1,1]:
		if deco:
			slab(hub,Vector3(s*(w-0.09),2,mid),Vector3(0.2,4,-back),"")
			arcade(hub,Vector3(s*w,0,mid),s*PI/2,-back-1.6,6,stone)
			for end in [-0.38,back+0.38]:
				slab(hub,Vector3(s*(w-0.38),2,end),Vector3(1.42,4,1.42),stone)
			slab(hub,Vector3(s*13.65,2,-0.89),Vector3(3.9,4,1.26),stone)
			arcade(hub,Vector3(s*13.65,0,0),0,3.9,1,stone)
			# Carry the shell's entrance jambs down to the pavement.
			slab(hub,Vector3(s*6.8,2,0.225),Vector3(1.1,4,0.95),stone,false)
			slab(hub,Vector3(s*6.8,2,-0.735),Vector3(1.08,4,0.97),stone)
		else:
			# The side shops meet the loft at x=12.
			slab(hub,Vector3(s*11.91,2,mid),Vector3(0.16,4,24),stone)
			slab(hub,Vector3(s*11.54,2,back-0.14),Vector3(0.78,4,0.86),stone,false)
		for x in [2.0,6.8,11.7]:
			slab(hub,Vector3(s*x,1.78,z),Vector3(0.46,3.56,0.56),stone)
		for x in [4.4,9.25]:
			slab(hub,Vector3(s*x,2.03,z),Vector3(4.46,3.06,0.08),glass)
			slab(hub,Vector3(s*x,0.25,z),Vector3(4.48,0.5,0.36),stone)
			slab(hub,Vector3(s*x,2.75,z+0.12),Vector3(4.5,0.1,0.1),BRONZE,false)
			slab(hub,Vector3(s*x,2.03,z+0.09),Vector3(0.08,3.08,0.1),METAL,false)
		var lamp = OmniLight3D.new()
		lamp.position = Vector3(s*3.4,2.9,z+1.6)
		lamp.light_color = Color("ffd9a0")
		lamp.omni_range = 7
		lamp.light_energy = 1.3
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 45
		hub.add_child(lamp)
		slab(hub,Vector3(s*2.0,2.5,z+0.35),Vector3(0.16,0.5,0.16),"ffe2a8",false)
	slab(hub,Vector3(0,3.81,z-0.02),Vector3(23.9,0.5,0.68),stone)
	if deco:
		# Soffits over the two deep display windows and the entrance.
		for s in [-1,1]:
			slab(hub,Vector3(s*9.53,3.83,-0.56),Vector3(4.39,0.38,1.28),stone,false)
		slab(hub,Vector3(0,5.47,-1.15),Vector3(12.52,3.1,0.8),METAL,false)
		for i in range(-5,6):
			var height = 2.4-0.21*abs(i)
			slab(hub,Vector3(i*1.1,5.54,-0.72),Vector3(0.96,2.64,0.08),"kit_wallWood",false)
			slab(hub,Vector3(i*1.1,5.54,-0.64),Vector3(0.09,height,0.1),BRONZE,false)
		for y in [4.17,6.91]:
			slab(hub,Vector3(0,y,-0.7),Vector3(12.48,0.13,0.26),BRONZE,false)
	# One canopy with a brass fascia, below the Foundry fire escape.
	var edge = z+3.14
	slab(hub,Vector3(0,3.13,z+1.59),Vector3(8.1,0.2,2.86),METAL)
	slab(hub,Vector3(0,3.56,edge-0.11),Vector3(8.12,1.15,0.18),"14191c",false)
	city.picture(spec.sign,Vector3(0,3.56,edge),Vector2(7.7,1.1),0.0,hub)
	for y in [2.95,4.17]: slab(hub,Vector3(0,y,edge-0.1),Vector3(8.23,0.08,0.26),BRONZE,false)
	for x in [-3.8,3.8]: slab(hub,Vector3(x,1.515,z+2.8),Vector3(0.16,3.03,0.16),BRONZE)
	# Desk and mailboxes face the doors.
	city.prop("reception_desk",Vector3(6.2,0.07,z-7),-PI/2,hub)
	city.prop("mailboxes",Vector3(11.7,1.0,z-4.2),-PI/2,hub,false)

func lifts(hub, stops):
	for i in stops.size():
		var at = stops[i][1]
		# Kept awake for arrivals: an interior's own floor sleeps until someone is near.
		slab(hub,at-Vector3(0,0.12,0),Vector3(3.6,0.2,3.0),"")
		var lobby_stop = i==0
		var pent = stops[i][0]=="Penthouse"
		var wall: Vector3
		var yaw = 0.0
		if lobby_stop:
			wall = Vector3(11.7,at.y,at.z)
			yaw = -PI/2
		elif pent:
			wall = Vector3(at.x+2.08,at.y,at.z-0.78)
			yaw = -PI/2
		else:
			wall = Vector3(at.x+0.55,at.y,at.z+1.86)
			yaw = PI
		wall.y += 0.05
		city.prop("elevator",wall,yaw,hub,false)
		var face = Vector3.BACK.rotated(Vector3.UP,yaw)
		# One target across both doors and the call panel.
		var area = city.interact(wall+face*0.28+Vector3.UP*1.3,"Choose floor","Elevator:",
			request_lift.bind(stops,i),Vector3(2.2,2.4,0.4),hub)
		area.rotation.y = yaw
		area.max_distance = 3.0
		area.prompt_provider = func(player):
			return "Elevator: Hands full" if player.hands_full_for_seat() else "Elevator: Choose floor"
		area.info_provider = func(player): return player.hands_full_for_seat()
		stops[i].append(area)
		# Cover the model's painted "07" with the actual landing.
		var panel = wall+face*0.23+Vector3.UP*2.635
		slab(hub,panel,Vector3(1.25,0.29,0.03),city.INK,false).rotation.y = yaw
		var words = city.sign_at(panel+face*0.02,stops[i][0].to_upper(),city.GOLD,0.0026,yaw,hub)
		words.visibility_range_end = 16

func request_lift(player, stops, current):
	if player.is_sitting() or player.hands_full_for_seat(): return
	# The game checked reach and sight on the host. Only send labels to the rider.
	player.set_meta(LIFT,[stops,current])
	var labels = stops.map(func(stop): return stop[0])
	city.api.net.send_to(player.peer_id,"southbank","floors",[labels,current])

func open_lift(peer, data):
	if peer != NetUtil.SERVER_ID: return
	floor_menu = data
	city.api.ui.open(LIFT)

func show_floors(window):
	var box = window.content
	for old in box.get_children():
		box.remove_child(old)
		old.queue_free()
	var labels = floor_menu[0]
	for i in range(labels.size()-1,-1,-1):
		var here = i==floor_menu[1]
		var button = Button.new()
		button.text = labels[i] + ("   •   You are here" if here else "")
		button.disabled = here
		UIThemeLegacy.apply_item_button(button)
		button.add_theme_font_size_override("font_size",21)
		button.add_theme_color_override("font_disabled_color",UIThemeLegacy.ACCENT)
		button.add_theme_stylebox_override("focus",button.get_theme_stylebox("hover"))
		button.pressed.connect(select_floor.bind(i))
		box.add_child(button)

func select_floor(index):
	city.api.ui.close(LIFT)
	city.api.net.send_to_host("southbank","ride",index)

func ride(peer, index):
	if !city.api.net.is_host() or !(index is int): return
	var player = NetUtil.player_for_peer(peer)
	if !player or !player.has_meta(LIFT): return
	var request = player.get_meta(LIFT)
	player.remove_meta(LIFT)
	var stops = request[0]
	var from = request[1]
	if index<0 or index>=stops.size() or index==from: return
	var area = stops[from][2]
	if !is_instance_valid(area) or player.is_dead() or player.is_downed(): return
	if player.is_sitting() or player.hands_full_for_seat(): return
	if area.reach_distance(player.global_position+Vector3.UP*1.5)>area.max_distance: return
	if !InteractionController.server_sees(player,area,Vector3.INF): return
	var dest = stops[index]
	var hub = area.get_parent()
	player.apply_owned_teleport(hub.to_global(dest[1]+Vector3.UP*0.1))
	# West along the apartment hall, southwest toward the lobby or penthouse door.
	var yaw = hub.global_rotation.y + (PI*0.75 if index==0 or dest[0]=="Penthouse" else PI/2)
	city.api.net.send_to(peer,"southbank","arrival",[dest[0],yaw])

func arrive(peer, data):
	if peer != NetUtil.SERVER_ID: return
	var player = city.api.player()
	if !player: return
	player.rotation.y = data[1]
	player.reset_physics_interpolation()
	city.api.ui.toast(data[0])

func list_penthouse():
	var book = PlannerWorld.current
	if !book or !penthouse: return
	for row in book.listings:
		if row.get("id")==PENT: return
	book.listings.append({"id":PENT,"name":"Canal Heights Penthouse","kind":&"flat","building":"Southbank/CanalHeights/Penthouse","apt":0,
		"price":PENT_PRICE,"picture":"res://mods/southbank/preview.png","blurb":"Top of Southbank. Two bedrooms, a pool table and every window you could want."})
	book._merged_listings.clear()
	city.api.autoload("RealEstate").queue_apply()
