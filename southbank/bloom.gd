extends Node

const BLOOM := &"sb_night_bloom"
const TICKET := &"sb_bloom_claim"
const CREW := &"southbank_cinders"
const GROW_SECONDS := 90.0
const PLOT_X := -1.0
const PLOT_Z := 0.8

var cash
var gangs
var city
var remaining := {}
var flowers := []
var board: MeshInstance3D
var rooms: Array[AABB] = []
var elapsed := 0.0
var previous_stage := -1
var flower_mesh: ArrayMesh
var hidden_petals: StandardMaterial3D
var petal_material: StandardMaterial3D
var heart_material: StandardMaterial3D
var grow_lights: Array[OmniLight3D] = []
var grow_strips: Array[MeshInstance3D] = []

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
	rooms.clear()
	rooms.append(AABB(center+Vector3(PLOT_X-6.2,0.0,PLOT_Z-5.2),Vector3(12.4,5.8,10.4)))
	rooms.append(AABB(center+Vector3(4.1,0.0,PLOT_Z-3.8),Vector3(5.4,3.7,7.6)))
	remaining.clear()
	flowers.clear()
	previous_stage = -1
	grow_lights.clear()
	grow_strips.clear()
	_make_materials()
	# The whole plot stays low to the existing sidewalk. The shaft corridor is
	# deliberately outside the east fence, at local x 10..14 and z 6..16.
	city.box(center+Vector3(0,-0.02,0),Vector3(30,0.08,30),"grass",false)
	_plot_paths(center)
	_fence(center)
	_greenhouse(center)
	await city.pace()
	if !is_instance_valid(city.district): return
	_shed(center)
	await city.pace()
	if !is_instance_valid(city.district): return
	_beds(center)
	_decor(center)
	_update_lights()
	update_flowers()

func _make_materials():
	var brick = city.material("kit_wallBrick").duplicate()
	brick.albedo_color = Color("754b4b")
	city.mats["bloom_brick"] = brick
	var wood = city.material("kit_floorWood").duplicate()
	wood.albedo_color = Color("523937")
	city.mats["bloom_wood"] = wood
	var soil = city.material("kit_floorStone").duplicate()
	soil.albedo_color = Color("34251f")
	city.mats["bloom_soil"] = soil
	var iron = StandardMaterial3D.new()
	iron.albedo_color = Color("191c2b")
	iron.metallic = 0.45
	iron.roughness = 0.42
	city.mats["bloom_iron"] = iron
	var glass = StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.24,0.19,0.42,0.34)
	glass.metallic = 0.18
	glass.roughness = 0.12
	glass.emission_enabled = true
	glass.emission = Color("41246d")
	glass.emission_energy_multiplier = 0.42
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	city.mats["bloom_glass"] = glass
	var roof = glass.duplicate()
	roof.albedo_color = Color(0.12,0.1,0.23,0.68)
	roof.emission = Color("2c1658")
	roof.emission_energy_multiplier = 0.26
	city.mats["bloom_roof"] = roof
	var lit = StandardMaterial3D.new()
	lit.albedo_color = Color("e7c2ff")
	lit.emission_enabled = true
	lit.emission = Color("bb63ff")
	lit.emission_energy_multiplier = 4.0
	city.mats["bloom_strip"] = lit
	petal_material = StandardMaterial3D.new()
	petal_material.albedo_color = Color("b85aff")
	petal_material.emission_enabled = true
	petal_material.emission = Color("8c2bd5")
	petal_material.emission_energy_multiplier = 1.1
	petal_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	heart_material = StandardMaterial3D.new()
	heart_material.albedo_color = Color("ffe4ff")
	heart_material.emission_enabled = true
	heart_material.emission = Color("d98bff")
	heart_material.emission_energy_multiplier = 3.2
	hidden_petals = StandardMaterial3D.new()
	hidden_petals.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hidden_petals.albedo_color = Color(1,1,1,0)
	hidden_petals.cull_mode = BaseMaterial3D.CULL_DISABLED
	flower_mesh = _make_flower_mesh()

