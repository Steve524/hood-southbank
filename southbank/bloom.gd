extends Node

const BLOOM := &"sb_night_bloom"
const TICKET := &"sb_bloom_claim"
const CREW := &"southbank_cinders"
const GROW_SECONDS := 90.0
const PICKET := "UrbanFences/Fence_white_picket_fence_closed_left"
const BUSH := "res://assets/ProduceProducts/Canabis/Canabis_Stage03.glb"
var cash
var gangs
var remaining := {}
var flowers := []
var board: Label3D
var elapsed := 0.0
var previous_stage := -1

func setup(hood, mod):
	cash = hood.autoload("GameState")
	gangs = hood.autoload("Gangs")
	hood.items.create(TICKET,{"display_name":"Night Bloom claim",
		"tint":Color("bc83f6"),"icon_shape":ItemData.IconShape.BAR,"mesh_size":Vector3(0.18,0.02,0.13),
		"description":"Your paid plot at the Southbank garden. Return to tend or harvest.",
		"max_stack":1,"buy_price":0},mod.id)
	hood.items.create(BLOOM,{"display_name":"Night Bloom",
		"tint":Color("ad55d7"),"icon_shape":ItemData.IconShape.SPARK,"mesh_kind":ItemData.MeshKind.WEDGE,
		"description":"Fictional violet contraband. Sell it to Night Owl in Southbank.",
		"illegal":true,"buy_price":0},mod.id)

func place(world, p):
	remaining.clear()
	flowers.clear()
	previous_stage = -1
	var city = get_parent()
	city.box(p,Vector3(20,0.1,20),"grass",false)
	for z in range(-9,5,2): city.box(p+Vector3(0,0.06,z),Vector3(2.6,0.04,1.6),"dt_pave",false)
	var bud = SphereMesh.new()
	bud.radius = 0.11
	bud.height = 0.3
	bud.radial_segments = 6
	bud.rings = 3
	for s in [-1,1]:
		for j in 9: city.piece(PICKET,p+Vector3(s*9.9,0,-8.89+j*2.22),PI/2)
		for j in 3: city.piece(PICKET,p+Vector3(s*(4.44+j*2.22),0,-9.9))
		city.box(p+Vector3(s*3.3,2,-9.9),Vector3(0.26,4,0.26),"765234")
		city.box(p+Vector3(s*5,0.23,0),Vector3(5.5,0.46,13),"kit_floorWood")
		city.box(p+Vector3(s*5,0.46,0),Vector3(5.2,0.05,12.7),"2e2119",false)
		city.prop("park_bench",p+Vector3(s*5.6,0.05,-8.4))
		city.piece("res://scenes/props/plant_3.tscn",p+Vector3(s*8.8,0.05,-8.7))
		city.piece("res://scenes/props/plant_2.tscn",p+Vector3(s*2.7,0.05,-8.7))
		for x in [3.5,5,6.5]:
			for z in range(-5,6,2):
				var at = p+Vector3(x*s,0.45,z)
				var bush = city.piece(BUSH,at,x*s+z)
				bush.scale = Vector3.ONE*0.6
				var flower = city.box(at+Vector3.UP*1.05,Vector3.ONE,"c06ce4",false)
				flower.mesh = bud
				flower.rotation.y = x*s+z
				for v in 3:
					var small = MeshInstance3D.new()
					small.mesh = bud
					small.material_override = flower.material_override
					small.position = Vector3(0.22,-0.22-0.1*v,0).rotated(Vector3.UP,v*TAU/3)
					small.scale = Vector3.ONE*0.75
					flower.add_child(small)
				flowers.append(flower)
	# The name over the way in, the prices behind the bench.
	city.box(p+Vector3(0,3.6,-9.9),Vector3(6.9,1.1,0.2),"292132")
	for s in [-1,1]: city.sign_at(p+Vector3(0,3.6,-9.9+s*0.12),"NIGHT BLOOM","e6b5ff",0.013,PI if s<0 else 0.0)
	city.box(p+Vector3(0,2.4,8),Vector3(10,4.8,0.3),"292132")
	board = city.sign_at(p+Vector3(0,4.1,7.83),"$120 A PLOT","ffe2a8",0.016)
	city.sign_at(p+Vector3(0,3.15,7.83),"TEND AT 45s  /  WAIT 90s","e6b5ff",0.01)
	city.sign_at(p+Vector3(0,2.4,7.83),"SELL TO NIGHT OWL","e6b5ff",0.01)
	city.piece("ShopProps/PrepTable",p+Vector3(0,0,6))
	city.piece("ShopProps/UrbanTree",p+Vector3(-8.3,0,8.6))
	city.piece("res://assets/ProduceProducts/Canabis/Canabis_Soil.glb",p+Vector3(-3.6,0.45,7.4),PI/2)
	city.piece("res://assets/ProduceProducts/Canabis/Canabis_JerryCan_Water.glb",p+Vector3(-2.7,0.47,7.3),PI/2)
	city.home("building_01",p+Vector3(5,0,10.2),PI)
	city.people.post(&"sb_garden",p+Vector3(0,0.1,7.1),0.0)
	city.people.crowd(p+Vector3(0,0.1,-7),3,1.2)
	update_flowers()

func _process(delta):
	if !is_instance_valid(board): return
	elapsed += delta
	if elapsed<1.0: return
	for id in remaining:
		remaining[id] = maxf(0,remaining[id]-elapsed)
	elapsed = 0.0
	update_flowers()

func update_flowers():
	var stage = 0.0
	for t in remaining.values(): stage = maxf(stage,1.0-t/GROW_SECONDS)
	var count = roundi(stage*flowers.size())
	if count == previous_stage: return
	previous_stage = count
	for j in flowers.size(): flowers[j].visible = j<count

func tell(player,line):
	player._toast_owner(line,UIManager.ToastKind.INFO)

func work(player):
	var id = player.get_instance_id()
	if !player.inventory.count_of(TICKET):
		if !cash.try_spend(120,player):
			tell(player,"A Night Bloom plot costs $120 cash.")
			return
		WorldRuntime.give_or_drop(player,TICKET,1)
		remaining[id] = GROW_SECONDS
		tell(player,"Planted. Tend after 45 seconds to finish early.")
		return
	# A saved claim keeps the purchase on a reload. Growth resumes at planting.
	var t = remaining.get(id,GROW_SECONDS)
	remaining[id] = t
	if t>45:
		tell(player,"Still growing. Tend in %ds." % ceili(t-45))
	elif t>0:
		remaining[id] = 0
		update_flowers()
		tell(player,"Bloom ready. Use the bench again to harvest.")
	elif player.inventory.remove(TICKET,1):
		remaining.erase(id)
		WorldRuntime.give_or_drop(player,BLOOM,1)
		tell(player,"Night Bloom packed. Find Night Owl on your phone.")

func sell(player):
	if !player.inventory.remove(BLOOM,1):
		tell(player,"Bring Night Bloom from the garden.")
		return
	var price = 260 if gangs.respect(CREW)>=500 else 210
	cash.add_money(price,player)
	tell(player,"Night Owl paid $%d for Night Bloom." % price)
