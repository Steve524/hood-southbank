![Southbank, a second district for HOOD. In development.](docs/banner.png)

# Southbank

A free, unofficial second district for **HOOD 0.14.38**, by Steven. It has towers you can walk into, flats to look around, shops with real people behind the counter, a sunken street with a bar and tunnels below it, a crew with its own headquarters and a lot more street life.

**Still in development.** It is playable now, and more is coming. Back up your save first.

[![Southbank walkthrough](footage/southbank-walkthrough.webp)](footage/southbank-walkthrough.mp4)

[Watch the full video](footage/southbank-walkthrough.mp4) (117 seconds, 1280 x 720, no sound). It shows 2.1, before the Undertow and the new buildings.

Head past the southeast gas station and through the arch, or take the free shuttle near the starting street. Every place has an icon on the map: click one to mark it. The **Southbank** app on the phone lists them too.

| | |
| --- | --- |
| ![The Undertow, a sunken street](footage/undertow.gif) | ![The Low Water, the bar below](footage/low-water.gif) |
| ![Busy streets](footage/street.gif) | ![Southbank at night](footage/night.gif) |
| ![Canal Heights](footage/tower.gif) | ![Inside a flat](footage/flat.gif) |
| ![Last Stop cafe](footage/shop.gif) | ![Canal Walk](footage/canal.gif) |
| ![Night Bloom greenhouse](footage/garden.gif) | ![Block party](footage/party.gif) |
| ![Street market](footage/market.gif) | ![Cinders Court](footage/cinders.gif) |

![Every Southbank place on the game's map](docs/map.jpg)

## Get it

[Subscribe on the Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3864284561) once the HOOD team has approved it, or install it by hand:

## Install by hand on Windows

1. Exit HOOD. Download the [source ZIP](https://github.com/Steve524/hood-southbank/archive/refs/heads/main.zip) and extract it.
2. Copy the **southbank** folder to `%APPDATA%\Godot\app_userdata\HOOD\mods\`. Check that `mods\southbank\mod.json` is directly inside the mod folder.
3. Enable **Southbank** under MODS, review the code prompt and restart the game. Use the original downtown map. In co-op everyone needs the same version.

Back up your save before adding gameplay mods. Before removing Southbank, sell the penthouse if you own it, return to old town with your vehicle, sell any Night Bloom and finish active courier work. Disable the mod and restart. Southbank items and terrain require the mod.

## Around town

The district adds 48 blocks on a 308 × 400 metre street grid with sidewalks, traffic, parks and a canal. HOOD's original map camera spans about 313 × 256 metres. By that footprint estimate, the combined map is about 2.54 times the original.

| Destination | What to do |
| --- | --- |
| Canal Heights | Walk into the lobby, talk to Mr. Albright, then take the stairs or the elevator. Five floors with two big flats each, and a penthouse on top. |
| The Foundry Lofts | Two loft buildings with a lobby, four floors and eight flats each. |
| Flats | One flat on every tower floor is unlocked and empty. The others are locked, and people live in some of them. Tenants sleep, sit, and call the police or fight if you break in. |
| Penthouse | $48,000 from the family bank, from Mr. Albright or the planner's REAL ESTATE page, once the story opens real estate. Buying it clears the furniture so you can decorate. |
| Other buildings | 26 smaller buildings use HOOD's own furnished interiors, with stairs, flats and tenants. |
| Last Stop, Fat Slice, Blue Hour, Stacks, Sugar Rush, Pier Nine | Talk to the person behind the counter and pick from the menu. |
| Red Line | Rook hands out delivery runs. Inky stamps the manifest at The Press, Marge gives you the parcel at West Freight, and Ember pays at Cinders Court. |
| The Undertow | A sunken street on its own block, with stairs, a footbridge and market stalls. Tunnels lead from it to Cinders Court and Night Bloom. Moth sells the basics from a stall. |
| The Low Water | The bar in the west tunnel: Rattle's counter, a boxing ring, pool and slot machines. |
| Cinders Court | The crew's headquarters, a converted fire station. Each delivery pays $225 and adds 125 crew respect. At 500 respect, the next run pays $325. Harming the crew costs standing. |
| Night Bloom | A greenhouse that glows at night. Moss sells a plot for $120. Tend after 45 seconds and harvest, or wait 90 seconds. A reloaded claim starts its timer when you return. |
| Night Owl | Violet buys Night Bloom for $210, or $260 with 500 Cinders respect. Police can confiscate it. |
| Canal Walk | The last street by the water is for walking: food carts, stalls, benches and lights along the railing. |
| Block party, ball court, street market, street bar | Crowds, a DJ, food carts and fruit stalls. |
| Canal Sprint | Drive south under START and follow the numbered gates. Under 115 seconds pays $150, under 85 pays $240. Getting out ends the run. |

## Co-op

Everyone needs the same version. Tested with two players on one PC: both build the same district, and the second player walked through the Undertow and was served at the bar. In 2.1 they also finished a delivery and rode the elevator. Joining over the internet is untested. A joining player sees the buildings fill in during the first few seconds.

## Performance

Crowds are the main cost. If the streets run slowly, lower Pedestrian density in the settings.

## For modders

`southbank/mod.json` is generated: edit the names and lines in `tools/make_manifest.py` and run it. `towers.gd` builds the walk-in towers, `undertow.gd` everything below the street, `pins.gd` the map icons, `people.gd` runs the staff and crowds, and `main.gd` lays out the district.

HOOD and its game assets belong to AOZ and their respective owners. The mod loads city pieces and character models from your own installation. No extracted game assets or game scripts are included. The props, signs and murals in `southbank/assets` were made for this mod with AI tools. The preview and footage are in-game captures.