func _plot_paths(p):
	# A single level path from the north sidewalk to the open front door.
	for z in range(-16, -3):
		city.box(p+Vector3(0.15,0.035,z),Vector3(2.6,0.06,0.92),"dt_pave",false)
	for x in range(-13, 10, 2):
		city.box(p+Vector3(x,0.035,13.2),Vector3(1.7,0.06,1.1),"dt_pave",false)
	# The east path remains open all the way to Undertow's SHAFT.
	for z in range(5,17):
		city.box(p+Vector3(11.9,0.035,z),Vector3(2.3,0.06,0.92),"dt_pave",false)

func _fence(p):
	# North, west and south are continuous. The east edge is intentionally open
	# for the two-metre Undertow access path.
	_fence_run(p,Vector3(-14,0,-14),Vector3(-2.0,0,-14))
	_fence_run(p,Vector3(2.0,0,-14),Vector3(9.5,0,-14))
	_fence_run(p,Vector3(-14,0,-14),Vector3(-14,0,14))
	_fence_run(p,Vector3(-14,0,14),Vector3(9.5,0,14))
	_fence_run(p,Vector3(9.5,0,-14),Vector3(9.5,0,5.3))
	for x in [-2.0,2.0]:
		city.box(p+Vector3(x,0.78,-14),Vector3(0.22,1.56,0.22),"bloom_iron",true)
		city.box(p+Vector3(x,1.62,-14),Vector3(0.36,0.12,0.36),"bloom_strip",false)
	# Gate leaves are framed, with a real clear opening between them.
	for x in [-1.05,1.05]:
		city.box(p+Vector3(x,0.72,-13.92),Vector3(0.08,1.38,1.85),"bloom_iron",false)
		city.box(p+Vector3(x,0.14,-13.92),Vector3(1.92,0.08,0.08),"bloom_iron",false)
		city.box(p+Vector3(x,1.33,-13.92),Vector3(1.92,0.08,0.08),"bloom_iron",false)
		for y in [0.42,0.7,0.98]: city.box(p+Vector3(x,y,-13.92),Vector3(0.06,0.12,1.82),"bloom_iron",false)

func _fence_run(p,a,b):
	var d = b-a
	var length = Vector2(d.x,d.z).length()
	var axis = "x" if absf(d.x)>absf(d.z) else "z"
	var at = (a+b)/2.0
	var rail_size = Vector3(length,0.09,0.09) if axis=="x" else Vector3(0.09,0.09,length)
	for y in [0.42,1.28]: city.box(p+at+Vector3.UP*y,rail_size,"bloom_iron",true)
	var steps = maxi(1,roundi(length/1.5))
	for i in steps+1:
		var t = float(i)/float(steps)
		var q = a.lerp(b,t)
		city.box(p+q+Vector3.UP*0.78,Vector3(0.12,1.56,0.12),"bloom_iron",true)

