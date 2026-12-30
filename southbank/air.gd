extends Node

# Clear air indoors. The game fogs the whole view, rooms included. The fog is
# swapped just before a frame is drawn and put back right after, so Weather and
# the day cycle never see it and the street keeps its own weather.
const FADE := 0.28
# Depth fog for the penthouse: past the room, so the city outside stays hazy.
const VIEW_FROM := 26.0
var city
var clear := 0.0
var high := false
var held := {}
var env: Environment

func setup(main):
	city = main
	RenderingServer.frame_pre_draw.connect(swap)
	get_tree().process_frame.connect(restore)
	get_tree().physics_frame.connect(restore)

func _exit_tree():
	restore()

func _process(delta):
	var room = where()
	clear = move_toward(clear, 1.0 if room else 0.0, delta/FADE)
	# You only get up there by elevator, so the switch needs no fade.
	high = room is BuildingInterior and room==city.towers.penthouse

# The building or shop the camera is in, or null on the street.
func where():
	var world = WorldRuntime.current
	if !is_instance_valid(world) or !is_instance_valid(city.district): return null
	# The game draws its world in a view of its own, not the window.
	var cam = world.get_viewport().get_camera_3d()
	if !cam: return null
	var eye = cam.global_position
	var room = BuildingInterior.around(eye,get_tree())
	if room: return room
	for shop in city.SHOPS: # open boxes built by venue()
		var q = (eye-city.center(shop[0])-Vector3(0,2,-6)).abs()
		if q.x<8.2 and q.y<2.0 and q.z<5.9: return shop
	for venue in [city.cinders,city.bloom,city.under]:
		var boxes = venue.get("rooms")
		if boxes is Array:
			for aabb in boxes:
				if aabb is AABB and aabb.has_point(eye): return venue
	return null

func swap():
	restore()
	var world = WorldRuntime.current
	if clear<=0 or !is_instance_valid(world) or !world.world_environment: return
	env = world.world_environment.environment
	if !env: return
	# All read first: changing the mode makes the engine reset the density.
	for key in ["fog_mode","fog_depth_begin","fog_depth_end","fog_density"]: held[key] = env.get(key)
	if high:
		env.fog_mode = Environment.FOG_MODE_DEPTH
		env.fog_depth_begin = VIEW_FROM
		env.fog_depth_end = 3.0/maxf(held.fog_density,0.001)
		env.fog_density = 0.95
	else: env.fog_density *= 1.0-clear

func restore():
	if is_instance_valid(env):
		for key in held: env.set(key,held[key])
	held.clear()
	env = null
