extends Node

const PIECES := "res://scenes/world/city/pieces/"
const CREW := &"southbank_cinders"
const HOME := Vector3(17, 0.15, 58)
const STOP := Vector3(133, 0.12, 233)
const GOLD := "ffbb47"
const INK := "19232b"
const BLOCKS := [
	"bdlhpd",
	"wpgbmh",
	"cwlhdw",
	"pmcbgl",
	"dhwtbp",
	"ltpcwm",
	"mbdhlw",
	"wdlpmc",
]
# North-facing shopfronts. Each tuple is block, name, accent, stock, price.
const SHOPS := [
	[5, "LAST STOP", "f49742", "coffee", 8],
	[1, "FAT SLICE", "da5032", "pizza_slice", 12],
	[10, "RED LINE", "bf2f36", "dispatch", 0],
	[12, "BLUE HOUR", "398fa7", "soda_can", 6],
	[21, "NIGHT OWL", "9572cb", "bloom", 0],
	[29, "STACKS", "eba139", "burger", 14],
	[31, "SUGAR RUSH", "e76c96", "donut_chocolate", 9],
	[39, "THE PRESS", "2c9984", "print", 0],
	[42, "WEST FREIGHT", "d14c35", "depot", 0],
	[46, "PIER NINE", "4287ae", "water_bottle", 5],
]
var api
var district: Node3D
var mats := {}
var scenes := {}
var stops := {}
var bloom
var cinders
var circuit

func _mod_init(hood, mod):
	api = hood
	bloom = load("res://mods/southbank/bloom.gd").new()
	cinders = load("res://mods/southbank/cinders.gd").new()
	circuit = load("res://mods/southbank/circuit.gd").new()
	add_child(circuit)
	for part in [bloom, cinders]:
		add_child(part)
		part.setup(hood, mod)
	stops["Old town shuttle"] = HOME
	stops["Southbank shuttle"] = STOP
	stops["Canal Sprint"] = Vector3(1,0,292)
	stops["Cinders Court"] = center(16)
	stops["Night Bloom garden"] = center(20)
	for shop in SHOPS:
		stops[shop[1]] = center(shop[0]) + Vector3(0,0,-14)
	hood.phone.add_app({"id":"southbank", "label":"Southbank", "glyph":&"map", "build":guide}, mod.id)
	hood.world.on_ready(build)

func guide(page, ui):
	page.add_child(ui.title("SOUTHBANK"))
	page.add_child(ui.label("Tap a stop to mark it on your map.", 16, true))
	var list = ui.list(page)
	for key in stops:
		list.add_child(ui.button(key, mark.bind(key)))

func mark(key):
	MapWindow.set_marker(stops[key])
	api.ui.toast("Marked  /  " + key)

func center(i: int) -> Vector3:
	return Vector3(-119 + 48 * (i % 6), 0.12, 248 + 48 * floori(i / 6.0))

func build(world):
	# World-ready can be emitted again when a co-op peer finishes its scene.
	# Keep one deterministic district per world. Duplicating routes here would
	# make traffic spawn with different node paths on the two peers.
	if is_instance_valid(district):
		return
	if world.get_node_or_null("Southbank") != null:
		return
	var rig = WorldMapRig.current
	if !rig or !world.has_node("City/Fences/Fence_brick_wall40") or rig.bounds_max.y > 215:
		api.log_error("Southbank needs the original downtown map.", "southbank")
		return
	district = Node3D.new()
	district.name = "Southbank"
	world.add_child(district)
	rig.bounds_min.x = minf(rig.bounds_min.x, -155)
	rig.bounds_max.y = 617
	rig.zoom_max = 245
	for id in [39,40,41,42]:
		var wall = world.get_node_or_null("City/Fences/Fence_brick_wall%d" % id)
		if wall: wall.queue_free()
	var skyline = world.get_node_or_null("City/Buildings/Skyline_Tower2")
	if skyline: skyline.hide()
	streets()
	circuit.place()
	for i in 48:
		var p = center(i)
		block(i, p)
		paths(world, i, p)
	for shop in SHOPS: venue(shop, center(shop[0]))
	bloom.place(district, center(20))
	cinders.place(district, center(16))
	shuttle(HOME, STOP + Vector3(-2,0.15,0), "SOUTHBANK")
	shuttle(STOP, HOME + Vector3(-2,0.15,0), "OLD TOWN")
	api.log_info("Southbank ready / 48 blocks", "southbank")

func material(key: String):
	if !mats.has(key):
		if key.begins_with("dt_"):
			mats[key] = load("res://resources/world/downtown/" + key + ".tres")
		else:
			var mat = StandardMaterial3D.new()
			mat.albedo_color = Color(key)
			mats[key] = mat
	return mats[key]

