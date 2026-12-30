extends Node

# Night Bloom: a greenhouse with a potting shed, on block 20. North (-z) is the front.
const BLOOM := &"sb_night_bloom"
const TICKET := &"sb_bloom_claim"
const CREW := &"southbank_cinders"
const GROW_SECONDS := 90.0
const PICKET := "UrbanFences/Fence_white_picket_fence_closed_left"
const HERBS := "res://assets/ProduceProducts/Canabis/"
const IRON := "1f2a2a"
# The glass house: x and z edges from the block's centre, eaves and ridge height.
const X0 := -7.0
const X1 := 5.0
const Z0 := -5.0
const Z1 := 6.0
const EAVES := 3.4
const RIDGE := 5.8
const MID := -1.0
var cash
var gangs
var city
var p: Vector3
var remaining := {}
var flowers := []
var rooms := []   # clear air inside, see air.gd
var board
var strips: StandardMaterial3D
var lamps := []
var crown: ArrayMesh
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

func place(_world, center):
	city = get_parent()
	p = center
	remaining.clear()
	flowers.clear()
	lamps.clear()
	previous_stage = -1
	rooms = [AABB(p+Vector3(X0,-0.1,Z0),Vector3(X1-X0,RIDGE,Z1-Z0)),AABB(p+Vector3(X1,-0.1,-1),Vector3(3.6,3.3,6.2))]
	paint()
	garden()
	await city.pace()
	if !is_instance_valid(city.district): return
	glasshouse()
	shed()
	await city.pace()
	if !is_instance_valid(city.district): return
	beds()
	city.people.post(&"sb_garden",p+Vector3(MID,0.15,4.9),0.0)
	city.people.crowd(p+Vector3(MID,0.1,-9.4),2,0.9)
	city.people.crowd(p+Vector3(-9.8,0.1,-1),2,0.9)
	update_flowers()
	dusk()

func paint():
	if city.mats.has("nb_glass"): return
	for row in [["nb_brick","kit_wallBrick","a08074"],["nb_wood","kit_floorWood","9a7a62"],["nb_soil","kit_floorStone","3a2a22"]]:
		var mat = city.material(row[1]).duplicate()
		mat.albedo_color = Color(row[2])
		city.mats[row[0]] = mat
	var glass = StandardMaterial3D.new()
	glass.albedo_color = Color(0.72,0.66,0.92,0.17)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.roughness = 0.15
	glass.emission_enabled = true
	glass.emission = Color("8a45d8")
	city.mats["nb_glass"] = glass
	strips = StandardMaterial3D.new()
	strips.albedo_color = Color("d9b0ff")
	strips.emission_enabled = true
	strips.emission = Color("b25cff")
	city.mats["nb_strip"] = strips
	var petal = StandardMaterial3D.new()
	petal.vertex_color_use_as_albedo = true
	petal.cull_mode = BaseMaterial3D.CULL_DISABLED
	petal.emission_enabled = true
	petal.emission = Color("6a22b8")
	petal.emission_energy_multiplier = 0.55
	crown = blossoms(petal)

func box(x, y, z, w, h, d, look, solid := false):
	return city.box(p+Vector3(x,y,z),Vector3(w,h,d),look,solid)

func still(key, x, z, yaw := 0.0, up := 0.0, grow := 1.0):
	var n = city.street.still(key,p+Vector3(x,up,z),yaw,Vector3.ONE*grow,90)
	n.position.y -= n.get_aabb().position.y*grow
	return n

func lamp(x, y, z, tone, energy, reach, day := 0.0):
	var n = OmniLight3D.new()
	n.position = p+Vector3(x,y,z)
	n.light_color = Color(tone)
	n.omni_range = reach
	n.light_specular = 0.2
	n.distance_fade_enabled = true
	n.distance_fade_begin = 50
	n.distance_fade_length = 12
	city.district.add_child(n)
	lamps.append([n,energy,day])

# ---------------------------------------------------------------- outside