func _greenhouse(p):
	var x0 = PLOT_X
	var z0 = PLOT_Z
	var left = x0-6.0
	var right = x0+6.0
	var front = z0-5.0
	var back = z0+5.0
	city.box(p+Vector3(x0,0.08,z0),Vector3(12.0,0.16,10.0),"bloom_wood",true)
	# Brick knee wall. The front has a 2.2 m door opening at local x 0.15.
	_wall_segment(p,Vector3(left,0.48,front),Vector3(4.85,0.8,0.28),"bloom_brick")
	_wall_segment(p,Vector3(2.70,0.48,front),Vector3(4.6,0.8,0.28),"bloom_brick")
	_wall_segment(p,Vector3(x0,0.48,back),Vector3(12.0,0.8,0.28),"bloom_brick")
	_wall_segment(p,Vector3(left,0.48,z0),Vector3(0.28,0.8,10.0),"bloom_brick")
	_wall_segment(p,Vector3(right,0.48,z0),Vector3(0.28,0.8,3.3),"bloom_brick")
	_wall_segment(p,Vector3(right,0.48,z0+4.15),Vector3(0.28,0.8,1.7),"bloom_brick")
	# Solid glass collision panels, divided into readable frames.
	_wall_segment(p,Vector3(left,2.05,front),Vector3(4.85,2.55,0.12),"bloom_glass")
	_wall_segment(p,Vector3(2.70,2.05,front),Vector3(4.6,2.55,0.12),"bloom_glass")
	_wall_segment(p,Vector3(x0,2.05,back),Vector3(12.0,2.55,0.12),"bloom_glass")
	_wall_segment(p,Vector3(left,2.05,z0),Vector3(0.12,2.55,10.0),"bloom_glass")
	_wall_segment(p,Vector3(right,2.05,z0-3.25),Vector3(0.12,2.55,3.3),"bloom_glass")
	_wall_segment(p,Vector3(right,2.05,z0+4.15),Vector3(0.12,2.55,1.7),"bloom_glass")
	# Upper frame and vertical mullions meet at the corners.
	for x in [left,right]: city.box(p+Vector3(x,2.08,front),Vector3(0.16,2.7,0.16),"bloom_iron",false)
	for x in [left,right]: city.box(p+Vector3(x,2.08,back),Vector3(0.16,2.7,0.16),"bloom_iron",false)
	for z in [front,back]: city.box(p+Vector3(x0,3.35,z),Vector3(12.12,0.16,0.16),"bloom_iron",false)
	for x in [-4.0,-0.9,2.25]:
		city.box(p+Vector3(x,2.05,front),Vector3(0.12,2.5,0.18),"bloom_iron",false)
		city.box(p+Vector3(x,2.05,back),Vector3(0.12,2.5,0.18),"bloom_iron",false)
	for z in [-1.7,1.3,4.2]:
		city.box(p+Vector3(left,2.05,z),Vector3(0.18,2.5,0.12),"bloom_iron",false)
		city.box(p+Vector3(right,2.05,z),Vector3(0.18,2.5,0.12),"bloom_iron",false)
	# A framed, open double door. The two leaves are pulled out of the way.
	for side in [-1,1]:
		var door = city.box(p+Vector3(0.15+side*1.03,1.98,front-0.07),Vector3(1.95,2.35,0.06),"bloom_glass",false)
		door.rotation.y = side*0.28
		city.box(p+Vector3(0.15+side*1.04,1.98,front-0.13),Vector3(0.08,2.5,0.11),"bloom_iron",false).rotation.y = side*0.28
	for x in [-0.95,1.25]: city.box(p+Vector3(x,3.35,front),Vector3(2.2,0.15,0.18),"bloom_iron",false)
	# Gable panels and the closed twin-slope roof silhouette.
	_gable(p,front)
	_gable(p,back)
	var slope = atan2(2.15,6.0)
	for side in [-1,1]:
		var roof = city.box(p+Vector3(x0+side*3.0,4.43,z0),Vector3(6.74,0.16,10.28),"bloom_roof",false)
		roof.rotation.z = -side*slope
	city.box(p+Vector3(x0,5.53,z0),Vector3(0.26,0.24,10.34),"bloom_iron",false)
	for x in [left,right]: city.box(p+Vector3(x,3.43,z0),Vector3(0.24,0.2,10.35),"bloom_iron",false)
	# One proper sign, on a backed board, with no floating Label3D.
	city.box(p+Vector3(x0,3.72,front-0.1),Vector3(7.1,1.18,0.24),"bloom_iron",false)
	city.picture("sign_night_bloom",p+Vector3(x0,3.72,front-0.24),Vector2(6.85,0.95),PI)
	for x in [x0-3.35,x0+3.35]: city.box(p+Vector3(x,3.72,front-0.2),Vector3(0.12,1.2,0.34),"bloom_iron",false)
	# Grow-light strips sit under the ridge and illuminate the glass at night.
	for z in [-2.7,0.0,2.7]:
		var strip = city.box(p+Vector3(x0,3.12,z),Vector3(9.2,0.09,0.13),"bloom_strip",false)
		grow_strips.append(strip)
		_add_light(p+Vector3(x0,2.75,z),"a35cff",1.7,6.0)
	# A warm lamp over the door spills onto the entry path.
	city.box(p+Vector3(0.15,3.14,front-0.35),Vector3(0.72,0.16,0.16),"bloom_strip",false)
	_add_light(p+Vector3(0.15,2.9,front-0.65),"ffb875",2.6,7.0)

