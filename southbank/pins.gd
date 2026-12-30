extends Node

# Southbank's places on the game's own map and compass.
var city
static var _catalog_registered := false

const NEAR := 18.0
const FAR := 65.0
# The closest the map camera may fly: above the roofs here, and above the 120 m
# main tower next to it. The old town keeps its own limit.
const ROOFS := 60.0
const TOWER := 145.0
var rig
var normal := 0.0

const SHOP_GLYPHS := {
	"FAT SLICE": [&"pizza", "pizza_slice"],
	"LAST STOP": [&"shop", "coffee"],
	"RED LINE": [&"jobs", "job_van"],
	"BLUE HOUR": [&"shop", "soda_can"],
	"NIGHT OWL": [&"leaf", ""],
	"STACKS": [&"shop", "burger"],
	"SUGAR RUSH": [&"shop", "donut_chocolate"],
	"THE PRESS": [&"news", ""],
	"WEST FREIGHT": [&"box", ""],
	"PIER NINE": [&"shop", "steak_cooked"],
}

const PLACES := [
	["sb_cinders_hq", "southbank_pin_cinders_hq", "Cinders HQ", "Cinders headquarters", "ef4f45", &"crew", "", Vector3(73, 0.2, 344)],
	["sb_night_bloom", "southbank_pin_night_bloom", "Night Bloom", "Night Bloom garden", "b65bd4", &"leaf", "", Vector3(-23, 0.2, 392)],
	["sb_undertow", "southbank_pin_undertow", "The Undertow", "Underground club", "38b7c7", &"lifebuoy", "", Vector3(73, 0.2, 392)],
	["sb_undertow_tunnel_cinders", "southbank_pin_undertow_tunnel_cinders", "Undertow tunnel", "Tunnel entrance", "4e9fd1", &"key", "", Vector3(84.5, 0.2, 350.5)],
	["sb_undertow_tunnel_bloom", "southbank_pin_undertow_tunnel_bloom", "Undertow tunnel", "Tunnel entrance", "4e9fd1", &"key", "", Vector3(-11.5, 0.2, 398.5)],
	["sb_canal_heights", "southbank_pin_canal_heights", "Canal Heights", "Tower apartments", "d6a85c", &"buildings", "", Vector3(25, 0.2, 460)],
	["sb_foundry_lofts", "southbank_pin_foundry_lofts", "Foundry Lofts", "Foundry apartments", "cc7651", &"block", "", Vector3(-23, 0.2, 328)],
	["sb_foundry_south", "southbank_pin_foundry_south", "South Foundry", "Foundry apartments", "cc7651", &"block", "", Vector3(-23, 0.2, 572)],
	["sb_canal_sprint", "southbank_pin_canal_sprint", "Canal Sprint", "Street race", "9bd44d", &"crosshair", "", Vector3(1, 0.2, 292)],
	["sb_shuttle_old_town", "southbank_pin_shuttle_old_town", "Old Town shuttle", "Shuttle stop", "e6d36b", &"taxi", "job_taxi", Vector3(17, 0.2, 58)],
	["sb_shuttle_southbank", "southbank_pin_shuttle_southbank", "Southbank shuttle", "Shuttle stop", "e6d36b", &"taxi", "job_taxi", Vector3(133, 0.2, 233)],
	["sb_block_party", "southbank_pin_block_party", "Block party", "Park event", "ed6e9a", &"music", "", Vector3(121, 0.2, 296)],
	["sb_ball_court", "southbank_pin_ball_court", "Ball court", "Basketball court", "e0a44e", &"star", "", Vector3(-119, 0.2, 392)],
	["sb_street_market", "southbank_pin_street_market", "Street market", "Market stalls", "e7b74e", &"bag", "", Vector3(121, 0.2, 488)],
	["sb_street_bar", "southbank_pin_street_bar", "Street bar", "Street bar", "d6784d", &"cash", "", Vector3(-23, 0.2, 296)],
	["sb_fountain_north", "southbank_pin_fountain_north", "Fountain park", "Fountain park", "55b987", &"leaf", "", Vector3(73, 0.2, 248)],
	["sb_fountain_south", "southbank_pin_fountain_south", "Fountain park", "Fountain park", "55b987", &"leaf", "", Vector3(25, 0.2, 584)],
	["sb_canal_walk", "southbank_pin_canal_walk", "Canal Walk", "Canal promenade", "4e9fd1", &"map", "", Vector3(1, 0.2, 609)],
]

