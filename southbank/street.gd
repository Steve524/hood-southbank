extends Node

# The streets between the big buildings: shopfront houses along the blank walls
# and in the empty lots, parked cars, kerb furniture, warm lights after dark,
# and the canal promenade.
#
# Everything here is a copy of the game's own models, reduced to one mesh each,
# with no scripts and no bodies of its own.
const SHOPS := "ShopsPack/ShopsBuilding"
const HOUSES := ["01","02","03","04","05","06","07","09","10","11","12","15","18","19","20"]
const CARS := ["hatchback","sedan","sedan2","basic_car"]
const EXTRAS := ["FrontLip","RearLip","SideSkirt","Spoiler","Wheel_DeepDish","Wheel_FiveSpoke","Wheel_Sport","Wheel_Steelie","Wheel_Whitewall"]
const FLAT := 1.2 # a house pressed onto a wall that has room for no more
const WARM := "ffc98a"
# Ground already used in each kind of block, as x0, z0, x1, z1 from its centre.
const EVERY := [[13.4,-15.6,14.6,-14.4],[-14.6,14.4,-13.4,15.6],[11.6,-15.5,12.4,-14.5],[-12.4,14.5,-11.6,15.5],
	# lamp posts
	[17.3,-12.6,18.5,-11.4],[17.3,11.4,18.5,12.6],[-18.5,-12.6,-17.3,-11.4],[-18.5,11.4,-17.3,12.6],[-7.6,-18.5,-6.4,-17.3],[-7.6,17.3,-6.4,18.5]]
const YARD := [-9.4,-11.8,7.2,-3.2]
const USED := {
	"b":[[-15.9,-4.1,1.1,16.6],[2.5,-2.9,16.5,13.0],YARD,[3.5,14.4,6.5,16.6]],
	"w":[[-10.5,-1.4,10.5,14.0],YARD,[-2.6,14,0.6,17]],
	"h":[[-15.1,-14.9,0.6,-0.8],[-0.6,0.8,15.1,14.7],[-0.4,-11.8,16.2,-4],[-13.6,0.8,-1.0,15.4]],
	"d":[[-16.3,-13.4,16.3,12.7],[-7.5,-16.5,7.5,16.5]],
	"l":[[-14.7,-13.7,14.7,13.4],[2.2,-16.6,5.8,-13.7]],
	"foundry":[[-15.8,-15.2,15.8,14],[-5,-18,10,-13]],
	"c":[[-12,-6.8,12,15.4],[-5.6,-16.4,5.6,-8.9],[-10.8,-15.8,-7.2,-12.2]],
	# Keep the three-metre north-facing shop entrance clear of kerb furniture.
	"shop":[[-8.5,-14.9,8.5,5.0],[-9,5.0,10,15.5],[-15,-16,-11,-13],[-13.6,-4.6,-12.4,-3.4],[12.4,-4.6,13.6,-3.4],[-2.0,-17.0,2.0,-12.0]],
	"park":[[-13.6,-13.6,13.6,13.6]],
	"court":[[-11.3,-11.3,11.3,16.6],[-4,-17,4,-10]],
	"cinders":[[-15,-16.5,14.5,13.6],[8.5,5,14.5,16.5]],
	"bloom":[[-14,-17,9,9],[8,-6,17,16.6]],
	"full":[[-18.5,-18.5,18.5,18.5]],
}
# Kerb furniture: model, half length along the street, half depth, height if it
# stops a player (0 if not), what else stands on or by it.
const KIT := {
	"bench":["park_bench",1.0,0.4,0.9],
	"plant":["res://scenes/props/plant_3.tscn",0.5,0.5,0],
	"pot":["res://scenes/props/plant_2.tscn",0.6,0.5,0],
	"can":["ShopProps/StreetTrashCan",0.4,0.4,0],
	"hydrant":["ShopProps/Hydrant",0.3,0.3,0],
	"box":["Props/SmallElectricBox",1.0,0.4,2.2],
	"fuse":["Props/Electricbox",0.6,0.4,2.0],
	"soda":["res://scenes/props/soda_vending_machine.tscn",0.7,0.5,1.8],
	"dumpster":["res://scenes/props/dumpster.tscn",1.3,0.8,1.3],
	"cafe":["ShopProps/CafeTable",1.4,0.5,0],
	"crates":["Props/Pallet",0.8,0.7,1.0],
	"tree":["res://scenes/world/neighborhood/props/street_tree.tscn",2.0,0.6,2.0],
	"stall":["market_stall",1.6,0.8,1.0],
}
# Each block draws from one of these, so neighbours never look the same.
const MOODS := [
	["bench","plant","cafe","can","pot","tree"],
	["crates","dumpster","fuse","hydrant","crates","can"],
	["tree","bench","soda","can","tree","plant"],
	["soda","can","crates","cafe","box","hydrant"],
	["pot","bench","stall","can","plant","fuse"],
]
var city
var meshes := {}
var glows := []
var taken := []
var dice := RandomNumberGenerator.new()
var wait := 0.0
var dark := -1
var last := ""
var post = null

