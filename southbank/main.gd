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
var towers
var people
var air
var traffic
var street
var under
var pins
var folder := ""
var ticks := 0
var paced := false

func _mod_init(hood, mod):
	api = hood
	folder = mod.dir
	bloom = load("res://mods/southbank/bloom.gd").new()
	cinders = load("res://mods/southbank/cinders.gd").new()
	circuit = load("res://mods/southbank/circuit.gd").new()
	add_child(circuit)
	towers = load("res://mods/southbank/towers.gd").new()
	people = load("res://mods/southbank/people.gd").new()
	air = load("res://mods/southbank/air.gd").new()
	traffic = load("res://mods/southbank/traffic.gd").new()
	add_child(traffic)
	street = load("res://mods/southbank/street.gd").new()
	under = load("res://mods/southbank/undertow.gd").new()
	pins = load("res://mods/southbank/pins.gd").new()
	for part in [towers, people, air, street, under, pins]:
		add_child(part)
		part.setup(self)
	for part in [bloom, cinders]:
		add_child(part)
		part.setup(hood, mod)
	stops["Old town shuttle"] = HOME
	stops["Southbank shuttle"] = STOP
	stops["Canal Sprint"] = Vector3(1,0,292)
	stops["Cinders Court"] = center(16)
	stops["Night Bloom garden"] = center(20)
	stops["Canal Heights"] = center(27) + Vector3(0,0,20)
	stops["The Foundry Lofts"] = center(14) + Vector3(0,0,-16)
	stops["Block party"] = center(7)
	stops["Ball court"] = center(18)
	stops["Street market"] = center(32)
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
	# A joining player gets the ground and the routes now, and the buildings a
	# piece per frame once their body has arrived: more load during the join
	# holds up the host's messages until the game gives up. The host builds in
	# one go, because its walking map is read two seconds from now.
	paced = !NetUtil.is_server(self)
	district = Node3D.new()
	district.name = "Southbank"
	world.add_child(district)
	traffic.bind(world)
	rig.bounds_min.x = minf(rig.bounds_min.x, -155)
	rig.bounds_max.y = 617
	rig.zoom_max = 245
	for id in [39,40,41,42]:
		var wall = world.get_node_or_null("City/Fences/Fence_brick_wall%d" % id)
		if wall: wall.queue_free()
	var skyline = world.get_node_or_null("City/Buildings/Skyline_Tower2")
	if skyline: skyline.hide()
	ticks = 0
	people.clear(world)
	streets()
	under.dig()
	circuit.place()
	for i in 48: paths(world, i, center(i))
	while paced and is_instance_valid(district) and !api.player(): await get_tree().process_frame
	if !is_instance_valid(district): return
	for i in 48:
		var p = center(i)
		await block(i, p)
		await pace()
		if !is_instance_valid(district): return
	await street.place()
	if !is_instance_valid(district): return
	for shop in SHOPS:
		venue(shop, center(shop[0]))
		await pace()
		if !is_instance_valid(district): return
	await under.place()
	if !is_instance_valid(district): return
	await bloom.place(district, center(20))
	if !is_instance_valid(district): return
	await cinders.place(district, center(16))
	if !is_instance_valid(district): return
	people.post(&"sb_racer",Vector3(9,0.1,291),PI/2)
	people.crowd(Vector3(10.5,0.1,295),4,1.5)
	people.crowd(STOP+Vector3(3,0,2),3,1.0)
	# On the building fronts either side of the gate, clear of its sign and the road.
	billboard("billboard_1",Vector3(124,6.4,214.12),0.0)
	billboard("billboard_2",Vector3(155.75,6.4,233),-PI/2)
	shuttle(HOME, STOP + Vector3(-2,0.15,0), "SOUTHBANK")
	shuttle(STOP, HOME + Vector3(-2,0.15,0), "OLD TOWN")
	towers.list_penthouse()
	pins.place()
	api.log_info("Southbank ready / 48 blocks / %d staff / built %s" % [people.posts.size(),"paced" if paced else "at once"], "southbank")

