extends RefCounted

# Old engine house. Local Z runs from the gates (-13) to the back wall (13).
const IRON := "25252b"
const RED := "af2328"
const WARM := "ffbd76"
const APT := "res://assets/Furniture/ApartmentFurniturePSX/props/"
var city
var street
var p: Vector3

func build(main, center):
	city = main
	street = city.street
	p = center
	var brick = city.material("kit_wallBrick").duplicate()
	brick.albedo_color = Color("a27967")
	city.mats["cinders_brick"] = brick
	var hot = street.lit().duplicate()
	hot.emission = Color("ff500e")
	hot.emission_energy_multiplier = 1.8
	city.mats["cinders_fire"] = hot
	shell()
	await city.pace()
	if !is_instance_valid(city.district): return
	yard()
	await city.pace()
	if !is_instance_valid(city.district): return
	garage()
	await city.pace()
	if !is_instance_valid(city.district): return
	lounge()
	office()

func box(x,y,z,w,h,d,mat,solid := false):
	return city.box(p+Vector3(x,y,z),Vector3(w,h,d),mat,solid)

func art(key,x,y,z,w,h,yaw := PI):
	return city.picture(key,p+Vector3(x,y,z),Vector2(w,h),yaw)

# Set the bottom of a baked model on its support, including off-centre pivots.
func prop(key,x,y,z,yaw := 0.0,scale := 1.0,solid := true):
	if !key.contains("/"): key = "res://scenes/props/%s.tscn" % key
	var at = p+Vector3(x,y,z)
	var n = street.still(key,at,yaw,Vector3.ONE*scale)
	var bounds = n.get_aabb()
	n.position -= n.basis*Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)
	if solid:
		var size = bounds.size*scale
		street.block(at+Vector3.UP*size.y/2,size,yaw)
	return n

func trinket(key,x,y,z,yaw := 0.0,scale := 1.0):
	return prop(APT+key+".glb",x,y,z,yaw,scale,false)

func light(x,y,z,color,energy,reach):
	var lamp = OmniLight3D.new()
	lamp.position = p+Vector3(x,y,z)
	lamp.light_color = Color(color)
	lamp.omni_range = reach
	lamp.light_energy = energy
	lamp.light_specular = 0.2
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 42
	city.district.add_child(lamp)