func setup(main):
	city = main
	city.stops["Canal Walk"] = Vector3(1,0,609)

func place():
	glows.clear()
	dark = -1
	last = ""
	for i in 48:
		await dress(i,city.center(i))
		if !is_instance_valid(city.district): return
	await promenade()

# ---------------------------------------------------------------- one block

func dress(i, p):
	dice.seed = 4100+i*77
	var kind = city.BLOCKS[i/6][i%6]
	if city.SHOPS.any(func(row): return row[0]==i): kind = "shop"
	elif i==16: kind = "cinders"
	elif i==20: kind = "bloom"
	elif kind=="t": kind = "full"
	elif i in [14,44]: kind = "foundry"
	elif kind=="m": kind = "h"
	elif kind=="g": kind = "p"
	taken = EVERY.duplicate()
	taken.append_array(USED["park" if kind=="p" else kind])
	if i==5: taken.append([14.0,-12.0,16.0,-7.2]) # the shuttle shelter
	if i==22: taken.append_array([[-12.5,-17,-5.5,-13],[5.5,13,12.5,17],[-17,-6.5,-13,-1.5],[13,-6.5,17,-1.5]]) # ways into the Undertow
	match kind:
		"b":
			for z in [0.6,9.8]: house(p,3,z,9.1,FLAT,16.02,false)
			house(p,3,-9.4,9.0,6.0,15.7)
			await city.pace()
			house(p,1,8.4,10.0,7.0,15.7)
			mural(p,0,12.7,13.9)
			mural(p,0,-12.2,13.4)
			back(p,1,9.4,-9.7)
			back(p,3,-8.4,-8.7)
		"w":
			house(p,3,-9.0,9.6,6.0,15.7)
			await city.pace()
			house(p,1,8.0,10.6,7.0,15.7)
			mural(p,0,12.7,13.8)
			mural(p,0,-12.2,13.3)
			back(p,1,9.0,-9.7)
			back(p,3,-8.0,-8.7)
		"h":
			house(p,2,-7.3,11.8,12.9,14.2)
			await city.pace()
			house(p,0,7.4,12.0,FLAT,14.9,false)
			house(p,3,-7.8,11.0,FLAT,15.35,false)
			house(p,3,7.7,12.4,FLAT,13.35,false)
			house(p,1,7.8,11.0,FLAT,0.75,false)
			# The flats next door: their way in is on the yard side.
			for x in [2.6,7.4,12.2]: window(p,2,x,14.86)
			for z in [3.2,12.4]: window(p,1,-z,15.16)
			mural(p,1,-7.8,15.2,false)
		"d":
			for k in [1,3]:
				for z in [-6.9,5.9]: house(p,k,z if k==3 else -z,12.4,FLAT,16.15,false)
				await city.pace()
		"l","foundry":
			for k in [1,3]:
				for z in [-6.8,6.5]: house(p,k,z if k==3 else -z,13.1,2.4,14.4)
				await city.pace()
		"c":
			for k in [1,3]:
				for z in [-1.7,8.5]: house(p,k,z if k==3 else -z,10.1,2.4,14.4)
				await city.pace()
		"shop":
			house(p,1,-10.3,10.0,5.2,15.6)
			await city.pace()
			house(p,3,9.5,8.4,5.8,15.6)
			mural(p,2,13.0,15.3)
			mural(p,2,-12.7,13.7)
			for k in [1,3]:
				for z in [-9.0,-4.6]: window(p,k,z,8.52)
		"full":
			# Grazing light on the tower's recessed stone bays.
			for a in [-10,0,10]:
				for k in [0,1,3]: glow(spot(p,k,a,17.6)+Vector3.UP*2.8,WARM,1.1,5.5)
	await city.pace()
	if !is_instance_valid(city.district): return
	# Furniture between the buildings and the walkers.
	var mood = MOODS[(i*3+i/6)%MOODS.size()]
	var n = dice.randi_range(0,5)
	for k in 4:
		var along = -13.0+dice.randf()*1.5
		while along<13.0:
			var row = KIT[mood[n%mood.size()]]
			if put(p,k,mood[n%mood.size()],along,15.4): along += row[1]*2+dice.randf_range(0.5,2.6)
			else: along += 1.1
			n += 1
		await city.pace()
		if !is_instance_valid(city.district): return
	# A second row where a lot is open further in.
	if kind in ["w","c","shop"]:
		for k in [1,3] if kind!="c" else [0]:
			for along in [-12.0,-9.2,-6.4,-0.5,2.4,6.0,9.0,12.0]:
				var name = mood[(n+int(along))%mood.size()]
				if name!="tree": put(p,k,name,along,12.4 if kind!="shop" else 10.2)
	lamp(p+Vector3(17.9,0,-12),PI)
	lamp(p+Vector3(-17.9,0,12),0.0)
	if i>=42: lamp(p+Vector3(-7,0,-17.9),-PI/2)
	else: for s in [-1,1]: lamp(p+Vector3(-7,0,17.9*s),PI/2*s)
	if i==5: shelter(p+Vector3(15.1,0,-9.6),PI/2)
	await city.pace()
	if !is_instance_valid(city.district): return
	for k in 4:
		if k==2 and i>=42: continue # the promenade
		for slot in [-8.8,-3.0,2.8,8.6]:
			if dice.randf()<0.62: car(p,k,slot+dice.randf_range(-0.2,0.2))
	if i%6<5 and i<42: traffic_light(p+Vector3(18.1,0,18.1))
	await city.pace()