func pace():
	if paced: await get_tree().process_frame

# Runs in build order, so both co-op peers give every piece the same name.
func tick() -> int:
	ticks += 1
	return ticks

func material(key: String):
	if !mats.has(key):
		if key.begins_with("dt_"):
			mats[key] = load("res://resources/world/downtown/" + key + ".tres")
		elif key=="grass":
			var dice = RandomNumberGenerator.new()
			dice.seed = 7
			var img = Image.create(64,64,true,Image.FORMAT_RGB8)
			for x in 64:
				for y in 64:
					var tone = Color("4a5f38").lerp(Color("2f4326"),dice.randf())
					if dice.randf()<0.08: tone = Color("6d6a42")
					img.set_pixel(x,y,tone)
			img.generate_mipmaps()
			var lawn = StandardMaterial3D.new()
			lawn.albedo_texture = ImageTexture.create_from_image(img)
			lawn.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
			lawn.uv1_triplanar = true
			lawn.uv1_world_triplanar = true
			lawn.uv1_scale = Vector3.ONE*0.25
			mats[key] = lawn
		elif key.begins_with("kit_"):
			# The apartment kit's floors and walls, tiled by world position.
			var kit = load("res://assets/Furniture/ApartmentFurniturePSX/geometry/Materials/"+key.trim_prefix("kit_")+".tres").duplicate()
			kit.uv1_triplanar = true
			kit.uv1_world_triplanar = true
			kit.uv1_scale = Vector3.ONE*0.5
			mats[key] = kit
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
	mesh.position = at
	if solid:
		var hit = CollisionShape3D.new()
		hit.shape = BoxShape3D.new()
		hit.shape.size = size
		hit.position = at
		solids(at).add_child(hit)
	# Lawns and courts are thin and wide: they stay, or the map shows bare blocks.
	elif size.y>0.3 or minf(size.x,size.z)<6: mesh.visibility_range_end = 105
	district.add_child(mesh)
	return mesh

# One body per block holds all its boxes: the engine stops at 10240 bodies.
func solids(at: Vector3):
	var key = "Solid_%d_%d" % [roundi(at.x/48),roundi(at.z/48)]
	var body = district.get_node_or_null(key)
	if !body:
		body = StaticBody3D.new()
		body.name = key
		district.add_child(body)
	return body

func piece(key: String, at: Vector3, yaw := 0.0):
	var path = PIECES + key + ".tscn" if !key.begins_with("res://") else key
	if !scenes.has(path):
		scenes[path] = load(path)
	var n = scenes[path].instantiate()
	n.position = at
	n.rotation.y = yaw
	n.name = "%s_%d" % [path.get_file().get_basename(),tick()]
	# Loose trash bags and boxes send their position to co-op players, who may not
	# have built the room yet. The rooms are fine without them.
	if n is BuildingInterior:
		for loose in n.find_children("*","RigidBody3D",true,false):
			if loose is WorldProp: loose.free()
	district.add_child(n)
	return n

# A model from assets/models, solid unless told otherwise.
func prop(key, at, yaw := 0.0, parent = null, solid := true):
	var path = folder.path_join("assets/models/%s.glb" % key)
	if !scenes.has(path):
		scenes[path] = api.assets.scene(path) if FileAccess.file_exists(path) else null
	if scenes[path]==null: return null
	var n = scenes[path].instantiate()
	n.name = "%s_%d" % [key,tick()]
	n.position = at
	n.rotation.y = yaw
	(parent if parent else district).add_child(n)
	var size = AABB()
	for m in n.find_children("*","MeshInstance3D",true,false):
		m.visibility_range_end = 90
		size = size.merge(n.global_transform.affine_inverse()*m.global_transform*m.get_aabb())
	if solid:
		var body = StaticBody3D.new()
		var hit = CollisionShape3D.new()
		hit.shape = BoxShape3D.new()
		hit.shape.size = size.size
		body.position = size.get_center()
		body.add_child(hit)
		n.add_child(body)
	return n