func shell():
	# The east door opens onto the head of the Undertow stairs at (11.5,6).
	box(-3,0,4.5,22,0.04,17,"dt_pave")
	box(-3,6.62,4.5,22.6,0.32,17.6,"kit_ceilingConcrete",true)
	box(-3,3.25,13,22.4,6.5,0.4,"cinders_brick",true)
	box(-14,3.25,4.5,0.4,6.5,16.6,"cinders_brick",true)
	for row in [[-1.4,4.8],[8.5,8.6]]:
		box(8,3.25,row[0],0.4,6.5,row[1],"cinders_brick",true)
	box(8,4.85,2.6,0.4,3.3,3.2,"cinders_brick",true)
	box(8,3.2,2.6,1.9,0.16,3.8,RED)
	for side in [-1,1]:
		box(8,1.6,2.6+1.64*side,0.56,3.2,0.16,RED)
		city.sign_at(p+Vector3(8+side*0.23,3.75,2.6),"UNDERTOW" if side<0 else "CINDERS",WARM,0.006,side*PI/2)
		for z in [-1.3,5.7,10.3]:
			art("cinders_glass",-3+side*11.22,5.1,z,4.2,1.15,side*PI/2)
			art("cinders_glass",-3+side*10.78,5.1,z,4.2,1.15,-side*PI/2)
		box(-3+side*11,6.72,4.5,0.74,0.24,17.7,RED)
	# Deep piers and the partially raised shutters of the three truck bays.
	box(-3,5.52,-4,22.4,1.96,0.4,"cinders_brick",true)
	for x in [-13.5,-6.5,0.5,7.5]:
		box(x,2.27,-4,1.4,4.54,0.4,"cinders_brick",true)
		box(x,2.28,-4.25,0.66,4.56,0.38,RED)
		box(x,0.44,-4.31,0.79,0.88,0.4,"dt_kerb")
		box(x,4.06,-4.48,0.41,0.22,0.13,"lit")
	for x in [-10,-3,4]:
		var bottom = 3.55 if x==-3 else 2.85
		var h = 4.6-bottom
		box(x,bottom+h/2,-4,5.6,h,0.18,IRON,true)
		for s in [-1,1]:
			art("mural_cinders_shutter",x,bottom+h/2,-4+s*0.1,5.58,h,PI if s<0 else 0.0)
			box(x+s*2.82,2.3,-4,0.12,4.6,0.55,IRON)
		var bay = {4:"motor_pool",-3:"dispatch",-10:"crew_only"}[x]
		art("cinders_"+bay,x,bottom+h/2,-4.12,5.25,0.98)
		box(x,bottom,-4,5.65,0.12,0.28,IRON)
		box(x,4.69,-4.27,5.82,0.29,0.52,"kit_capRoofMetal")
		art("cinders_glass",x,5.65,-4.22,5.5,1.22)
		art("cinders_glass",x,5.25,13.22,5.5,1.22,0.0)
		street.glow(p+Vector3(x,3.55,-5.1),"ff3820",1.2,6)
	for z in [-4.28,13.28]: box(-3,6.7,z,22.8,0.27,0.25,RED)
	for z in [-0.8,5.2,10.6]:
		box(-3,6.14,z,21.6,0.55,0.24,IRON)
		box(-3,5.9,z,21.65,0.1,0.45,RED)
		for x in [-6.5,0.5]:
			box(x,2.94,z,0.23,5.88,0.23,RED,true)
			box(x,0.51,z,0.36,1.02,0.36,IRON)
		for x in [-10,-3,4]:
			box(x,5.8,z,2.6,0.1,0.24,"lit")
	# The old hose tower doubles as a lookout. Radio mast, glass and overhanging cornice.
	box(-10.4,10.35,-1.2,7.2,7.3,5.9,"cinders_brick",true)
	box(-10.4,14.15,-1.2,7.8,0.32,6.5,"kit_capRoofMetal")
	box(-10.4,12.02,-1.2,7.54,0.28,6.22,RED)
	for s in [-1,1]:
		art("cinders_glass",-10.4,13,-1.2+s*2.97,6.4,1.4,PI if s<0 else 0.0)
		art("cinders_glass",-10.4+3.62*s,13,-1.2,5.4,1.4,PI/2*s)
		box(-10.4+s*3.27,9.3,-4.22,0.29,5,0.31,IRON)
	box(-12,16.2,-1.6,0.12,3.8,0.12,IRON)
	for y in [16,17]: box(-12,y,-1.6,2.1,0.08,0.08,IRON)
	box(-12,18.18,-1.6,0.2,0.2,0.2,"cinders_fire")
	art("mural_cinders",-10.4,9.46,-4.2,6.1,5.1)
	light(-10.4,9,-6.6,"ffac67",4.2,7)
	for x in [-5,-1,3,7]: box(x,8.23,-3.7,0.16,2.96,0.18,IRON)
	for y in [7.55,9.18]: box(0.85,y,-3.7,13.9,0.13,0.21,IRON)
	art("sign_cinders",0.85,8.44,-3.84,14,2.75)
	art("sign_cinders",0.85,8.44,-3.56,14,2.75,0.0)
	street.glow(p+Vector3(0.85,8,-4.6),"ff1414",3,8)
	# The old station number faces both cross streets.
	art("mural_cinders_16",-14.03,9.25,-1.2,5.52,3.26,-PI/2)
	art("mural_cinders_16",8.24,2.37,8.56,5.85,3.18,PI/2)
	street.glow(p+Vector3(9.4,2.85,3.45),WARM,1.9,7)
	street.glow(p+Vector3(-15.8,3,4),"ff642c",2,6)
	art("mural_cinders",-14.23,2.43,4,6,4.5,-PI/2)
	art("mural_cinders",-3,2.39,13.23,5,4.42,0.0)
	for x in [4,5.75]:
		var h = 5.4 if x==4 else 4.1
		box(x,6.77+h/2,10.5,1.17,h,1.17,"cinders_brick")
		box(x,6.78+h,10.5,1.46,0.32,1.46,"kit_capRoofMetal")
		for offset in [0.52,1.14]: box(x,6.78+h-offset,10.5,1.26,0.25,1.26,RED)
	for x in [-10,4]:
		art("mural_cinders_shutter",x,1.8,13.23,5.5,3.6,0.0)
		box(x,3.7,13.39,5.8,0.26,0.48,IRON)