func garden():
	box(-2.6,0,-2.5,22,0.08,22.2,"grass")
	box(MID,0.05,-9.6,2.4,0.05,9.0,"dt_pave")
	box(4.4,0.045,-3.2,8.4,0.05,1.8,"dt_pave") # to the east gate and the Undertow
	for row in [[0,-13.4,-13.2,-2.2],[0,-13.4,0.2,8.4],[1,-13.4,-13.4,8.4],[0,8.5,-13.4,8.2],[1,8.5,-13.4,-4.2]]:
		var n = roundi((row[3]-row[2])/2.22)
		var each = (row[3]-row[2])/n
		for i in n:
			var along = row[2]+(i+0.5)*each
			city.street.still(PICKET,p+(Vector3(along,0,row[1]) if row[0]==0 else Vector3(row[1],0,along)),0.0 if row[0]==0 else PI/2,Vector3(each/2.22,1,1))
		var mid = (row[2]+row[3])/2
		city.street.block(p+(Vector3(mid,0.6,row[1]) if row[0]==0 else Vector3(row[1],0.6,mid)),Vector3(row[3]-row[2],1.2,0.12),0.0 if row[0]==0 else PI/2)
	# The gate arch, with a lantern under it.
	for s in [-1,1]: box(MID+s*1.3,1.35,-13.4,0.16,2.7,0.16,IRON,true)
	box(MID,2.72,-13.4,2.9,0.14,0.2,IRON)
	box(MID,2.5,-13.4,0.3,0.34,0.3,"nb_strip")
	lamp(MID,2.1,-13.4,"b98cff",1.8,6)
	# Flower beds along the path. These always bloom.
	for s in [-1,1]:
		box(MID+s*2.3,0.14,-9.6,1.5,0.28,6.6,"nb_wood",true)
		box(MID+s*2.3,0.29,-9.6,1.3,0.04,6.4,"nb_soil")
		for i in 5: plant(MID+s*2.3,0.3,-12.2+i*1.3,0.62,i+s*7,true)
		still("park_bench",MID+s*5.2,-9.4,-s*PI/2)
		city.street.block(p+Vector3(MID+s*5.2,0.45,-9.4),Vector3(0.6,0.9,1.8),0.0)
		box(MID+s*5.2,1.2,-6.9,0.1,2.4,0.1,IRON,true)
		box(MID+s*5.2,2.5,-6.9,0.26,0.34,0.26,"nb_strip")
		lamp(MID+s*5.2,2.1,-6.9,"b98cff",1.3,5.5)
	for row in [[-11.4,-11.2],[-11.2,5.8],[6.6,-11.4]]: city.piece("ShopProps/UrbanTree",p+Vector3(row[0],0,row[1]))
	for row in [["plant_2",-10.8,1.6],["plant_3",-8.4,-4.4],["plant_3",-8.4,5.2],["plant_2",6.4,-6.4]]: still("res://scenes/props/%s.tscn" % row[0],row[1],row[2],row[1])
	still("res://assets/Buildings/Physics_Props/prop_barrel.tscn",7.8,-1.8)
	still(HERBS+"Canabis_JerryCan_Water.glb",7.0,-1.7,0.4)

# ---------------------------------------------------------------- the glass house

