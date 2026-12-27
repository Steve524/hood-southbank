extends Node

# A street circuit. Each gate names the next turn in the driver's frame.
const GATES := [
	[1,292,PI,"START   /   STRAIGHT"],
	[1,352,PI,"1   /   RIGHT"],
	[-63,368,PI/2,"2   /   LEFT"],
	[-95,536,PI,"3   /   LEFT"],
	[73,560,-PI/2,"4   /   LEFT"],
	[97,296,0.0,"5   /   LEFT"],
	[25,272,PI/2,"FINISH"],
]
const LIMIT := 115.0
var runs := {}
var active := false

func place():
	runs.clear()
	active = true
	var city = get_parent()
	for gate in GATES:
		var q = Vector3(gate[0],0,gate[1])
		var turn = gate[2]
		var size = Vector3(13,1.05,0.28) if gate[0] in [1,-95,97] else Vector3(0.28,1.05,13)
		var right = Vector3.RIGHT.rotated(Vector3.UP,turn)
		for side in [-1,1]:
			city.box(q+right*side*6.2+Vector3.UP*2.8,Vector3(0.2,5.6,0.2),"273038")
		city.box(q+Vector3.UP*5.45,size,"20393c")
		city.sign_at(q+Vector3.UP*5.45+Vector3.BACK.rotated(Vector3.UP,turn)*0.16,
			"CANAL   /   "+gate[3],"89ffd6",0.011,turn)
		for j in range(-5,6):
			city.box(q+right*j+Vector3.UP*0.025,Vector3(0.95,0.02,0.95),"f7f2dc" if j%2 else "273038",false)

func _physics_process(delta):
	if !active: return
	var world = WorldRuntime.current
	if !is_instance_valid(world) or !is_instance_valid(get_parent().district):
		active = false
		return
	if !NetUtil.is_server(self): return
	for player in world.get_node("Entities/Players").get_children():
		if !player is Player: continue
		var id = player.get_instance_id()
		var car = player.current_vehicle()
		if !car or !car.is_driver(player.peer_id):
			runs.erase(id)
			continue
		var pos = car.global_position
		if !runs.has(id):
			if absf(pos.x-1)<5.6 and absf(pos.z-292)<2.5 and car.linear_velocity.z>2:
				runs[id] = {"gate":1,"time":0.0}
				player._toast_owner("Canal Sprint  /  115s. South to gate 1, then turn right.",UIManager.ToastKind.INFO)
			continue
		var run = runs[id]
		run.time += delta
		if run.time>LIMIT:
			runs.erase(id)
			player._toast_owner("Time up. Drive south through START to retry.",UIManager.ToastKind.WARN)
			continue
		var gate = GATES[run.gate]
		if Vector2(pos.x-gate[0],pos.z-gate[1]).length()>5.7: continue
		run.gate += 1
		if run.gate == GATES.size():
			var pay = 240 if run.time<85 else 150
			get_parent().api.autoload("GameState").add_money(pay,player)
			player._toast_owner("Canal Sprint  /  %.1fs  /  $%d" % [run.time,pay],UIManager.ToastKind.INFO)
			runs.erase(id)
		else:
			player._toast_owner("%s  /  %ds left" % [gate[3],ceili(LIMIT-run.time)],UIManager.ToastKind.INFO)