func car(model,x,z,yaw):
	var key = "res://scenes/vehicles/"+model+".tscn"
	var n = prop(key,x,0.02,z,yaw)
	n.material_override = street.paint(key,2 if model=="sedan2" else 1)

func yard():
	box(-0.5,0,-8.8,26,0.032,9.2,"dt_asphalt")
	box(10.7,0,-2.1,5,0.032,4.2,"dt_asphalt")
	for s in [-1,1]:
		var gate = -3+4*s
		var end = 12.8 if s>0 else -13.4
		var w = absf(end-gate)
		box((gate+end)/2,0.51,-13.3,w,1.02,0.42,"cinders_brick",true)
		box((gate+end)/2,1.04,-13.3,w,0.12,0.54,RED)
		box(end,0.51,-8.8,0.42,1.02,8.58,"cinders_brick",true)
		box(end,1.04,-8.78,0.54,0.12,8.5,RED)
		box(gate,1.82,-13.3,0.68,3.64,0.68,"cinders_brick",true)
		box(gate,3.64,-13.3,0.88,0.19,0.88,RED)
		box(gate,3.85,-13.3,0.39,0.27,0.39,"lit")
		art("mural_cinders",gate,2.56,-13.65,0.65,0.7)
		fire(gate-s*0.98,-12.26)
		wire(Vector3(gate,3.55,-13.3),Vector3(-3+s*10.5,4.45,-4.38))
		box(-3+s*2.37,0.029,-7.8,0.1,0.01,10.6,"dbb077")
		box(-3+s*2.37,0.032,2.48,0.1,0.01,9.94,"dbb077")
	car("hatchback",4.3,-9.1,PI-0.48)
	car("sedan2",8.8,-9.2,PI-0.48)
	prop("couch_pattern",-12.22,0.016,-8.3,PI/2)
	prop("couch",-9.91,0.016,-12.22)
	prop("Props/Pallet",-10.4,0.016,-9.05)
	trinket("bottle2",-10.26,0.166,-9.35)
	prop("radio",-10.71,0.166,-9,PI/2,1.0,false)
	city.people.crowd(p+Vector3(-8.45,0.1,-7.66),4,1.18,0.0,true)
	street.glow(p+Vector3(-10.3,3.4,-8.7),WARM,1.55,6)
	street.glow(p+Vector3(5.6,3.4,-9),WARM,1.4,6)
	# Covered boxing corner by the side alley.
	box(10.5,3.55,-2.34,4.6,0.2,3.6,"kit_capRoofMetal")
	for z in [-3.94,-0.74]: box(12.6,1.76,z,0.23,3.52,0.23,RED,true)
	box(10.6,2.97,-2.3,0.05,0.98,0.05,IRON)
	box(11.85,3.4,-2.3,0.14,0.09,2.32,"lit")
	street.glow(p+Vector3(11.7,3.2,-2.3),WARM,1.65,5)
	for row in [[1.59,1.86,0.31,RED],[2.38,0.14,0.32,IRON],[0.79,0.14,0.32,IRON]]:
		var bag = box(10.6,row[0],-2.3,0.62,row[1],0.62,row[3],row[3]==RED)
		bag.mesh = CylinderMesh.new()
		bag.mesh.top_radius = row[2]
		bag.mesh.bottom_radius = row[2]
		bag.mesh.height = row[1]
		bag.mesh.radial_segments = 10
	prop("Props/Pallet",11.54,0.016,-5.44)
	prop("Props/Box02",11.33,0.166,-5.41)
	prop("Props/Box03",11.42,0.466,-5.45)

