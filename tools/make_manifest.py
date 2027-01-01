"""Writes southbank/mod.json. The staff's names and lines live here because HOOD
reads them from a constant, so they go in as a patch. Run: python -X utf8 tools/make_manifest.py"""
import json
from pathlib import Path

OUT = Path(__file__).parent.parent / "southbank" / "mod.json"

# kind: (name, clothes, height, greetings, idle lines, [(option, label)], {option: reply})
STAFF = {
    "sb_cafe": ("Dolores", "2:flannel_green,3:jeans_dark", 1.66,
        ["Sit anywhere. Coffee's fresh-ish.", "Morning. Or whatever time it is."],
        ["Last stop before the canal.", "Bus is late. Bus is always late.", "Who keeps stealing the spoons?"], [], {}),
    "sb_pizza": ("Big Sal", "3:jeans_dark", 1.84,
        ["Slice or a whole pie?", "You look like a pepperoni guy."],
        ["Oven's been on since '94.", "Pineapple? Get out.", "Order up!"], [], {}),
    "sb_bar": ("Nico", "2:suit_jacket_navy,3:suit_pants_black", 1.78,
        ["Blue Hour's open. It's always open.", "What's your poison?"],
        ["Cinders drink on credit. You don't.", "Night Run's high score is mine. Don't try.", "Last call was yesterday."], [], {}),
    "sb_burger": ("Tasha", "1:beanie,2:hoodie", 1.70,
        ["Stacks. Single, double or regret?", "Grill's hot. Talk fast."],
        ["Fries down!", "Who ordered nine patties?", "That grease is flavour."], [], {}),
    "sb_donut": ("Mae", "3:jeans_dark", 1.62,
        ["Hi honey. Chocolate or plain?", "Cops cleaned me out this morning."],
        ["Sprinkles are free. Love isn't.", "Smell that? That's rent."], [], {}),
    "sb_pier": ("Captain Lou", "1:beanie,2:trench_coat", 1.80,
        ["Fresh from the canal. Kidding. Mostly.", "Grab something cold."],
        ["Saw a shopping cart with gills once.", "Don't ask what's in the ice."], [], {}),
    "sb_cart": ("Frankie", "1:beanie,2:flannel_green", 1.76,
        ["Hot dogs! Don't ask, just eat.", "Mustard or mistakes?"],
        ["Hot dogs! Get 'em while they're legal!", "Best cart in Southbank. Only cart in Southbank."], [], {}),
    "sb_fruit": ("Rosa", "3:jeans_dark", 1.60,
        ["Touch it, you bought it.", "Good price for you."],
        ["Fresh today!", "Hands off the tomatoes!"], [], {}),
    "sb_florist": ("Violet", "2:trench_coat,8:sunglasses", 1.72,
        ["We're a flower shop. Wink.", "You bring me anything purple?"],
        ["Some flowers only sell at night.", "Close the door. The light hurts them."],
        [("sb_bloom", "Sell Night Bloom"), ("sb_florist_ask", "What are you buying?")],
        {"sb_bloom": "Pleasure. You were never here.",
         "sb_florist_ask": "Night Bloom. Moss grows it in the greenhouse one block west. I pay cash, more if the Cinders vouch for you."}),
    "sb_dispatch": ("Rook", "1:bandana,2:track_jacket_red", 1.80,
        ["Red Line dispatch. You driving or loitering?", "Got a run if you've got wheels."],
        ["Three stops, no questions.", "Press, Freight, Court. In that order."],
        [("sb_dispatch", "Take a delivery run"), ("sb_route", "How does it work?")],
        {"sb_dispatch": "Take that manifest to Inky at The Press.",
         "sb_route": "Manifest from me. Stamp at The Press. Parcel at West Freight. Hand it to Ember at Cinders Court and get paid."}),
    "sb_press": ("Inky", "2:flannel_green,3:jeans_dark", 1.69,
        ["Mind the rollers. They bite.", "Stamp, print or forge? Kidding about one."],
        ["Paper jam. Again.", "Smudge it and I start over."],
        [("sb_stamp", "Stamp my manifest")], {"sb_stamp": "Ink's wet. Marge at West Freight has the box."}),
    "sb_freight": ("Marge", "1:beanie,2:hoodie,4:boots_black", 1.73,
        ["Loading dock's for couriers.", "Got a ticket, or just lost?"],
        ["That one's ticking. Leave it.", "Lift with your knees!"],
        [("sb_collect", "Collect a parcel")], {"sb_collect": "Straight to Ember. Don't shake it."}),
    "sb_boss": ("Ember", "1:bandana,2:track_jacket_red,8:sunglasses", 1.82,
        ["You're standing in Cinders Court. Make it count.", "Talk."],
        ["Harbour Boys cross that canal, they swim back.", "Red on the door means ours."],
        [("sb_deliver", "Hand over a parcel"), ("sb_ledger", "Where do I stand?"), ("sb_who", "Who are the Cinders?")],
        {"sb_deliver": "Rook always has another run.", "sb_ledger": "Keep the runs coming and the money goes up.",
         "sb_who": "Couriers who got tired of paying the Harbour Boys. So we stopped. Now we run this side."}),
    "sb_garden": ("Moss", "1:beanie,2:flannel_green,4:boots_black", 1.74,
        ["Mind the beds.", "Night Bloom likes quiet people."],
        ["She opens after dark.", "Slow down. Plants can tell."],
        [("sb_plant", "Plant, tend or harvest ($120 a plot)"), ("sb_how", "How do I grow it?")],
        {"sb_plant": "Give her time.", "sb_how": "Buy a plot. Come back in 45 seconds to tend it or 90 to just pick it. Then take it to Violet at Night Owl."}),
    "sb_concierge": ("Mr. Albright", "2:suit_jacket_navy,3:suit_pants_navy,4:dress_shoes_brown", 1.79,
        ["Welcome to Canal Heights.", "Good evening. Resident or visitor?"],
        ["The elevator is on your right.", "Mrs. Petrov, the parrot has to go."],
        [("sb_penthouse", "Buy the penthouse ($48,000, family bank)"), ("sb_vacant", "Any empty flats?")],
        {"sb_vacant": "One on every floor. Those doors are open, have a look around. The locked ones are lived in, and the tenants bite."}),
    "sb_super": ("Dutch", "1:beanie,2:flannel_green,3:jeans_dark,4:boots_black", 1.77,
        ["Foundry Lofts. Boiler's out again.", "You here about the leak?"],
        ["Somebody's been keeping a goat on four.", "Exposed brick. Costs extra."],
        [("sb_vacant", "Any empty flats?")], {"sb_vacant": "One per floor. Door's open. Don't knock on the others."}),
    "sb_dj": ("DJ Lowtide", "8:sunglasses,2:hoodie", 1.75,
        ["Can't hear you! Good!", "Requests cost fifty. I say no for free."],
        ["Southbank, make some noise!", "This one's for the fourth floor!"], [], {}),
    "sb_racer": ("Pike", "2:bomber_jacket,3:jeans_dark,8:sunglasses", 1.76,
        ["Your car sounds sick. The bad kind.", "You here for the Sprint?"],
        ["Eighty-five seconds. That's the number.", "Brake late or go home."],
        [("sb_race", "How do I race?")],
        {"sb_race": "Drive south under START and follow the gates. Under 115 seconds pays $150. Under 85 pays $240."}),
    "sb_moth": ("Moth", "1:beanie,2:trench_coat,3:jeans_dark", 1.68,
        ["Coffee's hot. The tunnel isn't.", "You found the low road."],
        ["Everything is technically imported.", "Keep your receipt. It is also technically real."], [], {}),
    "sb_undertow_bar": ("Rattle", "2:suit_jacket_navy,3:jeans_dark", 1.79,
        ["Low Water is open. Mind the ceiling.", "You want a drink or a secret?"],
        ["No glass on the dance floor. There is no dance floor.", "The pipes knock when the city lies."], [], {}),
}