func glasshouse():
	var long = Z1-Z0
	var midz = (Z0+Z1)/2
	box(MID,0.03,midz,X1-X0,0.1,long,"kit_floorStone",true)
	# Brick to the knee, glass to the eaves. The doorway is 2.4 m of open floor.
	for row in [[-4.6,Z0,4.8,0.3],[2.6,Z0,4.8,0.3],[X0,midz,0.3,long],[X1,-1.75,0.3,6.5],[X1,5.25,0.3,1.5]]:
		box(row[0],0.45,row[1],row[2],0.8,row[3],"nb_brick",true)
		box(row[0],0.89,row[1],row[2]+0.1,0.08,row[3]+0.12,"dt_kerb")
		box(row[0],2.15,row[1],row[2] if row[2]>1 else 0.05,2.44,row[3] if row[3]>1 else 0.05,"nb_glass",true)
	box(MID,EAVES/2,Z1,X1-X0+0.3,EAVES,0.3,"nb_brick",true)
	var posts = []
	for x in [X0,-4.6,-2.2,0.2,2.6,X1]: posts.append([x,Z0])
	for z in [-2.8,-0.6,1.6,3.8]: posts.append([X0,z])
	for z in [-2.8,-0.6]: posts.append([X1,z])
	for at in posts: box(at[0],EAVES/2+0.1,at[1],0.14,EAVES-0.2,0.14,IRON)
	for x in [X0,X1]: box(x,EAVES,midz,0.24,0.18,long+0.3,IRON)
	for z in [Z0,Z1]: box(MID,EAVES+0.01,z,X1-X0+0.2,0.16,0.2,IRON)
	for y in [2.2]:
		for x in [X0]: box(x,y,midz,0.09,0.06,long,IRON)
		for x in [-4.6,2.6]: box(x,y,Z0,4.7,0.06,0.09,IRON)
	box(MID,2.66,Z0,2.4,0.1,0.16,IRON)
	box(MID,3.02,Z0,2.3,0.64,0.05,"nb_glass")
	# Two glass doors, hinged on the doorway's posts and standing open along the path.
	for s in [-1,1]:
		var hinge = Vector3(MID+s*1.2,0,Z0-0.09)
		var out = Vector3(s*0.17,0,-0.985)
		var yaw = atan2(-out.z,out.x)
		var part = func(along, y, wide, high, thick, look): box(hinge.x+out.x*along,y,hinge.z+out.z*along,wide,high,thick,look).rotation.y = yaw
		part.call(0.58,1.35,1.0,2.36,0.03,"nb_glass")
		for along in [0.05,1.11]: part.call(along,1.35,0.1,2.5,0.08,IRON)
		for y in [0.17,1.05,2.55]: part.call(0.58,y,0.96,0.14 if y<1 else 0.09,0.07,IRON)
		part.call(1.0,1.3,0.05,0.34,0.16,"c8a55a")
		for y in [0.45,2.25]: box(hinge.x,y,hinge.z+0.03,0.1,0.16,0.1,"c8a55a")
		city.street.block(p+hinge+out*0.58+Vector3.UP*1.35,Vector3(1.16,2.5,0.08),yaw)
	# The roof: glass, rafters on the slope, a ridge with a finial at each end.
	var half = (X1-X0)/2
	var tilt = atan2(RIDGE-EAVES,half)
	var slope = Vector2(half,RIDGE-EAVES).length()
	for s in [-1,1]:
		var pane = box(MID+s*half/2,(EAVES+RIDGE)/2+0.1,midz,slope+0.3,0.05,long+0.5,"nb_glass")
		pane.rotation.z = -s*tilt
		for i in 6: box(MID+s*half/2,(EAVES+RIDGE)/2+0.04,Z0+i*long/5,slope,0.12,0.1,IRON).rotation.z = -s*tilt
		box(MID+s*half/2,(EAVES+RIDGE)/2+0.14,midz,0.08,0.06,long+0.5,IRON).rotation.z = -s*tilt
	box(MID,RIDGE+0.14,midz,0.22,0.18,long+0.6,IRON)
	for z in [Z0-0.2,Z1+0.2]:
		box(MID,RIDGE+0.5,z,0.09,0.7,0.09,IRON)
		box(MID,RIDGE+0.9,z,0.2,0.2,0.2,"nb_strip").rotation = Vector3(PI/4,0,PI/4)
	for z in [Z0,Z1]:
		var st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v in [Vector3(-half,0,0),Vector3(0,RIDGE-EAVES,0),Vector3(half,0,0)]:
			st.set_normal(Vector3.BACK)
			st.add_vertex(v)
		var gable = MeshInstance3D.new()
		gable.mesh = st.commit()
		gable.material_override = city.material("nb_glass")
		gable.position = p+Vector3(MID,EAVES+0.05,z)
		city.district.add_child(gable)
		box(MID,(EAVES+RIDGE)/2,z,0.1,RIDGE-EAVES,0.1,IRON)
	box(MID,3.95,Z0-0.16,4.9,1.24,0.14,IRON)
	city.picture("sign_night_bloom",p+Vector3(MID,3.95,Z0-0.25),Vector2(4.7,1.17),PI)
	box(MID,2.8,Z0-0.24,0.5,0.12,0.2,"lit")
	lamp(MID,2.5,Z0-0.9,"ffbd76",2.0,6,0.5)
	# Grow lights over the beds, on wires from the rafters.
	for x in [-6.1,-3.0,1.0,4.1]:
		var end = 1.0 if x>4 else 2.0
		var mid = (-4.2+end)/2
		box(x,2.86,mid,0.34,0.1,end+4.2,IRON)
		box(x,2.79,mid,0.16,0.05,end+4.0,"nb_strip")
		for z in [-3.6,end-0.6]: box(x,3.3,z,0.02,0.8,0.02,IRON)
	for x in [-4.5,2.5]:
		for z in [-3.0,1.0]: lamp(x,2.4,z,"b06cff",2.1,6.0,0.7)
	lamp(MID,2.9,3.6,"ffd2a0",1.7,5.5,0.9)