# Which way side k looks (north, east, south, west) and the spot on it.
func out(k): return [Vector3(0,0,-1),Vector3(1,0,0),Vector3(0,0,1),Vector3(-1,0,0)][k]
func turn(k): return [PI,PI/2,0.0,-PI/2][k]
func spot(p, k, along, far): return p+out(k)*far+Vector3.RIGHT.rotated(Vector3.UP,turn(k))*along

# A shopfront house, front to the street, squeezed to the depth there is.
func house(p, k, along, wide, deep, far, solid := true):
	var key = HOUSES[dice.randi()%HOUSES.size()]
	while key==last: key = HOUSES[dice.randi()%HOUSES.size()]
	last = key
	var mesh = baked(SHOPS+key)
	var b = mesh.get_aabb()
	var grow = Vector3(wide/b.size.x,dice.randf_range(0.95,1.08),deep/-b.position.z)
	var at = spot(p,k,along,far)
	var n = still(SHOPS+key,at-Vector3.RIGHT.rotated(Vector3.UP,turn(k))*b.get_center().x*grow.x,turn(k),grow,0)
	if solid:
		block(at-out(k)*deep/2+Vector3.UP*4,Vector3(wide,8,deep),turn(k))
		claim(p,at-out(k)*deep/2,k,wide/2,deep/2)
	var tone = [WARM,WARM,"ffb36b","ffb199","8fd8d2"][dice.randi()%5]
	glow(at+out(k)*1.0+Vector3.UP*2.9,tone,2.2,9.0)
	return n