def gd(value):
    if isinstance(value, bool):
        return str(value).lower()
    if isinstance(value, dict):
        return "{%s}" % ", ".join(f"{gd(k)}: {gd(v)}" for k, v in value.items())
    if isinstance(value, (list, tuple)):
        return "[%s]" % ", ".join(gd(v) for v in value)
    return json.dumps(value, ensure_ascii=False)


rows = ""
for kind, (name, worn, height, hello, idle, options, replies) in STAFF.items():
    options = [{"id": i, "label": l} for i, l in options] + [{"id": "leave", "label": "Leave"}]
    rows += (f'\n\t&"{kind}": {{"display_name": {gd(name)}, "tint": Color.WHITE, "height": {height}, "walk_speed": 0.0,'
             f' "wander_radius": 0.0, "pinned": true, "max_health": 80.0, "look": "random", "worn": {gd(worn)},'
             f' "greeting": {gd(hello)}, "ambient": {gd(idle)}, "options": {gd(options)}, "replies": {gd(replies)}}},')

GANG = '''const GANGS := {
	&"southbank_cinders": {
		"display_name": "The Cinders", "short_name": "Cinders", "member_name": "Cinder",
		"color": Color(1.0, 0.12, 0.08), "tint": Color(0.43, 0.09, 0.08),
		"model": "res://assets/Characters/BaseCharacterPSX.glb", "look": "random",
		"worn": "1:bandana,2:bomber_jacket", "worn_tint": Color(2.1, 0.18, 0.13),
		"blurb": "Southbank couriers. Red jackets, cash on delivery.",
		"rivals": [&"harbour"], "tracks_respect": true, "hostile_on_sight": false,
		"respect_member_killed": -250, "respect_member_robbed": -100,
		"respect_contact_killed": -500, "respect_rival_killed": 0,
	},'''

manifest = {
    "id": "southbank", "name": "Southbank", "author": "Steven", "version": "3.0.1",
    "description": "A second district south of town: walk-in towers, flats to rob or buy, shops with real owners, the Undertow below the streets, the Cinders headquarters, the Night Bloom greenhouse and street races. Every place is on your map.",
    "entry": "main.gd", "kind": "gameplay", "mod_api": 1, "game_version": "0.14.38",
    "tags": ["Items", "Characters", "World"],
    "workshop_id": 3864284561,
    "patches": [
        {"script": "res://scripts/gangs/gang_catalog.gd", "find": "const GANGS := {", "replace": GANG},
        {"script": "res://scripts/npc/dialogue_bank.gd", "find": "const ARCHETYPES := {", "replace": "const ARCHETYPES := {" + rows},
        # The walkable map stopped at z 335; Southbank runs to z 617. Same start
        # corner, trimmed on the empty east side, so the grid is smaller than before.
        {"script": "res://scripts/npc/npc_nav.gd",
         "find": "Vector3(1026.0, 290.0, 448.0))", "replace": "Vector3(395.4, 290.0, 734.0))"},
    ],
}
OUT.write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n", encoding="utf8", newline="\n")
print("wrote", OUT, len(STAFF), "people")
