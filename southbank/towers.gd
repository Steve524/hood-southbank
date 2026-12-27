extends Node

# Walk-in towers. The game's tower meshes are closed shells, so each one loses
# its ground floor and gets a glass lobby. The floors above it are a normal
# HOOD BuildingInterior: stairs, lockable flats, residents and navmesh included.
const STOREY := 3.9
const LOW := 4.0     # height of the lobby cut
const PENT := &"sb_penthouse"
const PENT_PRICE := 48000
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
# Four flats round a stair hall. Capitals are the mirrored flat next door.
const FLOOR := """
+W+ + + + +W+
 t s s s s T
+D+.+-+-+.+D+
WrPh h h hPRW
+ + +P+P+ + +
Wr.k q Q K.RW
+D+ + + + +D+
Wb y.q Q.Y BW
+ + + + + + +
Wn uDq QDU NW
+ + + + + + +
Wn nDq QDN NW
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
# "*" is the middle of the cell. Written for the left flats and mirrored.
const FLAT := [
	["toilet",0,0,"N",-0.9,0], ["bathtub",0,0,"W",0.2,0], ["mirror",0,0,"N",0.7,1.6],
	["couch",0,1,"W",0.3,0], ["table_small",0,1,"*",0.2,0], ["rug_persian",0,1,"*",0,0.01],
	["lamp",0,2,"W",-1.5,0], ["sideboard_small",0,2,"S",-0.95,0], ["tv",0,2,"S",-0.95,0.63],
	["fridge",1,2,"N",-1.2,0], ["stove",1,2,"N",-0.2,0], ["cabinet_sink",1,2,"N",0.75,0], ["table_3",1,2,"S",0.6,0],
	["bed",0,3,"S",0.2,0], ["drawer",0,3,"W",0.9,0], ["painting_1",0,3,"S",0.2,1.9],
	["couch_large",2,3,"E",-0.4,0], ["table_small_2",2,3,"*",0.3,0], ["rug_shag",2,3,"*",0,0.01],
	["wallShelf",2,2,"E",0.9,1.8], ["painting_2",2,4,"E",0,1.8],
	["fridge",1,3,"W",-1.3,0], ["stove",1,3,"W",-0.3,0], ["cabinet_sink",1,3,"W",0.7,0], ["cabinet_low",1,3,"W",1.55,0],
	["toilet",1,4,"W",-1.1,0], ["bathtub",1,4,"N",0.1,0], ["mirror",1,4,"S",0.3,1.6],
	["bed",0,5,"S",0.3,0], ["cabinetBig",0,4,"N",-0.6,0], ["carpet_1",0,5,"*",0,0.01], ["desk1",0,4,"E",0.5,0],
	["armchair",2,5,"S",0.7,0], ["plant",2,5,"S",-1.3,0], ["sideboard_doors",2,4,"E",1.0,0], ["tv",2,4,"E",1.0,0.72],
	["plant_2",0,1,"W",-1.4,0], ["wallShelf",0,2,"W",-0.6,1.7], ["armchair",1,2,"E",0.2,0], ["clock",1,2,"N",-0.2,2.3],
	["lamp",0,3,"S",1.7,0], ["sideboard_small",0,3,"S",-1.5,0], ["bookshelf",2,3,"E",-2.6,0], ["table_2",2,2,"E",0.95,0],
	["painting_2",2,3,"E",-0.4,1.9], ["washingMachine",1,4,"S",-0.8,0], ["lamp",0,5,"S",1.8,0], ["plant_2",1,5,"S",0.8,0], ["shelf_unit",1,5,"S",-0.7,0],
	["poster_01",0,1,"N",1.2,1.6], ["bookshelf",0,2,"W",0.3,0], ["trashBin",1,2,"W",1.4,0],
]
const PENT_ITEMS := [
	["bed",0,0,"N",0.4,0], ["sideboard_small",1,0,"N",-0.6,0], ["rug_persian",0,0,"*",0.3,0.01], ["cabinetBig",0,1,"S",0,0], ["painting_1",0,0,"N",0.4,1.9], ["plant_3",1,0,"E",-1.0,0],
	["bathtub",5,0,"N",0,0], ["toilet",4,0,"N",-0.8,0], ["mirror",4,0,"W",0.4,1.6], ["washingMachine",5,0,"E",0.9,0],
	["fridge",5,1,"N",1.2,0], ["stove",5,1,"N",0.2,0], ["cabinet_sink",5,1,"N",-0.75,0], ["cabinet_low",4,1,"E",0,0], ["table_2",4,1,"*",0,0],
	["billiard_table",3,2,"*",0,0], ["couch_large",2,3,"W",0,0], ["armchair",2,2,"W",1.3,0], ["table_small_2",2,3,"*",0.4,0], ["rug_shag",2,3,"*",0,0.01],
	["sideboard_large",5,3,"E",0,0], ["tv",5,3,"E",0,0.93], ["couch",4,3,"*",0,0], ["plant_3",5,2,"E",-1.2,0], ["lamp",3,3,"S",1.4,0],
	["bed",0,3,"W",-0.2,0], ["desk1",1,2,"N",0,0], ["bookshelf",0,2,"N",0,0], ["carpet_1",0,3,"*",0,0.01],
]
# Models whose front is +X instead of +Z.
const SIDEWAYS := ["wallShelf","clock","toilet","mirror","bathtub","tv"]
const SCENES := {"rug_persian":"decor/","rug_shag":"decor/","carpet_1":"decor/","painting_1":"decor/","painting_2":"decor/","poster_01":"decor/"}

var city
var layouts := {}
var glass: StandardMaterial3D
var penthouse: BuildingInterior
var clipped := {}

func setup(main):
	city = main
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
	lifts(hub, stops, flats.interior_min)
	return hub

# Floor to ceiling glass. The shell has no inside faces, so the city shows.
func view(hub, spec):
	var z = spec.pent_front-0.2
	for i in 6:
		slab(hub,Vector3(-11+4.4*i,spec.pent+2,z),Vector3(4.3,4,0.06),glass)
	for i in 7:
		slab(hub,Vector3(-13.2+4.4*i,spec.pent+2,z),Vector3(0.14,4,0.18),"1d2529",false)
	for y in [0.1,1.05,3.9]:
		slab(hub,Vector3(0,spec.pent+y,z),Vector3(26.4,0.09,0.16),"1d2529",false)

func plan(key, floors):
	if layouts.has(key): return layouts[key]
	var out = InteriorLayout.new()
	out.columns = 6
	out.light_every = 2
	out.styles = {"y":InteriorLayout.DEFAULT_STYLES.k,"u":InteriorLayout.DEFAULT_STYLES.t}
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
			if i%4 != (i/4)%4: continue
			for door in b.apartment_doors(i): door.set("lockpick_only",false)
			if b._residents: b._residents._flats[i]["lives"] = false
	, CONNECT_ONE_SHOT)

func furnish(b, items, storey, cols, rows, flip, pick):
	var cell = (b.interior_max-b.interior_min)/Vector3(cols,b.layout.floors.size(),rows)
	var i = 0
	for row in items:
		i += 1
		var item = row[0]
		if pick.randf()<0.12 and item not in ["bed","toilet","stove","fridge"]: continue
		if item=="couch" and pick.randf()<0.5: item = "couch_pattern"
		var col = cols-1-row[1] if flip else row[1]
		var wall = row[3]
		var along = row[4]
		if flip:
			if wall=="E": wall = "W"
			elif wall=="W": wall = "E"
			if wall in ["N","S","*"]: along = -along
		var n = make(item)
		if n==null: continue
		var size = SIZES.get(item,Vector2(0.6,0.6))
		var p = b.interior_min+Vector3((col+0.5)*cell.x,storey*cell.y+row[5]+0.02,(row[2]+0.5)*cell.z)
		var yaw = 0.0
		match wall:
			"N": p += Vector3(along,0,-cell.z/2+size.y+0.18)
			"S":
				p += Vector3(along,0,cell.z/2-size.y-0.18)
				yaw = PI
			"W":
				p += Vector3(-cell.x/2+size.y+0.18,0,along)
				yaw = PI/2
			"E":
				p += Vector3(cell.x/2-size.y-0.18,0,along)
				yaw = -PI/2
			_: p += Vector3(along,0,along)
		if item in SIDEWAYS: yaw -= PI/2
		n.position = p
		n.rotation.y = yaw
		n.name = "%s_%d_%d%s" % [item,storey,i,"m" if flip else ""]
		b.get_node("Decor" if n.scene_file_path.ends_with(".glb") else "Furniture").add_child(n)

# Distance from a model's origin to its back.
const SIZES := {"toilet":Vector2(0,0.67),"bathtub":Vector2(0,0.7),"mirror":Vector2(0,0),"couch":Vector2(0,0.72),"couch_pattern":Vector2(0,0.72),
	"couch_large":Vector2(0,0.72),"armchair":Vector2(0,0.72),"lamp":Vector2(0,0.2),"sideboard_small":Vector2(0,0.26),"sideboard_large":Vector2(0,0.29),
	"sideboard_doors":Vector2(0,0.28),"tv":Vector2(0,0.33),"fridge":Vector2(0,0.42),"stove":Vector2(0,0.4),"cabinet_sink":Vector2(0,0.5),"cabinet_low":Vector2(0,0.41),
	"table_3":Vector2(0,0.63),"bed":Vector2(0,0.61),"drawer":Vector2(0,0.33),"painting_1":Vector2(0,0),"painting_2":Vector2(0,0),"poster_01":Vector2(0,0),
	"plant":Vector2(0,0.33),"plant_3":Vector2(0,0.43),"shelf_unit":Vector2(0,0.28),"cabinetBig":Vector2(0,0.25),"bookshelf":Vector2(0,0.3),"desk1":Vector2(0,0.55),
	"trashBin":Vector2(0,0.28),"plant_2":Vector2(0,0.45),"wallShelf":Vector2(0,0),"clock":Vector2(0,0),"table_2":Vector2(0,0.63),"washingMachine":Vector2(0,0.5)}

func make(item):
	var path = "res://scenes/props/"+SCENES.get(item,"")+item+".tscn"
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
		["plant",Vector3(far.x-0.7,0,far.z-10.6),0],["painting_1",Vector3(-3,1.9,at.z+4.15),0],["painting_2",Vector3(3,1.9,at.z+4.15),0],
	]
	for i in spots.size():
		var n = make(spots[i][0])
		n.position = Vector3(spots[i][1].x,at.y+spots[i][1].y,spots[i][1].z)
		n.rotation.y = spots[i][2]
		n.name = "Lobby%d" % i
		b.get_node("Furniture").add_child(n)

func slab(parent, at, size, look, solid := true):
	var mesh = MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.mesh.size = size
	# No look: a wall you can bump into but not see.
	if look is String and look=="": mesh.hide()
	else: mesh.material_override = look if look is Material else city.material(look)
	if !solid:
		mesh.position = at
		parent.add_child(mesh)
		return mesh
	var body = StaticBody3D.new()
	var hit = CollisionShape3D.new()
	hit.shape = BoxShape3D.new()
	hit.shape.size = size
	body.position = at
	body.add_child(hit)
	body.add_child(mesh)
	parent.add_child(body)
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
		if (dp>=0)!=(dq>=0):
			var t = dp/(dp-dq)
			var mid = []
			for n in 6: mid.append(p[n].lerp(q[n],t))
			mid.append(p[6])
			out.append(mid)
	return out

func lobby(hub, spec):
	var w = spec.half
	var z = spec.front
	var back = z-spec.depth
	slab(hub,Vector3(0,-0.1,(z+back)/2),Vector3(w*2,0.22,spec.depth),"dt_pave")
	for s in [-1,1]:
		slab(hub,Vector3(s*(w-0.15),LOW/2,(z+back)/2),Vector3(0.3,LOW,spec.depth),spec.stone)
		if w>12.6: slab(hub,Vector3(s*(w+12)/2,LOW/2,z-0.3),Vector3(w-12,LOW,0.6),spec.stone)
		for x in [2.0,6.8,11.7]:
			slab(hub,Vector3(s*x,LOW/2,z),Vector3(0.45,LOW,0.6),spec.stone)
		for x in [4.4,9.25]:
			slab(hub,Vector3(s*x,LOW/2,z),Vector3(4.5,LOW,0.08),glass)
			slab(hub,Vector3(s*x,0.25,z),Vector3(4.5,0.5,0.3),spec.stone)
			slab(hub,Vector3(s*x,2.75,z),Vector3(4.5,0.1,0.16),"273038",false)
		var lamp = OmniLight3D.new()
		lamp.position = Vector3(s*3.4,2.9,z+1.6)
		lamp.light_color = Color("ffd9a0")
		lamp.omni_range = 7
		lamp.light_energy = 1.3
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 45
		hub.add_child(lamp)
		slab(hub,Vector3(s*2.0,2.5,z+0.4),Vector3(0.16,0.5,0.16),"ffe2a8",false)
	slab(hub,Vector3(0,LOW/2,back+0.15),Vector3(w*2,LOW,0.3),spec.stone)
	slab(hub,Vector3(0,LOW-0.15,z-0.2),Vector3(w*2,0.5,0.9),spec.stone)
	# Awning over the doors with the name on its front, clear of any fire escape.
	slab(hub,Vector3(0,3.15,z+1.5),Vector3(6.4,0.2,3.0),"1d2529")
	city.picture(spec.sign,Vector3(0,3.75,z+3.14),Vector2(7.7,1.2),0.0,hub)
	slab(hub,Vector3(0,3.75,z+3.02),Vector3(7.9,1.35,0.2),"14191c",false)
	for x in [-2.9,2.9]: slab(hub,Vector3(x,1.55,z+2.8),Vector3(0.12,3.1,0.12),"c8a55a")
	# Desk and mailboxes face the doors.
	city.prop("reception_desk",Vector3(6.2,0.02,z-7),-PI/2,hub)
	city.prop("mailboxes",Vector3(11.55,1.0,z-4.2),-PI/2,hub,false)

func lifts(hub, stops, low):
	for i in stops.size():
		var at = stops[i][1]
		# Kept awake for arrivals: an interior's own floor sleeps until someone is near.
		slab(hub,at-Vector3(0,0.12,0),Vector3(3.6,0.2,3.0),"")
		var lobby_stop = i==0
		var pent = stops[i][0]=="Penthouse"
		var wall = Vector3(at.x,at.y,low.z+(STOREY if false else 0.0))
		var yaw = 0.0
		if lobby_stop:
			wall = Vector3(11.6,at.y,at.z)
			yaw = -PI/2
		elif pent:
			wall = Vector3(at.x+2.0,at.y,at.z-1.2)
			yaw = -PI/2
		else:
			wall = Vector3(at.x+0.55,at.y,at.z+1.72)
			yaw = PI
		city.prop("elevator",wall,yaw,hub,false)
		var face = Vector3.BACK.rotated(Vector3.UP,yaw)
		var side = Vector3.RIGHT.rotated(Vector3.UP,yaw)
		if i<stops.size()-1:
			button(hub,wall+face*0.35-side*0.5+Vector3.UP*1.2,"Up to "+stops[i+1][0],stops[i+1][1])
		if i>0:
			button(hub,wall+face*0.35+side*0.5+Vector3.UP*1.2,"Down to "+stops[i-1][0],stops[i-1][1])
		if lobby_stop and stops.size()>2:
			var last = stops[-1]
			button(hub,wall+face*0.35+side*0.5+Vector3.UP*1.2,"Express to "+last[0],last[1])
		elif i>1:
			button(hub,wall+face*0.35+Vector3.UP*2.1,"Express to Lobby",stops[0][1])
		var words = city.sign_at(wall+face*0.4+Vector3.UP*2.95,stops[i][0].to_upper(),city.GOLD,0.0035,yaw,hub)
		words.visibility_range_end = 16

func button(hub, at, title, dest):
	var area = city.interact(at,title,"Elevator:",func(player):
		if !player.is_sitting() and !player.hands_full_for_seat():
			player.apply_owned_teleport(hub.to_global(dest+Vector3.UP*0.1))
	,Vector3(0.7,0.8,0.5),hub)
	area.max_distance = 2.6

func list_penthouse():
	var book = PlannerWorld.current
	if !book or !penthouse: return
	for row in book.listings:
		if row.get("id")==PENT: return
	book.listings.append({"id":PENT,"name":"Canal Heights Penthouse","kind":&"flat","building":"Southbank/CanalHeights/Penthouse","apt":0,
		"price":PENT_PRICE,"picture":"res://mods/southbank/preview.png","blurb":"Top of Southbank. Two bedrooms, a pool table and every window you could want."})
	book._merged_listings.clear()
	city.api.autoload("RealEstate").queue_apply()
