extends Node

# Everyone with a job in Southbank, plus the crowds. Staff are real HOOD NPCs
# the host spawns near players; their names and lines are archetypes added in
# mod.json, so every co-op player sees the same person.
const NEAR := 75.0
const FAR := 110.0
const BACK_AFTER := 120.0
const MENUS := {
	&"sb_cafe": [&"coffee",&"donut",&"snack_cookies"],
	&"sb_pizza": [&"pizza_slice",&"pizza_whole",&"soda_cup"],
	&"sb_bar": [&"whisky",&"champagne",&"soda_can"],
	&"sb_burger": [&"burger",&"fries",&"soda_cup"],
	&"sb_donut": [&"donut_chocolate",&"donut",&"coffee"],
	&"sb_pier": [&"steak_cooked",&"orangus_can",&"water_bottle"],
	&"sb_cart": [&"hotdog",&"soda_can",&"pack_of_cigarettes"],
	&"sb_fruit": [&"jar_jam",&"can_tomatoes",&"snack_candy_bar"],
	&"sb_undertow_vendor": [&"coffee",&"snack_cookies",&"pack_of_cigarettes"],
	&"sb_undertow_bar": [&"whisky",&"soda_can",&"snack_cookies"],
}
const WOMEN := [&"sb_cafe",&"sb_burger",&"sb_donut",&"sb_fruit",&"sb_florist",&"sb_freight",&"sb_boss",&"sb_undertow_vendor"]
const THANKS := ["There you go.","Enjoy. Tell your friends.","Good choice.","Napkins cost extra. Kidding.","Come back hungry."]
var city
var posts := []
var wait := 0.0

func setup(main):
	city = main

func clear(world):
	posts.clear()
	# Room for the crowds on top of the walkers. Set on every peer, because a
	# client refuses bodies past its own spawner limit.
	var boss = world.director
	if boss and boss._base_spawn_limit>0 and !boss.has_meta(&"southbank"):
		boss.set_meta(&"southbank",true)
		boss._base_spawn_limit += 40
		boss._base_caps[0] += 8
		boss.apply_density()

# yaw 0 looks north (-Z), PI/2 west, PI south.
func post(kind: StringName, at: Vector3, yaw: float):
	posts.append({"kind":kind,"at":at,"yaw":yaw,"body":null,"down":-1.0})

# People who stand and talk (spread > 0) or mill about (wander > 0).
func crowd(at: Vector3, count: int, spread := 1.5, wander := 0.0, crew := false):
	var g
	if crew: g = load("res://mods/southbank/crew_group.gd").new()
	elif wander>0: g = NpcGroupPoint.new()
	else: g = NpcStationaryGroup.new()
	if wander>0: g.wander_radius = wander
	else: g.spread = spread
	g.npc_count = count
	g.activate_range = 50
	g.cull_range = 45
	g.name = "Crowd%d" % city.tick()
	g.position = at
	city.district.add_child(g)
	return g

func _process(delta):
	wait -= delta
	if wait>0: return
	wait = 0.5
	var world = WorldRuntime.current
	if posts.is_empty() or !is_instance_valid(world) or !is_instance_valid(city.district) or !NetUtil.is_server(self): return
	var eyes = []
	for p in get_tree().get_nodes_in_group(&"player"): eyes.append(p.global_position)
	var made = 0
	for row in posts:
		var gap = INF
		for e in eyes: gap = minf(gap,e.distance_to(row.at))
		var body = row.body if is_instance_valid(row.body) else null
		if body and body.is_dead():
			if row.down<0: row.down = Time.get_ticks_msec()/1000.0
			if gap>40 and Time.get_ticks_msec()/1000.0-row.down>BACK_AFTER:
				body.queue_free()
				row.body = null
				row.down = -1.0
		elif body:
			if gap>FAR and !body.is_busy():
				body.queue_free()
				row.body = null
		elif gap<NEAR and made<1:
			row.body = WorldRuntime.spawn_npc(row.kind,row.at,0.0,"",CharacterLook.FEMALE_MODEL_PATH if row.kind in WOMEN else "res://assets/Characters/BaseCharacterPSX.glb",NodePath(),0.0,{"yaw":row.yaw})
			if row.body:
				row.body.post_yaw = row.yaw
				row.body.talk_owner = self
				made += 1

# The talk is ours from the first line, so the menu is there straight away.
func npc_talk_opened(npc, player) -> bool:
	npc.server_begin_talk(player,DialogueBank.random_line(npc.archetype,"greeting"),options(npc.archetype))
	return true

func options(kind) -> Array:
	var out = []
	for id in MENUS.get(kind,[]):
		var item = ItemDB.get_item(id)
		if item: out.append({"id":"sb_buy_"+id,"label":"%s  $%d" % [item.display_name,Npc.shop_price(item)]})
	out.append_array(DialogueBank.archetype(kind).get("options",[]))
	return out

func npc_option(npc, option, peer) -> bool:
	var id = String(option)
	if !id.begins_with("sb_"): return false
	var player = NetUtil.player_for_peer(peer)
	if !player: return true
	var said = ""
	if id.begins_with("sb_buy_"):
		var item = ItemDB.get_item(StringName(id.trim_prefix("sb_buy_")))
		if !item or !MENUS.get(npc.archetype,[]).has(item.id): return true
		if city.buy(player,item.id,Npc.shop_price(item)): said = THANKS.pick_random()
		else: said = "That's not enough money, friend."
	else:
		match id:
			"sb_dispatch": city.cinders.dispatch(player)
			"sb_stamp": city.cinders.stamp(player)
			"sb_collect": city.cinders.collect(player)
			"sb_deliver": city.cinders.deliver(player)
			"sb_ledger": city.cinders.ledger(player)
			"sb_bloom": city.bloom.sell(player)
			"sb_plant": city.bloom.work(player)
			"sb_penthouse": said = penthouse(peer)
		if said.is_empty(): said = DialogueBank.archetype(npc.archetype).get("replies",{}).get(id,"Alright.")
	npc._present_to(peer,said,options(npc.archetype))
	return true

func penthouse(peer) -> String:
	var why = city.api.autoload("GameState").try_buy_property(city.towers.PENT,peer)
	return "Congratulations. The keys are yours. Take the express elevator." if why.is_empty() else why