func picture(key, at, size: Vector2, yaw := 0.0, parent = null):
	var path = folder.path_join("assets/textures/%s.png" % key)
	if !mats.has(path):
		mats[path] = null
		if FileAccess.file_exists(path):
			var mat = StandardMaterial3D.new()
			mat.albedo_texture = api.assets.texture(path,"","",true)
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			if not key.begins_with("mural") and not key.begins_with("poster"):
				mat.emission_enabled = true
				mat.emission_texture = mat.albedo_texture
				mat.emission_energy_multiplier = 0.45
			mats[path] = mat
	if mats[path]==null: return null
	var n = MeshInstance3D.new()
	n.mesh = QuadMesh.new()
	n.mesh.size = size
	n.material_override = mats[path]
	n.position = at
	n.rotation.y = yaw
	n.visibility_range_end = 120
	(parent if parent else district).add_child(n)
	return n

func billboard(key, at, yaw):
	box(at,Vector3(7.3,3.8,0.24),INK,false).rotation.y = yaw
	picture(key,at+Vector3.BACK.rotated(Vector3.UP,yaw)*0.14,Vector2(7,3.5),yaw)

func sign_at(at, words, color, pixels := 0.012, yaw := PI, parent = null):
	var label = Label3D.new()
	label.text = words
	label.position = at
	label.font_size = 64
	label.outline_size = 7
	label.modulate = Color(color)
	label.pixel_size = pixels
	label.rotation.y = yaw
	label.visibility_range_end = 115
	(parent if parent else district).add_child(label)
	return label

func interact(at, title, verb, callback, size := Vector3(1.5,1.6,1.3), parent = null):
	var area = Interactable.new()
	area.name = "Stop_%d" % tick()
	area.display_name = title
	area.verb = verb
	area.position = at
	area.punch_on_interact = false
	var shape = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	area.add_child(shape)
	area.interacted.connect(callback)
	(parent if parent else district).add_child(area)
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
	under.ground(Rect2(-153,216,308,400),-0.25,0.5,"dt_asphalt")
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
	under.ground(Rect2(-249,183.5,500,433),-1.55,2.0,"dt_pave",true)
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
	box(Vector3(1,0.05,615.6),Vector3(308,0.3,0.8),"dt_kerb") # low, for the view from the canal walk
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
				if col<6 and row<8: box(p+Vector3(offset,0,0),Vector3(3,0.015,0.13),"e4b968",false)
				if row<8: box(p+Vector3(0,0,offset),Vector3(0.13,0.015,3),"e4b968",false)
			if row%2==0 and col<6 and row<8:
				for step in range(-4,5):
					box(p+Vector3(6,0,step),Vector3(2.4,0.015,0.48),"dfdad0",false)

func tower(key, at, yaw := 0.0):
	piece("Uptown/Buildings/"+key.get_slice("_",0)+"/"+key,at,yaw)