func box(at: Vector3, size: Vector3, color: String, solid := true):
	var mesh = MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.mesh.size = size
	mesh.material_override = material(color)
	if solid:
		var body = StaticBody3D.new()
		var hit = CollisionShape3D.new()
		hit.shape = BoxShape3D.new()
		hit.shape.size = size
		body.add_child(hit)
		body.add_child(mesh)
		body.position = at
		district.add_child(body)
	else:
		mesh.position = at
		mesh.visibility_range_end = 105
		district.add_child(mesh)
	return mesh

func piece(key: String, at: Vector3, yaw := 0.0):
	var path = PIECES + key + ".tscn" if !key.begins_with("res://") else key
	if !scenes.has(path):
		scenes[path] = load(path)
	var n = scenes[path].instantiate()
	n.position = at
	n.rotation.y = yaw
	district.add_child(n)
	return n

func sign_at(at, words, color, pixels := 0.012, yaw := PI):
	var label = Label3D.new()
	label.text = words
	label.position = at
	label.font_size = 64
	label.outline_size = 7
	label.modulate = Color(color)
	label.pixel_size = pixels
	label.rotation.y = yaw
	label.visibility_range_end = 115
	district.add_child(label)
	return label

func interact(at, title, verb, callback):
	var area = Interactable.new()
	area.name = "Stop_" + str(district.get_child_count())
	area.display_name = title
	area.verb = verb
	area.position = at
	area.punch_on_interact = false
	var shape = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1.5,1.6,1.3)
	area.add_child(shape)
	area.interacted.connect(callback)
	district.add_child(area)
	return area

func shuttle(p, dest, title):
	box(p+Vector3(0,1.3,0),Vector3(0.15,2.6,0.15),INK)
	box(p+Vector3(0,2.5,0),Vector3(2.6,0.85,0.16),INK,false)
	for side in [-1,1]:
		sign_at(p+Vector3(0,2.5,side*0.09),"BUS  /  "+title,GOLD,0.004,PI if side<0 else 0.0)
	interact(p+Vector3.UP*1.2,title,"Ride free",func(player):
		if !player.is_sitting() and !player.hands_full_for_seat():
			player.apply_owned_teleport(dest))

func streets():
	box(Vector3(1,-0.25,416),Vector3(308,0.5,400),"dt_asphalt")
	box(Vector3(146,-0.24,209.25),Vector3(16,0.5,13.5),"dt_asphalt")
	# Keep the old town's back lots closed except at the opened wall.
	box(Vector3(-7.5,1,216),Vector3(291,2.2,0.45),"dt_kerb")
	for x in [138,154]:
		box(Vector3(x,0.7,209.3),Vector3(0.35,1.5,13.5),"dt_kerb")
		box(Vector3(x,3.7,214),Vector3(0.42,7.4,0.42),INK)
	box(Vector3(146,6.55,214),Vector3(16,2,0.5),INK)
	sign_at(Vector3(146,6.55,213.73),"S O U T H B A N K",GOLD,0.025)
	sign_at(Vector3(146,6.55,214.27),"OLD TOWN   /   NORTH","ffffff",0.021,0.0)
	# Back the perimeter with a second row, including the old town seam.
	box(Vector3(1,-1.55,400),Vector3(500,2,433),"dt_pave",false).visibility_range_end = 0
	for x in range(-151,134,19):
		if x < -110 or x >= 58:
			piece("Buildings/Building02",Vector3(x,0,214))
	for side in [-1,1]:
		for z in range(190,617,26):
			var at = Vector3(1+side*186,-1,z)
			tower("CastIronLoft" if z%52==8 else "BrickWalkup_brown9",at,-side*PI/2)
		box(Vector3(1+side*153.5,0.75,416),Vector3(1,1.5,400),"dt_kerb")
		for z in range(214,617,24):
			piece("Buildings/Building02", Vector3(1+side*155,0,z+side*9.5),-side*PI/2)
	box(Vector3(1,0.65,615.5),Vector3(308,1.3,1),"dt_kerb")
	for side in [-1,1]:
		box(Vector3(1+side*154,4,416),Vector3(0.3,9,400),INK).hide()
	box(Vector3(1,4,616),Vector3(308,9,0.3),INK).hide()
	box(Vector3(-7.5,4,215.9),Vector3(291,9,0.3),INK).hide()
	# Canal at the far end, with the opposite bank outside the playable area.
	box(Vector3(1,-2.5,673),Vector3(560,1,120),"315767")
	for x in range(-180,185,36):
		var key = ["OfficeSlab_70","BrickWalkup","DeckBlock","CastIronLoft","OfficeSlab"][(x+180)/36%5]
		tower(key,Vector3(x,-2,710+abs(x%25)),PI)
	for row in 9:
		for col in 7:
			var p = Vector3(-143+48*col,0.014,224+48*row)
			for offset in [10,17,24,31,38]:
				if col<6: box(p+Vector3(offset,0,0),Vector3(3,0.015,0.13),"e4b968",false)
				if row<8: box(p+Vector3(0,0,offset),Vector3(0.13,0.015,3),"e4b968",false)
			if row%2==0 and col<6:
				for step in range(-4,5):
					box(p+Vector3(6,0,step),Vector3(2.4,0.015,0.48),"dfdad0",false)