# Paint for the blank end of a house, on a board let into its wall.
func mural(p, k, along, far, upper := true):
	var at = spot(p,k,along,far)
	city.box(at-out(k)*0.2+Vector3.UP*2.3,Vector3(4.7,2.5,0.5),city.INK,false).rotation.y = turn(k)
	if upper: for x in [-1.3,1.3]: pane(spot(p,k,along+x,far)+Vector3.UP*5.6,k)
	city.picture("mural_%d" % (1+dice.randi()%4),at+out(k)*0.07+Vector3.UP*2.3,Vector2(4.5,2.3),turn(k))

# Rows of windows for the side of a house that looks into its own yard.
func back(p, k, along, far):
	for x in [-3.0,0.0,3.0]:
		for y in [2.0,5.4]: pane(spot(p,k,along+x,far)+Vector3.UP*y,k)

func pane(at, k):
	city.box(at,Vector3(1.4,1.8,0.3),"b9ad97",false).rotation.y = turn(k)
	var glass = city.box(at+out(k)*0.02,Vector3(1.1,1.5,0.3),"1c2630",false)
	glass.rotation.y = turn(k)
	if dice.randf()<0.4: glass.material_override = lit()

# A lit window with an awning, for plain walls where a house will not fit.
func window(p, k, along, far):
	var at = spot(p,k,along,far)
	for part in [[Vector3(2.9,2.0,0.08),1.75,0.0,"242c31"],[Vector3(2.6,1.7,0.04),1.75,0.05,"lit"]]:
		var pane = city.box(at+out(k)*part[2]+Vector3.UP*part[1],part[0],city.INK if part[3]=="lit" else part[3],false)
		pane.rotation.y = turn(k)
		if part[3]=="lit": pane.material_override = lit()
	var shade = city.box(at+out(k)*0.35+Vector3.UP*3.0,Vector3(3.2,0.1,0.8),["7d2f2c","2f5d56","a8772f"][dice.randi()%3],false)
	shade.basis = Basis(Vector3.UP,turn(k))*Basis(Vector3.RIGHT,0.35)
	for x in [-0.45,0.45]:
		city.box(spot(p,k,along+x,far)+out(k)*0.06+Vector3.UP*1.75,Vector3(0.07,1.7,0.07),"242c31",false)
	glow(at+out(k)*1.0+Vector3.UP*2.2,WARM,1.2,6.0)

func lit():
	if !city.mats.has("lit"):
		var m = StandardMaterial3D.new()
		m.albedo_color = Color("6e5a42")
		m.emission_enabled = true
		m.emission = Color("ffc67d")
		m.emission_energy_multiplier = 0.1
		city.mats["lit"] = m
	return city.mats["lit"]

func put(p, k, name, along, far) -> bool:
	var row = KIT[name]
	if name=="tree": far = 17.5 # by the kerb, or the leaves grow into the houses
	var at = spot(p,k,along,far)
	if !claim(p,at,k,row[1],row[2]): return false
	still(row[0],at,turn(k) if name!="tree" else dice.randf()*TAU)
	if row[3]>0: block(at+Vector3.UP*row[3]/2,Vector3(row[1]*1.8 if name!="tree" else 0.4,row[3],row[2]*1.6 if name!="tree" else 0.4),turn(k))
	match name:
		"cafe":
			for s in [-1,1]: still("res://scenes/props/stool_red.tscn",spot(p,k,along+s*1.1,far),0.0)
		"crates":
			for j in dice.randi_range(2,4): still(["Props/Box01","Props/Box02"][j%2],at+Vector3(0.1*(j%2),0.15+0.38*(j/2),0.3-0.6*(j%2)),dice.randf()*0.3)
		"dumpster":
			still("Props/TrashBag",spot(p,k,along+1.0,far)+out(k)*0.6,dice.randf()*TAU)
	return true

# Takes a rectangle of ground, unless something is there already.
func claim(p, at, k, half, deep) -> bool:
	var h = Vector2(half,deep) if k%2==0 else Vector2(deep,half)
	var c = Vector2(at.x-p.x,at.z-p.z)
	for r in taken:
		if c.x+h.x>r[0] and c.x-h.x<r[2] and c.y+h.y>r[1] and c.y-h.y<r[3]: return false
	taken.append([c.x-h.x,c.y-h.y,c.x+h.x,c.y+h.y])
	return true