func shed():
	# Brick, with a tin roof and a chimney. Opens off the glass house.
	box(6.8,0.03,2.1,3.6,0.1,6.2,"nb_wood",true)
	box(6.8,1.6,5.2,3.6,3.2,0.3,"nb_brick",true)
	box(6.8,1.6,-1.0,3.6,3.2,0.3,"nb_brick",true)
	box(8.6,1.6,2.1,0.3,3.2,6.5,"nb_brick",true)
	box(X1,2.95,3.0,0.3,0.7,3.1,"nb_brick",true)
	for z in [1.45,4.55]: box(X1,1.4,z,0.36,2.8,0.2,"nb_wood")
	box(6.9,3.3,2.1,4.0,0.16,7.0,"kit_capRoofMetal",true)
	box(7.8,4.0,4.2,0.7,1.4,0.7,"nb_brick",true)
	box(7.8,4.74,4.2,0.86,0.12,0.86,"dt_kerb")
	# A door that stays shut, and a lit window beside it.
	box(6.1,1.15,-1.17,1.1,2.2,0.08,"nb_wood")
	for s in [-1,1]: box(6.1+s*0.6,1.2,-1.18,0.1,2.4,0.12,IRON)
	box(6.1,2.36,-1.18,1.3,0.1,0.12,IRON)
	box(7.7,1.7,-1.17,1.0,1.0,0.06,"lit")
	for row in [[7.7,1.7,1.1,0.06],[7.7,1.7,0.06,1.1],[7.7,2.24,1.2,0.1],[7.7,1.16,1.2,0.1]]: box(row[0],row[1],-1.2,row[2],row[3],0.08,IRON)
	# Shelves of jars, sacks, the drying rack.
	for y in [0.9,1.5,2.1]:
		box(8.25,y,2.4,0.4,0.05,3.6,"nb_wood")
		for i in 6: if (i+int(y*10))%4: still(HERBS+"Canabis_Jar_Full.glb",8.25,0.9+i*0.6,i,y+0.03)
	still(HERBS+"DryRack.glb",6.6,4.4,PI)
	for i in 3: still(HERBS+"Canabis_Soil.glb",6.0+i*0.65,-0.45,i*0.7,0.08)
	still("res://assets/Furniture/ApartmentFurniturePSX/props/bucket.glb",7.7,-0.4,0.0,0.08)
	box(6.8,3.16,2.2,0.7,0.08,0.24,"lit")
	lamp(6.8,2.6,2.2,"ffc98a",1.6,5,1.0)

func beds():
	var pick = 0
	for x in [-6.1,-3.0,1.0,4.1]:
		var end = 1.0 if x>4 else 2.0
		var mid = (-4.2+end)/2
		box(x,0.35,mid,1.5,0.55,end+4.2,"nb_wood",true)
		box(x,0.64,mid,1.32,0.06,end+4.0,"nb_soil")
		for s in [-1,1]: box(x+s*0.73,0.66,mid,0.08,0.1,end+4.24,IRON)
		city.under.pipe(p+Vector3(x,0.76,-4.0),p+Vector3(x,0.76,end-0.2),0.035,"4e7d79")
		var z = -3.7
		while z<end-0.3:
			for s in [-1,1]: plant(x+s*0.34,0.66,z+0.2*s,0.5+0.07*(pick%3),pick,false)
			pick += 1
			z += 0.95
	# The potting bench. Moss stands behind it, prices on the wall behind them.
	still("ShopProps/PrepTable",MID,3.7,PI,0.08)
	city.street.block(p+Vector3(MID,0.55,3.7),Vector3(2.2,1.0,0.8),0.0)
	var top = 0.08+city.street.baked("ShopProps/PrepTable").get_aabb().size.y
	still(HERBS+"Canabis_Jar_Full.glb",MID-0.7,3.7,0.0,top)
	still(HERBS+"Canabis_Pot_Soil.glb",MID+0.7,3.7,0.0,top,0.6)
	box(MID,2.56,Z1-0.18,3.1,1.62,0.1,IRON)
	board = city.picture("poster_bloom_price",p+Vector3(MID,2.56,Z1-0.24),Vector2(2.98,1.49),PI)
	for s in [-1,1]:
		box(MID+s*4.2,1.1,5.6,2.6,0.06,0.45,"nb_wood")
		for i in 4: still(HERBS+("Canabis_Pot_Soil.glb" if (i+s)%2 else "Canabis_Jar_Full.glb"),MID+s*4.2-0.9+i*0.6,5.6,i,1.13,0.7 if (i+s)%2 else 1.0)
		still(HERBS+"Canabis_Soil.glb",MID+s*3.6,5.3,s,0.08)
	# Hanging baskets down the middle.
	for z in [-3.4,-0.8,1.8]:
		box(MID,4.3,z,0.02,2.0,0.02,IRON)
		still(HERBS+"Canabis_Pot_Soil.glb",MID,z,0.0,3.0,0.7)
		blossom(MID,3.25,z,0.5,z)