func wire(a,b):
	var start = a
	for i in range(1,11):
		var t = i/10.0
		var end = a.lerp(b,t)-Vector3.UP*sin(t*PI)*0.86
		var cable = city.box(p+(start+end)/2,Vector3(0.035,0.035,start.distance_to(end)),IRON,false)
		cable.look_at(p+end)
		city.box(p+end-Vector3.UP*0.11,Vector3(0.15,0.22,0.15),"lit",false)
		start = end

func fire(x,z):
	prop("res://assets/Buildings/Physics_Props/prop_barrel.tscn",x,0.016,z,0.0,0.78)
	var flame = CPUParticles3D.new()
	flame.use_fixed_seed = true
	flame.seed = 16 if x>0 else 17
	flame.position = p+Vector3(x,1.06,z)
	flame.amount = 18
	flame.lifetime = 0.55
	flame.direction = Vector3.UP
	flame.spread = 16
	flame.gravity = Vector3.UP
	flame.initial_velocity_min = 0.6
	flame.initial_velocity_max = 2.0
	flame.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	flame.emission_sphere_radius = 0.2
	flame.scale_amount_curve = Curve.new()
	flame.scale_amount_curve.add_point(Vector2(0,1))
	flame.scale_amount_curve.add_point(Vector2(1,0))
	flame.mesh = BoxMesh.new()
	flame.mesh.size = Vector3(0.17,0.55,0.17)
	flame.color_ramp = Gradient.new()
	flame.color_ramp.colors = PackedColorArray([Color("fff688"),Color("ff3810")])
	var fire_mat = StandardMaterial3D.new()
	fire_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fire_mat.albedo_color = Color("ff9024")
	fire_mat.vertex_color_use_as_albedo = true
	flame.mesh.material = fire_mat
	flame.visibility_range_end = 60
	city.district.add_child(flame)
	light(x,1.47,z,"ff7320",3.1,4.7)

func garage():
	# A red sedan between lift posts, clear of both the front and side doors.
	car("sedan2",3.72,0.97,PI)
	for x in [2,5.44]:
		box(x,1.59,1,0.33,3.18,0.38,RED,true)
		box(x,0.19,1,0.58,0.38,0.6,IRON)
		box(x,3.21,1,0.4,0.08,0.43,"lit")
		box(x,0.029,0,0.12,0.01,7.5,"e5ac51")
	box(3.72,3.09,1,3.4,0.16,0.32,IRON)
	art("mural_cinders_16",7.76,2.29,-1.4,4.14,2.07,-PI/2)
	art("poster_3",7.76,2.96,7.33,3.4,1.7,-PI/2)
	prop("crafting_table",7.1,0.02,6.52,-PI/2)
	prop("electronics_bench",7.2,0.02,8.76,-PI/2)
	light(4,3.6,-1.24,"ffdfa1",3.2,8)
	# These are the actual shelf heights in the game's tall rack.
	for x in [2.4,5.46]:
		prop("shelf_unit_tall",x,0.02,12.22,PI)
		for i in 4:
			var y = 0.02+[0.06,0.625,1.185,1.745][i]
			prop("Props/Box02",x-0.79,y,12.22,PI,0.9,false)
			if i!=1: prop("Props/Box03",x,y,12.22,0.0,1.0,false)
			if i!=2: prop("Props/Box01",x+0.74,y,12.22,PI/2,1.0,false)
	art("poster_cinders_route",3.92,3.42,12.77,6.8,1.7)
	prop("desk1",3.85,0.02,8.85)
	prop("Props/Box03",4.49,0.91,8.83,0.2,1.0,false)
	trinket("bookStack",3.25,0.91,8.85)
	light(3.95,3.56,10.13,WARM,2,7.6)

