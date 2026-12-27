extends Node

const CREW := &"southbank_cinders"
const SLIP := &"sb_red_slip"
const TAG := &"sb_red_tag"
const PARCEL := &"sb_red_parcel"
var gangs
var cash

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

func station(key, at):
	var city = get_parent()
	match key:
		"dispatch":
			city.interact(at,"Red Line","Take manifest",dispatch)
			return "01    /    PICK UP  >  THE PRESS"
		"print":
			city.interact(at,"The Press","Stamp manifest",stamp)
			return "02    /    STAMP  >  WEST FREIGHT"
		_:
			city.interact(at,"West Freight","Collect parcel",collect)
			return "03    /    RETURN TO CINDERS COURT"

func place(world, p):
	var city = get_parent()
	var red = "b22829"
	city.box(p,Vector3(22,0.08,22),"dt_pave",false)
	for x in [-8,8]:
		city.box(p+Vector3(x,0.06,0),Vector3(0.25,0.025,21),red,false)
		city.box(p+Vector3(x,0.06,7),Vector3(5,0.025,0.25),red,false)
	for s in [-1,1]:
		city.box(p+Vector3(10.8*s,0.55,0),Vector3(0.4,1.1,22),"dt_kerb")
		city.box(p+Vector3(6.5*s,0.55,-10.8),Vector3(8.8,1.1,0.4),red)
		city.box(p+Vector3(5*s,1.7,5),Vector3(0.25,3.4,0.25),red)
		city.piece("Props/Pallet",p+Vector3(7*s,0,6))
		city.piece("Props/TrashBag",p+Vector3(8*s,0,7))
		city.piece("ShopProps/CafeTable",p+Vector3(7*s,0,-4))
	city.box(p+Vector3(0,3.6,5),Vector3(11,0.3,5),red)
	city.box(p+Vector3(0,3.5,2.5),Vector3(11,1,0.2),red)
	city.sign_at(p+Vector3(0,3.5,2.38),"THE CINDERS","fffaf0")
	city.box(p+Vector3(0,1.5,7),Vector3(10,3,0.25),"261d20")
	city.sign_at(p+Vector3(0,2.1,6.85),"RED LINE   >   THE PRESS   >   WEST FREIGHT\nRETURN HERE FOR CASH + RESPECT","ffcb96",0.006)
	city.piece("ShopProps/PrepTable",p+Vector3(0,0,4))
	city.box(p+Vector3(0,1.5,4),Vector3(0.7,0.4,0.5),red)
	city.interact(p+Vector3(0,1.3,3.5),"Cinders Court","Turn in parcel",deliver)
	city.box(p+Vector3(-5,1,-7),Vector3(2,2,0.3),"261d20")
	city.sign_at(p+Vector3(-5,1.45,-7.17),"LEDGER","ffcb96",0.006)
	city.interact(p+Vector3(-5,1.25,-7.4),"Crew ledger","Check standing",ledger)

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