func _wall_segment(p, local_at, size, material):
	city.box(p+local_at,size,material,true)

func _gable(p,z):
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(city.material("bloom_glass"))
	for flip in [-1,1]:
		var zz = z+flip*0.04
		var a = Vector3(PLOT_X-6,3.35,zz)
		var b = Vector3(PLOT_X+6,3.35,zz)
		var c = Vector3(PLOT_X,5.53,zz)
		_add_tri(st,a,b,c)
	var mesh = st.commit()
	var n = MeshInstance3D.new()
	n.mesh = mesh
	n.position = p
	n.visibility_range_end = 120
	city.district.add_child(n)
	# Sloped front/back braces make the triangular frame read cleanly.
	for side in [-1,1]:
		var beam = city.box(p+Vector3(PLOT_X+side*3,4.44,z),Vector3(0.12,0.12,6.38),"bloom_iron",false)
		beam.rotation.z = -side*atan2(2.15,6.0)

func _shed(p):
	var x = 6.55
	var front = -2.45
	var back = 4.45
	city.box(p+Vector3(x,0.08,1.0),Vector3(4.9,0.16,6.9),"bloom_wood",true)
	city.box(p+Vector3(9.0,1.75,1.0),Vector3(0.3,3.5,7.0),"bloom_brick",true)
	city.box(p+Vector3(x,1.75,back),Vector3(4.9,3.5,0.3),"bloom_brick",true)
	# Timber-framed front, with a solid service door and a lit window.
	city.box(p+Vector3(x,1.75,front),Vector3(4.9,3.5,0.28),"bloom_brick",true)
	city.box(p+Vector3(6.55,1.55,front-0.16),Vector3(1.35,2.4,0.08),"bloom_wood",false)
	for sx in [5.82,7.28]: city.box(p+Vector3(sx,1.55,front-0.2),Vector3(0.1,2.55,0.1),"bloom_iron",false)
	city.box(p+Vector3(8.25,2.18,front-0.2),Vector3(0.82,1.0,0.08),"bloom_glass",true)
	for sx in [7.84,8.66]: city.box(p+Vector3(sx,2.18,front-0.25),Vector3(0.08,1.08,0.1),"bloom_iron",false)
	city.box(p+Vector3(x,3.58,1.0),Vector3(5.1,0.18,7.2),"bloom_wood",false)
	# Short chimney with a cap, kept inside the shed roof silhouette.
	city.box(p+Vector3(7.55,4.25,3.45),Vector3(0.72,1.35,0.72),"bloom_brick",true)
	city.box(p+Vector3(7.55,4.96,3.45),Vector3(0.88,0.16,0.88),"bloom_iron",false)
	# The connection is open at the west side, with the potting bench facing north.
	city.street.still("ShopProps/PrepTable",p+Vector3(6.45,0.1,3.45),PI)
	city.box(p+Vector3(6.45,1.05,3.45),Vector3(3.2,0.12,0.7),"bloom_wood",false)
	board = city.picture("poster_bloom_price",p+Vector3(6.55,2.35,4.24),Vector2(2.9,1.75),PI)
	# Moss stands behind the bench and faces the door.
	city.people.post(&"sb_garden",p+Vector3(6.55,0.1,3.88),0.0)

