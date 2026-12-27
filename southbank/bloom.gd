extends Node

const BLOOM := &"sb_night_bloom"
const TICKET := &"sb_bloom_claim"
const CREW := &"southbank_cinders"
const GROW_SECONDS := 90.0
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
	city.box(p,Vector3(20,0.1,20),"344838",false)
	for s in [-1,1]:
		city.box(p+Vector3(s*9.9,0.55,0),Vector3(0.22,1.1,20),"765234")
		city.box(p+Vector3(s*6,0.55,-9.9),Vector3(8,1.1,0.22),"765234")
		city.box(p+Vector3(s*5,0.23,0),Vector3(5.5,0.46,13),"583928")
		for x in [3.5,5,6.5]:
			for z in range(-5,6,2):
				var at = p+Vector3(x*s,0.45,z)
				city.box(at+Vector3.UP*0.35,Vector3(0.13,0.7,0.13),"427531",false)
				for v in [-1,1]:
					var leaf = city.box(at+Vector3(0.19*v,0.46,0),Vector3(0.55,0.12,0.33),"599551",false)
					leaf.rotation.z = v*0.55
				var flower = city.box(at+Vector3.UP*0.8,Vector3(0.37,0.36,0.37),"c06ce4",false)
				flower.rotation.y = x+z
				flowers.append(flower)
	city.box(p+Vector3(0,1.7,8),Vector3(10,3.4,0.3),"292132")
	board = city.sign_at(p+Vector3(0,2.35,7.8),"NIGHT BLOOM  /  $120 PER PLOT\nTEND AT 45s OR WAIT 90s   >   NIGHT OWL","e6b5ff",0.007)
	city.piece("ShopProps/PrepTable",p+Vector3(0,0,6))
	city.interact(p+Vector3(0,1.25,5.55),"Night Bloom","Plant $120 / tend / harvest",work)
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