func setup(main):
	city = main
	_add_phone_stops()
	_register_catalog()

func _process(_delta):
	var now = WorldMapRig.current
	if !is_instance_valid(now) or !is_instance_valid(city.district): return
	if now!=rig:
		rig = now
		normal = rig.zoom_min
	var me = city.api.player()
	if !rig.is_active() and !is_instance_valid(me): return
	var at = rig._target if rig.is_active() else me.global_position
	var low = normal
	if at.z>214: low = maxf(low,ROOFS)
	if Vector2(at.x-25,at.z-440).length()<75: low = maxf(low,TOWER)
	rig.zoom_min = low

func place():
	if !is_instance_valid(city) or !is_instance_valid(city.district):
		return
	# These anchors are deliberately not NPCs. NPCs stream around the player and
	# would make map pins appear and disappear. Names and order stay fixed for co-op.
	for shop in city.SHOPS:
		var key := String(shop[1]).to_lower().replace(" ", "_")
		_add_anchor("sb_shop_" + key, "southbank_pin_shop_" + key, shop[1], "Southbank shop",
			shop[2], SHOP_GLYPHS.get(shop[1], [&"shop", ""])[0], city.center(shop[0]) + Vector3(0, 0.2, -14))
	for row in PLACES:
		_add_anchor(row[0], row[1], row[2], row[3], row[4], row[5], row[7])


func _add_phone_stops():
	# Use the place names on the map so the phone does not show duplicate aliases.
	city.stops.erase("Cinders Court")
	city.stops.erase("Night Bloom garden")
	city.stops["Cinders HQ"] = city.center(16)
	city.stops["Night Bloom"] = city.center(20)
	city.stops["The Undertow"] = city.center(22)
	city.stops["South Foundry"] = city.center(44)
	city.stops["Fountain park north"] = city.center(4)
	city.stops["Fountain park south"] = city.center(45)
	city.stops["Canal Walk"] = Vector3(1, 0.12, 609)


func _register_catalog():
	if _catalog_registered:
		return
	_catalog_registered = true
	for shop in city.SHOPS:
		var key := String(shop[1]).to_lower().replace(" ", "_")
		var look: Array = SHOP_GLYPHS.get(shop[1], [&"shop", ""])
		_register_source("sb_shop_" + key, "southbank_pin_shop_" + key, shop[1], "Southbank shop", shop[2], look[0], look[1])
	for row in PLACES:
		_register_source(row[0], row[1], row[2], row[3], row[4], row[5], row[6])


func _register_source(id: String, group: String, title: String, label: String, color_hex: String,
		glyph: StringName, item: String):
	var source := {
		"id": StringName(id), "group": StringName(group), "color": Color(color_hex),
		"title": title, "label": label, "near": NEAR, "far": FAR,
	}
	if !glyph.is_empty():
		source["glyph"] = glyph
	var icon := _item_icon(item)
	if !icon.is_empty():
		source["icon"] = icon
	CompassCatalog.register(source)


func _item_icon(item: String) -> String:
	if item.is_empty():
		return ""
	var path := "res://assets/UI/Item_Icons/%s.png" % item
	return path if ResourceLoader.exists(path) else ""


func _add_anchor(id: String, group: String, title: String, label: String, color_hex: String,
		glyph: StringName, at: Vector3):
	var anchor := Node3D.new()
	anchor.name = id
	anchor.add_to_group(StringName(group))
	anchor.set_meta(&"southbank_place", true)
	anchor.position = at
	city.district.add_child(anchor)