func block(i, p):
	under.ground(Rect2(p.x-18.5,p.z-18.5,37,37),0,0.24,"dt_sidewalk")
	var kind = BLOCKS[i/6][i%6]
	var shop = SHOPS.any(func(row): return row[0]==i)
	for s in [-1,1]:
		piece("res://scenes/world/neighborhood/props/street_lamp.tscn",p+Vector3(17.9*s,0,12*s),PI if s>0 else 0.0)
		if i in [22,27] or (i>=42 and s<0 and kind not in ["p","g"]): continue # the pit, the tower, the canal walk's planters
		# On the kerb where a building reaches the corner, clear of the walkers.
		var deep = kind not in ["p","g"] and i not in [16,20]
		piece("ShopProps/UrbanTree",p+(Vector3(18.0*s,0,-18.0*s) if deep else Vector3(-14*s,0,15*s)))
		piece("Props/TrashBin",p+(Vector3(14*s,0,-18.0*s) if deep else Vector3(-12*s,0,15*s)))
	if i in [16,20]: return # cinders.gd and bloom.gd build these blocks
	if shop:
		if i in [5,12,21,29,42]: home("building_02",p+Vector3(10,0,6),PI)
		else: piece("Buildings/Building02",p+Vector3(10,0,6),PI)
		for s in [-1,1]:
			piece("ShopProps/UrbanTree",p+Vector3(s*13,0,-4))
		picture("mural_%d" % (1+i%4),p+Vector3(0,2.05,0.17),Vector2(8,4))
		people.crowd(p+Vector3(-13,0.1,-14.5),2,0.9)
		return
	match kind:
		"b":
			tower("BrickWalkup_navy" if i%2 else "BrickWalkup",p+Vector3(-7.4,0,13),0.0)
			home("midtown/buildings/midtown_apartments",p+Vector3(2.5,0,13),0.0)
			piece("res://scenes/world/neighborhood/corners/corner_smoke_spot.tscn",p+Vector3(-6,0,-9),PI)
			yard(p+Vector3(0,0,-9),i)
			people.crowd(p+Vector3(5,0.1,15.6),2,0.9)
		"w":
			home("midtown/buildings/midtown_walkup",p+Vector3(-10.5,0,14),0.0)
			yard(p+Vector3(0,0,-9),i)
			people.crowd(p+Vector3(-1,0.1,16.2),3,1.0)
		"d": tower("DeckBlock_dock" if i>30 else "DeckBlock",p+Vector3(0,0,12),0.0)
		"l":
			if i in [14,44]:
				var key = "Foundry" if i==14 else "FoundrySouth"
				await towers.raise(key,{"scene":"CastIronLoft/CastIronLoft_"+("green" if i==14 else "cream"),"at":p+Vector3(0,0,-12),"yaw":PI,
					"half":12.0,"front":0.0,"depth":24.0,"floors":4,"sign":"tower_foundry","stone":"kit_wallBrick","tint":Color(0.94,0.9,0.86),"pent":0})
				people.post(&"sb_super",p+Vector3(-7.4,0.15,-5),-PI/2)
				people.crowd(p+Vector3(3,0.12,-6.5),2,0.9)
				people.crowd(p+Vector3(8,0.1,-15),3,1.1)
			else:
				tower("CastIronLoft_green" if i%2 else "CastIronLoft_cream",p+Vector3(0,0,-12),PI)
				people.crowd(p+Vector3(4,0.1,-15),2,0.9)
		"t":
			await towers.raise("CanalHeights",{"scene":"DecoTower/DecoTower_120","at":p+Vector3(0,0,16),"yaw":0.0,
				"half":16.25,"front":-1.5,"depth":31.0,"floors":5,"sign":"tower_canal_heights","stone":"kit_wallMarble","tint":Color.WHITE,"pent":46.0,"pent_front":-2.5})
			people.post(&"sb_concierge",p+Vector3(7.4,0.15,7.5),PI/2)
			people.crowd(p+Vector3(-5,0.12,8),3,1.1)
			people.crowd(p+Vector3(14.6,0.1,17.5),2,0.5) # clear of the parked cars
		"p","g": park(i,p)
		"m","h":
			piece("Buildings/Building04",p+Vector3(-15,0,-1),0.0)
			home("building_04",p+Vector3(15,0,1),PI)
			yard(p+Vector3(9,0,-9),i)
		_:
			tower("StackedTenements_teal",p+Vector3(0,0,14))
			home("building_01",p+Vector3(5,0,-15),PI)
			people.crowd(p+Vector3(-9,0.1,-14),3,1.2)

# A furnished building from the game: stairs, flats, tenants and all.
func home(key, at, yaw):
	var path = "res://scenes/world/"+key+".tscn" if key.contains("/") else "res://scenes/world/buildings/"+key+".tscn"
	return piece(path,at,yaw)