func _beds(p):
	# Three dense beds leave a 1.5 m aisle through the door and between rows.
	for x in [-4.8,-1.5,1.8]:
		city.box(p+Vector3(x,0.36,PLOT_Z),Vector3(1.8,0.56,7.4),"bloom_wood",true)
		city.box(p+Vector3(x,0.67,PLOT_Z),Vector3(1.58,0.08,7.12),"bloom_soil",false)
		city.box(p+Vector3(x-0.72,0.79,PLOT_Z),Vector3(0.06,0.14,7.0),"bloom_strip",false)
		for z in [-2.2,-0.7,0.8,2.3,3.8]:
			var plant = MeshInstance3D.new()
			plant.mesh = flower_mesh
			plant.position = p+Vector3(x+[-0.42,0.0,0.42][(roundi(z*10)+roundi(x*10))%3],0.72,z)
			plant.scale = Vector3.ONE*(0.84+0.07*absf(z))
			plant.set_surface_override_material(1,hidden_petals)
			plant.set_surface_override_material(2,hidden_petals)
			plant.visibility_range_end = 80
			city.district.add_child(plant)
			flowers.append(plant)
		# Irrigation pipe and four nozzles per bed.
		city.box(p+Vector3(x+0.63,0.92,PLOT_Z),Vector3(0.04,0.04,6.9),"bloom_iron",false)
		for z in [-1.5,0.3,2.1,3.9]: city.box(p+Vector3(x+0.63,1.0,z),Vector3(0.12,0.12,0.12),"bloom_strip",false)
	# Back bench faces the entry aisle, with jars and sacks as small readable props.
	city.street.still("ShopProps/PrepTable",p+Vector3(3.35,0.1,4.15),PI)
	for x in [2.75,3.35,3.95]:
		var jar = city.box(p+Vector3(x,1.05,4.08),Vector3(0.22,0.32,0.22),"bloom_strip",false)
		jar.mesh = CylinderMesh.new()
		jar.mesh.top_radius = 0.09
		jar.mesh.bottom_radius = 0.12
		jar.mesh.height = 0.32
		jar.mesh.radial_segments = 8
	for x in [2.4,4.2]: city.box(p+Vector3(x,0.43,4.25),Vector3(0.5,0.75,0.5),"bloom_soil",false)

func _decor(p):
	# Exterior beds against the brick, benches facing the walking path, and climbers.
	for x in [-5.2,2.4]:
		city.box(p+Vector3(x,0.34,-4.95),Vector3(2.25,0.5,0.72),"bloom_wood",true)
		city.box(p+Vector3(x,0.62,-4.95),Vector3(2.0,0.08,0.62),"bloom_soil",false)
		for dx in [-0.65,0.0,0.65]: _plant_at(p+Vector3(x+dx,0.67,-4.95),0.74)
	for x in [-6.55,3.95]:
		var climber = city.street.still("res://scenes/props/plant_3.tscn",p+Vector3(x,0.05,5.82),0.0,Vector3(0.85,1.15,0.85))
		if climber: climber.visibility_range_end = 90
	for x in [-10.7,5.5]:
		city.street.still("park_bench",p+Vector3(x,0.04,-10.0),0.0)
		city.box(p+Vector3(x,0.42,-10.0),Vector3(1.9,0.82,0.58),"bloom_wood",false)
	# Water butt by the shed, plus pots and a garden lantern.
	var butt = city.box(p+Vector3(8.2,0.72,5.8),Vector3(0.82,1.44,0.82),"bloom_iron",true)
	butt.mesh = CylinderMesh.new()
	butt.mesh.top_radius = 0.41
	butt.mesh.bottom_radius = 0.43
	butt.mesh.height = 1.44
	butt.mesh.radial_segments = 12
	for x in [-8.8,-7.7,4.5]:
		city.street.still("res://scenes/props/plant_2.tscn",p+Vector3(x,0.05,8.9),0.0,Vector3(0.8,0.8,0.8))
	for x in [-11.2,7.2]:
		city.box(p+Vector3(x,1.22,-12.8),Vector3(0.14,2.44,0.14),"bloom_iron",true)
		city.box(p+Vector3(x,2.48,-12.8),Vector3(0.42,0.12,0.42),"bloom_strip",false)
		_add_light(p+Vector3(x,2.3,-12.8),"bb74ff",1.1,4.5)
	# Hanging baskets are one shared flower mesh below the greenhouse eaves.
	for z in [-2.2,1.0,4.0]:
		city.box(p+Vector3(PLOT_X,3.25,z),Vector3(0.04,0.45,0.04),"bloom_iron",false)
		var basket = city.box(p+Vector3(PLOT_X,2.92,z),Vector3(0.42,0.22,0.42),"bloom_soil",false)
		basket.mesh = CylinderMesh.new()
		basket.mesh.top_radius = 0.23
		basket.mesh.bottom_radius = 0.16
		basket.mesh.height = 0.22
		basket.mesh.radial_segments = 8
		_plant_at(p+Vector3(PLOT_X,2.9,z),0.54)

