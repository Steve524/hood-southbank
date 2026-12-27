# Southbank

A free, unofficial gameplay expansion for **HOOD 0.14.38** by Steven. Head past the southeast gas station and through the Southbank arch, or take the free shuttle near the starting street. Open **Southbank** on the phone and tap any destination for a map marker.

[![Southbank walkthrough](footage/southbank-walkthrough.webp)](footage/southbank-walkthrough.mp4)

Click the clip for the full 1280 × 720 video.

## Install on Windows

1. Exit HOOD. Download the [source ZIP](https://github.com/Steve524/hood-southbank/archive/refs/heads/main.zip) and extract it.
2. Copy the **southbank** folder to `%APPDATA%\Godot\app_userdata\HOOD\mods\`. Check that `mods\southbank\mod.json` is directly inside the mod folder.
3. Enable **Southbank** under MODS, review the code prompt and restart the game. Use the original downtown map. In co-op everyone needs the same version.

Back up your save before adding gameplay mods. Before removing Southbank, sell the penthouse if you own it, return to old town with your vehicle, sell any Night Bloom and finish active courier work. Disable the mod and restart. Southbank items and terrain require the mod.

## Around town

The district adds 48 blocks on a 308 × 400 metre street grid with sidewalks, traffic, parks and a canal. HOOD's original map camera spans about 313 × 256 metres. By that footprint estimate, the combined map is about 2.54 times the original.

| Destination | What to do |
| --- | --- |
| Canal Heights | Walk into the lobby, talk to Mr. Albright, then take the stairs or the elevator. Five floors with four flats each, and a penthouse on top. |
| The Foundry Lofts | Two loft buildings with a lobby, four floors and sixteen flats each. |
| Flats | One flat on every tower floor is unlocked and empty. The others are locked, and people live in some of them. Tenants sleep, sit, and call the police or fight if you break in. |
| Penthouse | $48,000 from the family bank, from Mr. Albright or the planner's REAL ESTATE page, once the story opens real estate. Buying it clears the furniture so you can decorate. |
| Other buildings | 26 smaller buildings use HOOD's own furnished interiors, with stairs, flats and tenants. |
| Last Stop, Fat Slice, Blue Hour, Stacks, Sugar Rush, Pier Nine | Talk to the person behind the counter and pick from the menu. |
| Red Line | Rook hands out delivery runs. Inky stamps the manifest at The Press, Marge gives you the parcel at West Freight, and Ember pays at Cinders Court. |
| Cinders Court | Each delivery pays $225 and adds 125 crew respect. At 500 respect, the next run pays $325. Harming the crew costs standing. |
| Night Bloom garden | Moss sells a plot for $120. Tend after 45 seconds and harvest, or wait 90 seconds. A reloaded claim starts its timer when you return. |
| Night Owl | Violet buys Night Bloom for $210, or $260 with 500 Cinders respect. Police can confiscate it. |
| Block party, ball court, street market, street bar | Crowds, a DJ, food carts and fruit stalls. |
| Canal Sprint | Drive south under START and follow the numbered gates. Under 115 seconds pays $150, under 85 pays $240. Getting out ends the run. |

## Co-op

Everyone needs the same version. Tested with two players on one PC: both build the same district, and the second player bought coffee and rode the elevator. Joining over the internet is untested. A joining player sees the buildings fill in during the first few seconds.

## Performance

Crowds are the main cost. If the streets run slowly, lower Pedestrian density in the settings.

## Footage

- [Full walkthrough](footage/southbank-walkthrough.mp4)
- [Canal Heights lobby](footage/1-canal-heights-lobby.mp4)
- [Inside a flat](footage/2-apartment.mp4)
- [Penthouse](footage/3-penthouse.mp4)
- [Last Stop cafe](footage/4-last-stop-cafe.mp4)
- [Block party](footage/5-block-party.mp4)
- [Street market](footage/6-street-market.mp4)
- [Cinders Court](footage/7-cinders-court.mp4)

## For modders

`southbank/mod.json` is generated: edit the names and lines in `tools/make_manifest.py` and run it. `towers.gd` builds the walk-in towers, `people.gd` runs the staff and crowds, and `main.gd` lays out the district.

HOOD and its game assets belong to AOZ and their respective owners. The mod loads city pieces and character models from your own installation. No extracted game assets or game scripts are included. The props, signs and murals in `southbank/assets` were made for this mod with AI tools. The preview and footage are in-game captures.