const CORNERS := ["corner_card_table","corner_brick_lounge","corner_liquor_patio","corner_homeless_nook","corner_junk_yard"]
func corner(key, at, yaw := 0.0):
	var n = piece("res://scenes/world/neighborhood/corners/"+key+".tscn",at,yaw)
	# Its own people were saved in the scene; ours stream in with the players.
	for c in n.get_children():
		if c is Npc or c is NpcGroupPoint: c.free()
	if key=="corner_brick_lounge":
		# Made to stand against a building. Close the back so its art has a wall.
		for x in [-5,1]: piece("UrbanFences/Fence_brick_wall",at+Vector3(x,0,0.04).rotated(Vector3.UP,yaw),yaw)
		piece("UrbanFences/Fence_brick_wall_small",at+Vector3(-1,0,-0.06).rotated(Vector3.UP,yaw),yaw)
		n.get_node("Painting").position.y -= 0.2
		n.get_node("Clock").position.y -= 0.25
	elif key=="corner_junk_pile":
		# Its pallets lean on something too.
		for x in [-2.5,0.55]: piece("UrbanFences/Fence_plackard_closed",at+Vector3(x,0,-0.1).rotated(Vector3.UP,yaw),yaw)
	elif key=="corner_junk_yard":
		n.get_node("Bottle").position.y -= 0.17 # stood on air
	return n

func yard(p, i):
	var key = CORNERS[(i*7)%CORNERS.size()]
	# The corner scene is wide. Pull it two metres into the yard so its table
	# and pallets do not cut through the Building04 facade.
	corner(key,p+Vector3(-1,0,-2.5),0.0)
	if key=="corner_homeless_nook": people.post(&"homeless",p+Vector3(-3,0.1,2.2),PI)
	else: people.crowd(p+Vector3(-3,0.1,3),3,1.4)
	# The game's wooden notice board, with a poster on each side.
	var at = p+Vector3(5.2,0,-2.5)
	piece("Props/SignPostWood",at)
	picture("poster_%d" % (1+i%4),at+Vector3(0,2.2,0.07),Vector2(0.9,1.35))
	picture("poster_%d" % (1+(i+1)%4),at+Vector3(0,2.2,-0.07),Vector2(0.9,1.35),PI)