func _plant_at(at, scale):
	var n = MeshInstance3D.new()
	n.mesh = flower_mesh
	n.position = at
	n.scale = Vector3.ONE*scale
	n.set_surface_override_material(1,hidden_petals)
	n.set_surface_override_material(2,hidden_petals)
	n.visibility_range_end = 80
	city.district.add_child(n)
	flowers.append(n)
	return n

func _make_flower_mesh() -> ArrayMesh:
	var mesh = ArrayMesh.new()
	var green = StandardMaterial3D.new()
	green.albedo_color = Color("315b3f")
	green.roughness = 0.84
	green.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mats = [green,petal_material,heart_material]
	for surface in 3:
		var st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(mats[surface])
		if surface==0:
			_add_box(st,Vector3(0,0.45,0),Vector3(0.045,0.9,0.045))
			_add_leaf(st,Vector3(0,0.34,0),Vector3(-0.18,0.14,0.03),Vector3(0.1,0.05,0))
			_add_leaf(st,Vector3(0,0.55,0),Vector3(0.17,0.12,0.02),Vector3(0.11,0.04,0))
		elif surface==1:
			for layer in [0,1]:
				for i in 5:
					var a = i*TAU/5.0
					var radial = Vector3(cos(a),0,sin(a))
					var lateral = Vector3(-sin(a),0,cos(a))
					var c = Vector3(0,0.88+layer*0.035,0)+radial*0.035
					var inner = c-radial*0.015
					var tip = c+radial*(0.16+layer*0.025)+Vector3.UP*0.015
					_add_quad(st,inner,tip+lateral*0.075,tip,tip-lateral*0.075)
		elif surface==2:
			_add_box(st,Vector3(0,0.9,0),Vector3(0.075,0.075,0.075))
		st.generate_normals()
		st.commit(mesh)
	return mesh