func lounge():
	prop("couch_large",-7.75,0.02,1.46,-PI/2)
	prop("sideboard_large",-13.27,0.02,1.46,PI/2)
	trinket("tv",-13.25,0.95,1.46,PI/2,1.2)
	trinket("carpet2",-10.51,0.03,1.46,0.0,1.3)
	art("poster_2",-13.77,2.72,1.46,2.6,1.3,PI/2)
	prop("billiard_table",-10.21,0.02,5.87,0.0,0.85)
	for x in [-11.12,-9.3]: box(x,4.55,5.87,0.04,3.84,0.04,IRON)
	box(-10.21,2.68,5.87,2.65,0.23,0.54,RED)
	box(-10.21,2.54,5.87,2.47,0.07,0.45,"lit")
	art("poster_cinders_bar",-13.77,2.78,9.93,3.5,1.75,PI/2)
	city.people.crowd(p+Vector3(-10.26,0.1,3.52),3,0.89,0.0,true)
	light(-10,2.42,5.87,WARM,2,6.5)
	light(-10.4,3.4,1.1,"ff9e69",1.42,6.5)
	# Bar with a row of stools and a lit back shelf.
	box(-10.4,0.53,10.4,4.6,1.02,0.76,"kit_floorWood",true)
	box(-10.4,1.09,10.4,4.85,0.12,0.98,IRON)
	for x in [-12,-10.4,-8.8]:
		prop("stool_red",x,0.02,9.34)
		trinket("bottle",x,1.15,10.41)
	prop("fridge",-7.48,0.02,12.09,PI)
	for y in [1.16,1.9]:
		box(-10.63,y,12.52,4.4,0.09,0.51,"kit_floorWood")
		for i in 9: trinket("bottle%d" % (1+i%2),-12.35+i*0.41,y+0.045,12.5,PI)
	city.sign_at(p+Vector3(-10.63,2.99,12.74),"LAST CALL",WARM,0.011)
	light(-10.6,3.1,10.95,"ff8736",2.55,7)

func office():
	# One shallow step. Keep the desk narrow enough to talk across.
	box(-3,0.11,10.42,6,0.18,4.73,"kit_floorWood",true)
	box(-3,0.12,8.04,6,0.15,0.06,RED)
	prop("desk1",-3,0.2,9.43)
	trinket("tableLamp",-3.81,1.09,9.28)
	trinket("phone",-2.24,1.09,9.51)
	prop("armchair",-3,0.2,11.77,PI)
	prop("cash_safe",-5.1,0.2,11.98,PI)
	art("mural_cinders",-3,3.88,12.75,4.82,4.42)
	for x in [-5.67,-0.33]:
		box(x,2.89,12.56,0.27,5.75,0.24,RED)
		box(x,2.89,12.41,0.09,4.94,0.06,"cinders_fire")
	light(-3,3.36,8.81,WARM,2.3,7)
	light(-3,3.3,11.62,"ff3020",1.8,4.7)
	city.people.post(&"sb_boss",p+Vector3(-3,0.26,10.56),0.0)
	box(-0.48,0.55,6.44,1.53,1.08,0.79,"kit_floorWood",true)
	box(-0.48,1.13,6.44,1.66,0.1,0.89,IRON)
	trinket("bookStack2",-0.48,1.18,6.44)
	city.sign_at(p+Vector3(-0.48,0.73,6.02),"LEDGER",WARM,0.005)
	city.interact(p+Vector3(-0.48,1.24,6.12),"Crew ledger","Check standing",city.cinders.ledger)