func park(i, p):
	if i==22:
		return # The Undertow pit owns this block's entire interior.
	box(p,Vector3(27,0.08,27),"grass" if i not in [18,32] else "dt_pave",false)
	for x in [-12,12]:
		for z in [-12,12]: piece("ShopProps/UrbanTree",p+Vector3(x,0,z))
	match i:
		7: # Block party
			prop("dj_booth",p+Vector3(0,0.05,8),PI)
			people.post(&"sb_dj",p+Vector3(0,0.1,9.4),0.0)
			box(p+Vector3(0,2.2,11.2),Vector3(10,4.4,0.35),"dt_kerb")
			picture("mural_3",p+Vector3(0,2.3,11),Vector2(8.4,4.1),PI)
			for s in [-1,1]:
				prop("picnic_table",p+Vector3(9*s,0.05,2),PI/2)
				people.crowd(p+Vector3(3.2*s,0.1,2.5),4,1.6)
				people.crowd(p+Vector3(6.6*s,0.1,-3.5),3,1.2)
			prop("food_cart",p+Vector3(-7,0.05,-9),PI)
			people.post(&"sb_cart",p+Vector3(-7,0.1,-7.9),0.0)
			people.crowd(p+Vector3(1,0.1,-6),4,1.0,7.0)
			for z in [-2,5]: # String lights
				for side in [-1,1]: box(p+Vector3(11*side,1.9,z),Vector3(0.14,3.8,0.14),INK)
				box(p+Vector3(0,3.72,z),Vector3(22,0.03,0.03),INK,false)
				for x in range(-10,11,2): box(p+Vector3(x,3.6,z),Vector3(0.16,0.2,0.16),"ffd27a" if x%4 else "ff6f61",false)
			radio(p+Vector3(1.9,0.05,8))
		18: # Ball court
			box(p+Vector3(0,0.05,0),Vector3(15,0.03,24),"7d4636",false)
			for z in [-11.9,0,11.9]: box(p+Vector3(0,0.075,z),Vector3(15,0.012,0.12),"efe7d2",false)
			for x in [-7.4,7.4]: box(p+Vector3(x,0.075,0),Vector3(0.12,0.012,24),"efe7d2",false)
			for s in [-1,1]:
				prop("basketball_hoop",p+Vector3(0,0.05,12.3*s),PI if s>0 else 0.0,null,false)
				prop("park_bench",p+Vector3(10*s,0.05,0),-PI/2*s)
				people.crowd(p+Vector3(9*s,0.1,5),3,1.1)
			people.crowd(p+Vector3(0,0.1,-3),5,1.0,6.0)
			box(p+Vector3(-13.2,2.2,0),Vector3(0.35,4.4,10),"dt_kerb")
			picture("mural_4",p+Vector3(-12.99,2.3,0),Vector2(8.4,4.1),PI/2)
			radio(p+Vector3(10,0.05,1.2))
		32: # Street market
			for s in [-1,1]:
				for z in [-7,0,7]: prop("market_stall",p+Vector3(8*s,0.05,z),-PI/2*s)
				people.crowd(p+Vector3(4.3*s,0.1,4),3,1.1)
				people.crowd(p+Vector3(4.6*s,0.1,-6),2,0.8)
				people.post(&"sb_fruit",p+Vector3(7.6*s,0.1,2.2),PI/2*s) # beside the stall, the awning hides anyone behind it
			prop("food_cart",p+Vector3(0,0.05,9),PI)
			people.post(&"sb_cart",p+Vector3(0,0.1,10.1),0.0)
			people.crowd(p,5,1.0,8.0)
		8: # Street bar
			corner("corner_street_bar",p+Vector3(0,0,-9))
			people.post(&"sb_bar",p+Vector3(0,0.1,-7),PI)
			corner("corner_card_table",p+Vector3(0,0,12),PI)
			people.crowd(p+Vector3(-3,0.1,0),4,1.5)
			people.crowd(p+Vector3(4,0.1,0),3,1.2)
			people.crowd(p+Vector3(0,0.1,7),3,1.6)
		22: # Camp under the trees
			corner("corner_homeless_camp",p+Vector3(-5,0,-9))
			corner("corner_junk_pile",p+Vector3(4,0,11),PI)
			people.post(&"homeless",p+Vector3(-5,0.1,-3.4),PI)
			people.post(&"homeless",p+Vector3(-1.5,0.1,-4),PI-0.5)
			people.crowd(p+Vector3(5,0.1,2),3,1.3)
		_: # Fountain park
			box(p+Vector3(0,0.18,0),Vector3(8.4,0.36,8),"348593")
			for s in [-1,1]:
				box(p+Vector3(4.4*s,0.35,0),Vector3(0.5,0.7,8.8),"dt_kerb")
				box(p+Vector3(0,0.35,4.2*s),Vector3(8.8,0.7,0.5),"dt_kerb")
				prop("park_bench",p+Vector3(8.5*s,0.05,0),-PI/2*s)
				prop("picnic_table",p+Vector3(9*s,0.05,8*s))
				people.crowd(p+Vector3(6.8*s,0.1,-5),3,1.2)
			people.crowd(p+Vector3(0,0.1,8),4,1.0,7.0)

func radio(at):
	var n = piece("res://scenes/props/shop_radio.tscn",at)
	return n