# Two wheels on the kerb. Moving cars run 2.5 m from the middle of the road and
# this one starts 4 m from it, so there is half a metre between them.
func car(p, k, along):
	var at = spot(p,k,along,19.0)
	for g in city.circuit.GATES:
		if Vector2(at.x-g[0],at.z-g[1]).length()<11: return
	var key = "res://scenes/vehicles/%s.tscn" % CARS[dice.randi()%CARS.size()]
	var mesh = baked(key)
	var n = MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = paint(key,dice.randi())
	n.visibility_range_end = 150
	at += out(k)*(1.0-mesh.get_aabb().size.x/2)
	var way = turn(k)+PI/2+(PI if dice.randf()<0.1 else 0.0)+dice.randf_range(-0.015,0.015)
	n.basis = Basis(out(k).cross(Vector3.UP),0.08)*Basis(Vector3.UP,way)
	n.position = Vector3(at.x,0.06,at.z)
	city.district.add_child(n)
	var size = mesh.get_aabb().size
	block(Vector3(at.x,size.y/2,at.z),size,way)

func paint(key, pick):
	var files = Array(Vehicle.paint_files_in(Vehicle._model_dir_for_scene(key)))
	if files.is_empty(): return null
	files.sort()
	var file = files[pick%files.size()]
	if !city.mats.has(file):
		var m = baked(key).surface_get_material(0).duplicate()
		m.albedo_texture = load(file)
		city.mats[file] = m
	return city.mats[file]

func shelter(at, yaw):
	var side = Vector3.RIGHT.rotated(Vector3.UP,yaw)
	var front = Vector3.BACK.rotated(Vector3.UP,yaw)
	for part in [[Vector3(0,2.5,0),Vector3(4.2,0.12,1.7)],[Vector3(0,1.25,-0.7),Vector3(4.0,2.5,0.08)],[Vector3(-1.95,1.25,0.6),Vector3(0.1,2.5,0.1)],[Vector3(1.95,1.25,0.6),Vector3(0.1,2.5,0.1)]]:
		city.box(at+part[0].rotated(Vector3.UP,yaw),part[1],city.INK,false).rotation.y = yaw
	city.picture("poster_2",at+side*1.4-front*0.64+Vector3.UP*1.5,Vector2(0.9,1.35),yaw)
	city.sign_at(at+front*0.87+Vector3.UP*2.5,"SHUTTLE",city.GOLD,0.0035,yaw)
	still("park_bench",at-front*0.3-side*0.5,yaw)
	block(at-front*0.7+Vector3.UP*1.25,Vector3(4,2.5,0.1),yaw)
	block(at-front*0.3-side*0.5+Vector3.UP*0.45,Vector3(1.8,0.9,0.6),yaw)
	glow(at+Vector3.UP*2.2,WARM,2.0,7.0)

# The model's post stands off its origin, so it is measured.
func traffic_light(at):
	var key = "ShopProps/TrafficLight"
	if post==null:
		var low = AABB()
		for v in baked(key).get_faces():
			if v.y<0.5: low = AABB(v,Vector3.ZERO) if low==AABB() else low.expand(v)
		post = low.get_center()*Vector3(1,0,1)
	still(key,at-post,0.0,Vector3.ONE,120)
	block(at+Vector3.UP*3,Vector3(0.4,6,0.4),0.0)
	glow(at+Vector3(2,5.5,2),WARM,3.4,17.0)

func lamp(at, yaw):
	still("Props/StreetLightPoll_5",at,yaw,Vector3.ONE,130)
	block(at+Vector3.UP*3,Vector3(0.3,6,0.3),yaw)
	glow(at+Vector3(-1.04,3.85,0).rotated(Vector3.UP,yaw),WARM,3.0,13.0)

# ---------------------------------------------------------------- the canal

