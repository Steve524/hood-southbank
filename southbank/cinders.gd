extends Node

const CREW := &"southbank_cinders"
const SLIP := &"sb_red_slip"
const TAG := &"sb_red_tag"
const PARCEL := &"sb_red_parcel"
var gangs
var cash
var rooms: Array[AABB] = []

func setup(hood, mod):
	gangs = hood.autoload("Gangs")
	cash = hood.autoload("GameState")
	for pair in [[SLIP,"Red Line manifest"],[TAG,"Stamped freight ticket"],[PARCEL,"Cinders parcel"]]:
		hood.items.create(pair[0], {"display_name":pair[1],"illegal":true,
			"tint":Color("c12f39") if pair[0]!=TAG else Color("f0ad51"),
			"icon_shape":ItemData.IconShape.DIAMOND if pair[0]==TAG else ItemData.IconShape.SQUARE,
			"mesh_size":Vector3(0.25,0.16 if pair[0]==PARCEL else 0.02,0.2),
			"description":"Cinders freight. Follow the delivery route posted at Cinders Court.",
			"max_stack":1,"buy_price":0},mod.id)

func place(_world, p):
	var hq = load("res://mods/southbank/cinders_hq.gd").new()
	rooms.clear()
	rooms.append(AABB(p+Vector3(-14,0,-4),Vector3(22,6.5,17)))
	await hq.build(get_parent(),p)

func tell(player, line):
	player._toast_owner(line,UIManager.ToastKind.INFO)

func ledger(player):
	tell(player,"Cinders  /  %d respect. $325 per run at 500. Start at Red Line." % gangs.respect(CREW))

func dispatch(player):
	for id in [SLIP,TAG,PARCEL]:
		if player.inventory.count_of(id)>0:
			tell(player,"Finish your run first. Check the route at Cinders Court.")
			return
	WorldRuntime.give_or_drop(player,SLIP,1)
	tell(player,"Get this stamped at The Press. Use Southbank on your phone.")

func stamp(player):
	if player.inventory.remove(SLIP,1):
		WorldRuntime.give_or_drop(player,TAG,1)
		tell(player,"Stamped. Collect your parcel at West Freight.")
	else: tell(player,"Bring a manifest from Red Line.")

func collect(player):
	if player.inventory.remove(TAG,1):
		WorldRuntime.give_or_drop(player,PARCEL,1)
		tell(player,"Take the parcel back to Cinders Court.")
	else: tell(player,"Bring a stamped ticket from The Press.")

func deliver(player):
	if !player.inventory.remove(PARCEL,1):
		ledger(player)
		return
	var reward = 325 if gangs.respect(CREW)>=500 else 225
	cash.add_money(reward,player)
	gangs.add_respect(CREW,125)
	tell(player,"Delivered. $%d  /  +125 Cinders respect" % reward)