func paths(world, i, p):
	var path = NpcPath.new()
	path.name = "SouthWalk%d" % i
	path.curve = Curve3D.new()
	path.npc_count = 3
	path.activate_range = 55
	path.cull_range = 45
	if i in [10,16] and GangCatalog.has_gang(CREW):
		path.gang_faction = CREW
		path.mafia_chance = 0.5
		path.archetype = &"mafia"
	for v in [Vector3(-17,0,-17),Vector3(17,0,-17),Vector3(17,0,17),Vector3(-17,0,17),Vector3(-17,0,-17)]:
		path.curve.add_point(p+v+Vector3.UP*0.08)
	world.get_node("NpcRoutes/Walks").add_child(path)
	traffic.place(world, i, p)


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
			sign_at(q+Vector3(s*8.4,5.3,-6.8),"*",
				"dbb0ff",0.028)
	else:
		for s in [-1,1]:
			piece("ShopProps/CafeTable",q+Vector3(s*5,0,-8.4))
	box(q+Vector3(0,2,6),Vector3(17,4,0.3),"dt_kerb")
	# Finished inside: a floor, papered or tiled walls and a ceiling.
	var look = {"soda_can":["floorWood","wallWood"],"bloom":["floorWood","wallWallpaper2"],"depot":["floorStone","wallBrick"],"dispatch":["floorStone","wallBrick"],"print":["floorStone","wallBrick"]}.get(stock,["floorTiles","wallTiles"])
	box(q+Vector3(0,0.03,0),Vector3(16.4,0.06,11.8),"kit_"+look[0],false)
	box(q+Vector3(0,2,5.82),Vector3(16.4,4,0.04),"kit_"+look[1],false)
	for s in [-1,1]: box(q+Vector3(8.18*s,2,0),Vector3(0.04,4,11.8),"kit_"+look[1],false)
	box(q+Vector3(0,3.985,0),Vector3(16.4,0.03,11.8),"kit_ceilingPlaster",false)
	box(q+Vector3(0,3.75,-6.25),Vector3(17,1.35,0.42),accent)
	if shop[0] not in [1,29,31]:
		box(q+Vector3(0,3.05,-6.8),Vector3(17,0.16,1.65),INK)
	if !picture("sign_"+title.to_lower().replace(" ","_"),q+Vector3(0,3.77,-6.49),Vector2(13.4,1.26),PI):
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
	# Someone behind the counter, customers in front of it.
	var staff = STAFF[title]
	people.post(staff[0],q+Vector3(0,0.12,4.0),0.0)
	if !picture("menu_"+title.to_lower().replace(" ","_"),q+Vector3(0,2.75,5.78),Vector2(3.6,1.8),PI):
		sign_at(q+Vector3(0,2.6,5.76),staff[1],"fff3bf",0.007)
	if staff[2]!="": prop(staff[2],q+Vector3(-4.2 if staff[2]!="espresso_bar" else 1.0,0.0 if staff[2]!="espresso_bar" else 1.17,4.9 if staff[2]!="espresso_bar" else 2.5),PI)
	if stock=="soda_can":
		for x in [-7.6,-6.7]: prop("arcade_cabinet",q+Vector3(x,0,-4.6+(x+7.6)*0.1),0.0)
	people.crowd(q+Vector3(2.4,0.12,-1.2),2,0.8)
	if !freight: people.crowd(q+Vector3(-2.4,0.12,-2.6),2,0.8)
	else: people.crowd(q+Vector3(-2.6,0.12,-2.6),2,0.8,0.0,stock=="dispatch")

const STAFF := {
	"LAST STOP":[&"sb_cafe","COFFEE","espresso_bar"], "FAT SLICE":[&"sb_pizza","PIZZA","pizza_oven"],
	"RED LINE":[&"sb_dispatch","01  /  PICK UP  >  THE PRESS",""], "BLUE HOUR":[&"sb_bar","BAR",""],
	"NIGHT OWL":[&"sb_florist","FLOWERS  /  CASH",""], "STACKS":[&"sb_burger","BURGERS","grill"],
	"SUGAR RUSH":[&"sb_donut","DOUGHNUTS","display_case"], "THE PRESS":[&"sb_press","02  /  STAMP  >  WEST FREIGHT","printing_press"],
	"WEST FREIGHT":[&"sb_freight","03  /  RETURN TO CINDERS COURT",""], "PIER NINE":[&"sb_pier","COLD CATCH","fish_counter"],
}

func buy(player, id, price) -> bool:
	if !api.autoload("GameState").try_spend(price,player): return false
	WorldRuntime.give_or_drop(player,id,1)
	return true