# The last road is for walking: planters and posts keep cars out.
func promenade():
	city.box(Vector3(1,0.02,609.1),Vector3(304,0.04,12.9),"dt_sidewalk",false).visibility_range_end = 0
	for x in range(-151,154,2):
		city.box(Vector3(x,0.05,604.0),Vector3(1.0,0.02,0.3),"dt_kerb",false)
	var rail = "UrbanFences/Fence_metalfence_both_sides_topbar"
	var b = baked(rail).get_aabb()
	for j in ceili(306/b.size.x): still(rail,Vector3(-152-b.position.x+j*b.size.x,0.1,615.1),0.0,Vector3.ONE,140)
	block(Vector3(1,0.7,615.2),Vector3(306,1.4,0.3),0.0)
	await city.pace()
	if !is_instance_valid(city.district): return
	for c in 7: # side streets
		var x = -143+48*c
		for s in [-1,1]:
			city.box(Vector3(x+s*4.7,0.35,603.4),Vector3(1.2,0.7,1.2),"dt_kerb",false)
			still(KIT.pot[0],Vector3(x+s*4.7,0.7,603.4),s)
			block(Vector3(x+s*4.7,0.5,603.4),Vector3(1.2,1.0,1.2),0.0)
			for a in [0.9,2.6]:
				city.box(Vector3(x+s*a,0.5,603.4),Vector3(0.24,1.0,0.24),city.INK,false)
				city.box(Vector3(x+s*a,0.88,603.4),Vector3(0.26,0.1,0.26),"efe7d2",false)
				block(Vector3(x+s*a,0.5,603.4),Vector3(0.24,1.0,0.24),0.0)
	await city.pace()
	if !is_instance_valid(city.district): return
	for c in 6: # in front of each block
		var x = -119+48*c
		for a in [-13,0,13]:
			lamp(Vector3(x+a,0,613.9),-PI/2)
			still("park_bench",Vector3(x+a+4,0.04,613.2),0.0)
			block(Vector3(x+a+4,0.45,613.2),Vector3(1.8,0.9,0.6),0.0)
			still(KIT.can[0],Vector3(x+a+6,0.04,613.6))
		for a in [-14,-7,7,14]:
			city.box(Vector3(x+a,0.22,605.6),Vector3(1.8,0.44,1.8),"dt_kerb",false)
			still("ShopProps/UrbanTree" if c%2 else KIT.tree[0],Vector3(x+a,0.1,605.6),a*c)
			block(Vector3(x+a,0.5,605.6),Vector3(1.8,1.0,1.8),0.0)
		# Something to stop for, different at every block.
		if c in [0,3,5]:
			city.prop("food_cart",Vector3(x,0.04,607.0),PI,null,false)
			block(Vector3(x,0.9,607.0),Vector3(2.2,1.8,1.2),0.0)
			city.people.post(&"sb_cart",Vector3(x,0.1,608.1),0.0)
			glow(Vector3(x,2.6,605.9),WARM,2.4,8.0)
		if c in [1,4]:
			for a in [-3.4,0,3.4]:
				still("market_stall",Vector3(x+a,0.04,605.6),0.0)
				block(Vector3(x+a,0.5,605.6),Vector3(2.4,1.0,1.2),0.0)
			glow(Vector3(x,2.8,607.4),"ffb36b",2.6,9.0)
		if c!=2:
			for a in [-10.4,10.4]:
				still("picnic_table",Vector3(x+a,0.04,606.0),0.0)
				block(Vector3(x+a,0.4,606.0),Vector3(1.8,0.8,1.6),0.0)
		city.people.crowd(Vector3(x+[-5,4,0,6,-4,5][c],0.1,610.4),3,1.2)
		string(x)
		await city.pace()
		if !is_instance_valid(city.district): return
	# Its name, over the street that leads to it.
	for s in [-1,1]:
		city.box(Vector3(1+s*5.9,2.4,602.9),Vector3(0.24,4.8,0.24),city.INK,false)
		block(Vector3(1+s*5.9,2.4,602.9),Vector3(0.24,4.8,0.24),0.0)
	city.box(Vector3(1,4.6,602.9),Vector3(12,1.1,0.2),city.INK,false)
	for s in [-1,1]: city.sign_at(Vector3(1,4.6,602.9+s*0.12),"CANAL WALK",city.GOLD,0.014,PI if s<0 else 0.0)