func _add_box(st, c, size):
	var h = size/2.0
	_add_quad(st,c-h.x*Vector3.RIGHT-h.y*Vector3.UP-h.z*Vector3.BACK,c+h.x*Vector3.RIGHT-h.y*Vector3.UP-h.z*Vector3.BACK,c+h.x*Vector3.RIGHT+h.y*Vector3.UP-h.z*Vector3.BACK,c-h.x*Vector3.RIGHT+h.y*Vector3.UP-h.z*Vector3.BACK)
	_add_quad(st,c-h.x*Vector3.RIGHT-h.y*Vector3.UP+h.z*Vector3.BACK,c-h.x*Vector3.RIGHT+h.y*Vector3.UP+h.z*Vector3.BACK,c+h.x*Vector3.RIGHT+h.y*Vector3.UP+h.z*Vector3.BACK,c+h.x*Vector3.RIGHT-h.y*Vector3.UP+h.z*Vector3.BACK)
	_add_quad(st,c-h.x*Vector3.RIGHT-h.y*Vector3.UP-h.z*Vector3.BACK,c-h.x*Vector3.RIGHT-h.y*Vector3.UP+h.z*Vector3.BACK,c+h.x*Vector3.RIGHT-h.y*Vector3.UP+h.z*Vector3.BACK,c+h.x*Vector3.RIGHT-h.y*Vector3.UP-h.z*Vector3.BACK)
	_add_quad(st,c-h.x*Vector3.RIGHT+h.y*Vector3.UP-h.z*Vector3.BACK,c+h.x*Vector3.RIGHT+h.y*Vector3.UP-h.z*Vector3.BACK,c+h.x*Vector3.RIGHT+h.y*Vector3.UP+h.z*Vector3.BACK,c-h.x*Vector3.RIGHT+h.y*Vector3.UP+h.z*Vector3.BACK)
	_add_quad(st,c-h.x*Vector3.RIGHT-h.y*Vector3.UP-h.z*Vector3.BACK,c-h.x*Vector3.RIGHT+h.y*Vector3.UP-h.z*Vector3.BACK,c-h.x*Vector3.RIGHT+h.y*Vector3.UP+h.z*Vector3.BACK,c-h.x*Vector3.RIGHT-h.y*Vector3.UP+h.z*Vector3.BACK)
	_add_quad(st,c+h.x*Vector3.RIGHT-h.y*Vector3.UP+h.z*Vector3.BACK,c+h.x*Vector3.RIGHT+h.y*Vector3.UP+h.z*Vector3.BACK,c+h.x*Vector3.RIGHT+h.y*Vector3.UP-h.z*Vector3.BACK,c+h.x*Vector3.RIGHT-h.y*Vector3.UP-h.z*Vector3.BACK)

func _add_leaf(st, root, tip, spread):
	var side = Vector3(-tip.z,0,tip.x).normalized()*0.055
	_add_quad(st,root,tip+side,tip+spread,tip-side)

func _add_quad(st,a,b,c,d):
	_add_tri(st,a,b,c)
	_add_tri(st,a,c,d)

func _add_tri(st,a,b,c):
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

func _add_light(at, color, energy, reach):
	var lamp = OmniLight3D.new()
	lamp.position = at
	lamp.light_color = Color(color)
	lamp.light_energy = energy
	lamp.omni_range = reach
	lamp.light_specular = 0.18
	lamp.shadow_enabled = false
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 42
	lamp.distance_fade_length = 12
	lamp.visible = false
	city.district.add_child(lamp)
	grow_lights.append(lamp)
	return lamp

func _update_lights():
	if !is_instance_valid(city): return
	var hour = city.api.autoload("GameState").time_of_day*24.0
	var night = hour<6.5 or hour>18.0
	for lamp in grow_lights:
		if is_instance_valid(lamp): lamp.visible = night

func _process(delta):
	if !is_instance_valid(board): return
	elapsed += delta
	if elapsed<1.0: return
	for id in remaining: remaining[id] = maxf(0,remaining[id]-elapsed)
	elapsed = 0.0
	_update_lights()
	update_flowers()

func update_flowers():
	var stage = 0.0
	for t in remaining.values(): stage = maxf(stage,1.0-t/GROW_SECONDS)
	var count = roundi(stage*flowers.size())
	if count == previous_stage: return
	previous_stage = count
	for j in flowers.size():
		if is_instance_valid(flowers[j]):
			flowers[j].set_surface_override_material(1,petal_material if j<count else hidden_petals)
			flowers[j].set_surface_override_material(2,heart_material if j<count else hidden_petals)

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