# Leaves that are always there, and blossoms that come with time.
func plant(x, y, z, grow, turn, always):
	still(HERBS+"Canabis_Stage0%d.glb" % (3+int(absf(turn))%2),x,z,turn*1.7,y,grow)
	var n = blossom(x,y+0.35,z,grow*1.25,turn*1.1)
	if !always: flowers.append(n)

func blossom(x, y, z, grow, turn):
	var n = MeshInstance3D.new()
	n.mesh = crown
	n.position = p+Vector3(x,y,z)
	n.rotation.y = turn
	n.scale = Vector3.ONE*grow
	n.visibility_range_end = 80
	city.district.add_child(n)
	return n

# Five violet heads on bent stems, as one mesh: three rings of petals round a pale heart.
func blossoms(look) -> ArrayMesh:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri = func(a,b,c,ca,cb,cc):
		var up = (b-a).cross(c-a).normalized()
		for v in [[a,ca],[b,cb],[c,cc]]:
			st.set_color(v[1])
			st.set_normal(up if up.y>0 else -up)
			st.add_vertex(v[0])
	var stem = Color("3f6b3a")
	for head in [[0.0,0.0,1.05,1.0],[0.34,0.6,0.8,0.8],[0.32,2.7,0.86,0.85],[0.38,4.0,0.62,0.7],[0.3,5.3,0.74,0.75]]:
		var at = Vector3(cos(head[1])*head[0],head[2],sin(head[1])*head[0])
		var side = Vector3(-sin(head[1]),0,cos(head[1]))*0.014
		var bend = Vector3(at.x*0.4,at.y*0.55,at.z*0.4)
		for part in [[Vector3.ZERO,bend],[bend,at]]:
			tri.call(part[0]-side,part[0]+side,part[1]+side,stem,stem,stem)
			tri.call(part[0]-side,part[1]+side,part[1]-side,stem,stem,stem)
		var tip = Basis(Vector3(-at.z,0,at.x).normalized() if head[0]>0 else Vector3.RIGHT,-0.5 if head[0]>0 else 0.0)
		for ring in 3:
			var reach = [0.25,0.19,0.12][ring]*head[3]
			var lift = [0.02,0.09,0.13][ring]*head[3]
			var dark = [Color("5a1fa0"),Color("8a3fe0"),Color("c58bff")][ring]
			var pale = [Color("a45cf0"),Color("d09aff"),Color("fff0ff")][ring]
			for i in 6:
				var a = i*TAU/6+ring*0.5
				var out = Vector3(cos(a),0,sin(a))
				var wide = Vector3(-sin(a),0,cos(a))*reach*0.42
				var base = at+tip*(Vector3.UP*lift*0.4)
				var belly = at+tip*(out*reach*0.6+Vector3.UP*lift)
				var end = at+tip*(out*reach+Vector3.UP*lift*0.6)
				tri.call(base,belly+tip*wide,belly-tip*wide,dark,dark.lerp(pale,0.6),dark.lerp(pale,0.6))
				tri.call(belly+tip*wide,end,belly-tip*wide,dark.lerp(pale,0.6),pale,dark.lerp(pale,0.6))
	st.set_material(look)
	return st.commit()

func _process(delta):
	if !is_instance_valid(board): return
	elapsed += delta
	if elapsed<1.0: return
	for id in remaining:
		remaining[id] = maxf(0,remaining[id]-elapsed)
	elapsed = 0.0
	update_flowers()
	dusk()

# The house wakes up at night.
func dusk():
	var hour = city.api.autoload("GameState").time_of_day*24.0
	var night = hour<6.5 or hour>18.0
	strips.emission_energy_multiplier = 1.5 if night else 0.7
	city.mats["nb_glass"].emission_energy_multiplier = 0.22 if night else 0.0
	for row in lamps:
		if is_instance_valid(row[0]):
			row[0].light_energy = row[1] if night else row[1]*row[2]
			row[0].visible = row[0].light_energy>0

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