func tower(key, at, yaw := 0.0):
	piece("Uptown/Buildings/"+key.get_slice("_",0)+"/"+key,at,yaw)

func block(i, p):
	box(p-Vector3.UP*0.12,Vector3(37,0.24,37),"dt_sidewalk")
	var kind = BLOCKS[i/6][i%6]
	var shop = SHOPS.any(func(row): return row[0]==i)
	for s in [-1,1]:
		piece("res://scenes/world/neighborhood/props/street_lamp.tscn",p+Vector3(17.9*s,0,12*s),PI if s>0 else 0.0)
		piece("ShopProps/UrbanTree",p+Vector3(-14*s,0,15*s))
		piece("Props/TrashBin",p+Vector3(-12*s,0,15*s))
	if i==16 or i==20:
		piece("Buildings/Building01",p+Vector3(5,0,11.5),PI)
		return
	if shop:
		piece("Buildings/Building02",p+Vector3(10,0,6),PI)
		for s in [-1,1]:
			piece("Props/TrashBag",p+Vector3(s*12,0,6))
			piece("ShopProps/UrbanTree",p+Vector3(s*13,0,-4))
		return
	match kind:
		"b","w":
			for s in [-1,1]:
				tower("BrickWalkup_navy" if i%2 else "BrickWalkup",p+Vector3(8.7*s,0,13*s),0.0 if s>0 else PI)
				piece("Props/TrashBag",p+Vector3(-13*s,0,5*s))
		"d": tower("DeckBlock_dock" if i>30 else "DeckBlock",p+Vector3(0,0,12),0.0)
		"l": tower("CastIronLoft_green" if i%2 else "CastIronLoft_cream",p+Vector3(0,0,-12),PI)
		"t": tower("DecoTower_120" if i%2 else "OfficeSlab_70",p+Vector3(0,0,16))
		"p","g":
			box(p,Vector3(27,0.08,27),"486343",false)
			for x in [-10,0,10]:
				for z in [-10,10]:
					piece("ShopProps/UrbanTree",p+Vector3(x,0,z))
					box(p+Vector3(x,0.25,z*0.78),Vector3(3,0.5,0.65),"dt_kerb")
			if kind=="p":
				for s in [-1,1]:
					box(p+Vector3(5*s,0.35,0),Vector3(1.6,0.7,8),"dt_kerb")
				box(p+Vector3(0,0.18,0),Vector3(8.4,0.36,8),"348593")
			else:
				for s in [-1,1]:
					piece("ShopProps/CafeTable",p+Vector3(6*s,0,0))
		"m","h":
			for s in [-1,1]:
				piece("Buildings/Building04",p+Vector3(-15*s,0,-s),0.0 if s>0 else PI)
				for j in 4:
					var at = p+Vector3(s*(4+j*2.3),0,-s*8)
					piece("Props/Pallet",at)
					piece("Props/Box01",at+Vector3.UP*0.2)
		_:
			tower("StackedTenements_teal",p+Vector3(0,0,14))
			piece("Buildings/Building01",p+Vector3(5,0,-15),PI)

func paths(world, i, p):
	var path = NpcPath.new()
	path.name = "SouthWalk%d" % i
	path.curve = Curve3D.new()
	path.npc_count = 2
	if i in [10,16] and GangCatalog.has_gang(CREW):
		path.gang_faction = CREW
		path.mafia_chance = 0.35
		path.archetype = &"mafia"
	for v in [Vector3(-17,0,-17),Vector3(17,0,-17),Vector3(17,0,17),Vector3(-17,0,17),Vector3(-17,0,-17)]:
		path.curve.add_point(p+v+Vector3.UP*0.08)
	world.get_node("NpcRoutes/Walks").add_child(path)
	if i%2 or (i/6)%2: return
	var lane = MavsTrafficPath.new()
	lane.name = "SouthLoop%d" % i
	lane.vehicle_count = 3
	lane.cruise_speed = 9
	lane.curve = Curve3D.new()
	var mid = p+Vector3(24,-0.09,24)
	for j in 13:
		var v = [Vector3(-46,0,-39),Vector3(-46,0,0),Vector3(-46,0,39)][j%3]
		lane.curve.add_point(mid+v.rotated(Vector3.UP,PI/2*floori(j/3.0)))
	world.get_node("VehicleRoutes/Lanes").add_child(lane)