# Bulbs on a wire between the lamp posts.
func string(x):
	city.box(Vector3(x,3.6,613.9),Vector3(26,0.03,0.03),city.INK,false)
	for a in range(-12,13,2):
		if a==0: continue
		city.box(Vector3(x+a,3.48,613.9),Vector3(0.16,0.2,0.16),city.INK,false).material_override = lit()

# ---------------------------------------------------------------- helpers

# Something a player cannot walk through, on the block's shared body.
func block(at, size, yaw):
	var hit = CollisionShape3D.new()
	hit.shape = BoxShape3D.new()
	hit.shape.size = size
	hit.position = at
	hit.rotation.y = yaw
	city.solids(at).add_child(hit)

func still(key, at, yaw := 0.0, grow := Vector3.ONE, seen := 95):
	var n = MeshInstance3D.new()
	n.mesh = baked(key)
	n.basis = Basis(Vector3.UP,yaw)*Basis.from_scale(grow)
	n.position = at
	n.visibility_range_end = seen
	city.district.add_child(n)
	return n

# Any scene as one mesh, made once. Cars lose their tuning parts and are centred.
func baked(key) -> ArrayMesh:
	if meshes.has(key): return meshes[key]
	var scene
	if key.begins_with("res://"): scene = load(key)
	elif key.contains("/"): scene = load(city.PIECES+key+".tscn")
	else: scene = city.api.assets.scene(city.folder.path_join("assets/models/%s.glb" % key))
	var n = scene.instantiate()
	var vehicle = key.contains("/vehicles/")
	var tools = {}
	for m in n.find_children("*","MeshInstance3D",true,false)+([n] if n is MeshInstance3D else []):
		if m.mesh==null or !m.visible: continue
		if vehicle and EXTRAS.any(func(e): return String(m.name).begins_with(e)): continue
		var t = Transform3D.IDENTITY
		var q = m
		while q!=n and q is Node3D:
			t = q.transform*t
			q = q.get_parent()
		for s in m.mesh.get_surface_count():
			var mat = m.get_active_material(s)
			if !tools.has(mat):
				tools[mat] = SurfaceTool.new()
				tools[mat].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[mat].append_from(m.mesh,s,t)
	n.free()
	if vehicle:
		var b = AABB()
		for mat in tools:
			var part = tools[mat].commit().get_aabb()
			b = part if b.size==Vector3.ZERO else b.merge(part)
		var middle = Transform3D(Basis.IDENTITY,-Vector3(b.get_center().x,b.position.y,b.get_center().z))
		for mat in tools.keys():
			var moved = SurfaceTool.new()
			moved.begin(Mesh.PRIMITIVE_TRIANGLES)
			moved.append_from(tools[mat].commit(),0,middle)
			tools[mat] = moved
	var mesh = ArrayMesh.new()
	for mat in tools:
		tools[mat].commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count()-1,mat)
	meshes[key] = mesh
	return mesh

func glow(at, tone, energy, reach):
	var n = OmniLight3D.new()
	n.position = at
	n.light_color = Color(tone)
	n.light_energy = energy
	n.omni_range = reach
	n.light_specular = 0.2
	n.distance_fade_enabled = true
	n.distance_fade_begin = 55
	n.distance_fade_length = 15
	n.visible = dark==1 # a joining player builds these after dusk was handled
	city.district.add_child(n)
	glows.append(n)

# Street lights come on at dusk.
func _process(delta):
	wait -= delta
	if wait>0 or glows.is_empty() or !is_instance_valid(city.district): return
	wait = 1.0
	var hour = city.api.autoload("GameState").time_of_day*24.0
	var now = 1 if hour<6.5 or hour>18.0 else 0
	if now==dark: return
	dark = now
	lit().emission_energy_multiplier = 0.9 if now else 0.1
	for n in glows:
		if is_instance_valid(n): n.visible = now==1