func venue(shop, p):
	var title = shop[1]
	var accent = shop[2]
	var stock = shop[3]
	var freight = stock in ["depot","dispatch","print"]
	var q = p+Vector3(0,0,-6)
	# Open shopfront, split display windows and a three-metre clear entrance.
	box(q+Vector3(0,4.25,0),Vector3(17,0.5,12.4),"dt_kerb")
	if freight:
		box(q+Vector3(0,5.85,1),Vector3(16,2.8,10),"dt_pave")
		for x in range(-6,7,3):
			box(q+Vector3(x,5.9,-4.05),Vector3(2.4,1.4,0.16),INK,false)
			box(q+Vector3(x,5.9,-4.15),Vector3(0.09,1.4,0.1),accent,false)
	elif shop[0] in [1,29,31]:
		for x in range(-8,9):
			var shade = box(q+Vector3(x,3,-7.1),Vector3(1,0.16,2.1),accent if x%2 else "f6e7c6",false)
			shade.rotation.x = -0.22
	elif stock=="bloom":
		for s in [-1,1]:
			box(q+Vector3(s*8.4,3.1,-6.6),Vector3(0.25,6.2,0.25),accent)
			sign_at(q+Vector3(s*8.4,5.3,-6.8),"ÃƒÂ¢Ã‹Å“Ã¢â‚¬Â¦","dbb0ff",0.028)
	else:
		for s in [-1,1]:
			piece("ShopProps/CafeTable",q+Vector3(s*5,0,-8.4))
	box(q+Vector3(0,2,6),Vector3(17,4,0.3),"dt_kerb")
	box(q+Vector3(0,3.75,-6.25),Vector3(17,1.35,0.42),accent)
	if shop[0] not in [1,29,31]:
		box(q+Vector3(0,3.05,-6.8),Vector3(17,0.16,1.65),INK)
	sign_at(q+Vector3(0,3.77,-6.48),title,"fff6e2",0.013)
	for s in [-1,1]:
		box(q+Vector3(8.35*s,2,0),Vector3(0.3,4,12),"dt_kerb")
		box(q+Vector3(5*s,0.52,-6),Vector3(6.8,1.04,0.3),INK)
		for dx in [1.62,5,8.3]:
			box(q+Vector3(dx*s,2,-6),Vector3(0.2,4,0.3),INK)
		box(q+Vector3(5*s,2.05,-6),Vector3(6.7,0.09,0.2),accent)
		box(q+Vector3(4*s,3.96,0),Vector3(4,0.08,0.35),"fff6dd",false)
		var light = OmniLight3D.new()
		light.position = q+Vector3(4*s,3,0)
		light.light_color = Color("ffdfb5")
		light.omni_range = 7
		light.light_energy = 1.15
		light.distance_fade_enabled = true
		light.distance_fade_begin = 42
		district.add_child(light)
		for j in 3:
			var at = q+Vector3(5.7*s,0,-3+j*3.3)
			if freight:
				piece("Props/Pallet",at)
				for level in range(1+(shop[0]+j)%4):
					piece("Props/Box01",at+Vector3.UP*(0.2+0.4*level))
			elif j==2:
				piece("ShopProps/ShopFridgeTall",at,PI)
			else:
				piece("ShopProps/CafeTable",at)
				for side in [-1,1]:
					box(at+Vector3(0,0.24,side),Vector3(1.45,0.48,0.44),accent)
	box(q+Vector3(0,0.55,2.5),Vector3(6,1.1,1),accent)
	for x in range(-2,3):
		box(q+Vector3(x,0.54,1.98),Vector3(0.94,0.85,0.05),INK,false)
	box(q+Vector3(1.8,1.33,2.4),Vector3(0.55,0.32,0.4),INK)
	box(q+Vector3(1.8,1.39,2.19),Vector3(0.4,0.09,0.04),"8ebd91",false)
	box(q+Vector3(0,1.12,2.5),Vector3(6.2,0.1,1.15),INK)
	piece("Props/Box01" if freight else "ShopProps/SodaMachine",q+Vector3(-2,1.18,2.5),PI)
	var at = q+Vector3(0,1.3,1.9)
	var message = ""
	match stock:
		"bloom":
			message = "NIGHT BLOOM   /   CASH BUYER"
			interact(at,title,"Sell Night Bloom",bloom.sell)
		"dispatch","depot","print":
			message = cinders.station(stock, at)
		_:
			message = stock.to_upper().replace("_"," ")+"    $"+str(shop[4])
			interact(at,title,"Buy "+message,buy.bind(StringName(stock),shop[4]))
	sign_at(q+Vector3(0,2.4,5.8),message,"fff3bf",0.007)

func buy(player, id, price):
	if api.autoload("GameState").try_spend(price,player):
		WorldRuntime.give_or_drop(player,id,1)
	else:
		player._toast_owner("You need $%d cash." % price,UIManager.ToastKind.WARN)
