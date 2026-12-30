# densha_gokko_n56 (Densha GOkko N56)

A **loop of rope you run in together**, for FiveM. It is the children's "let's play trains" game turned into a vehicle: the driver runs at the front, the passengers line up behind, and **the rope grows with every rider**. It has a headlight, a tail light and a metro horn, and it does up to 250 km/h.

> **Status: first version (v0.1.3).** The author tested it in the game with dolls and street NPCs as passengers, and with two real players. Not tested yet: buying it in a shop, garages, keys, three or more real players on one train, frameworks other than Qbox.

It needs OneSync. No other dependencies. With Qbox's `qbx_vehiclekeys`, the train also uses its keys and locks.

## Setup
1. Put the folder in `resources/`, **named `densha_gokko_n56`**.
2. Add `ensure densha_gokko_n56` to `server.cfg`.
3. Spawn it by its model name `densha_gokko_n56` (for example `/car densha_gokko_n56` on Qbox as an admin, or `CreateVehicle` from a script).
4. **Qbox (optional):** to let shops / garages know it, paste the entry from `install/qbx_core_vehicles.lua` into `qbx_core/shared/vehicles.lua`. You can change the price and category; use a category that your shop sells.

## How to use
| | Default key |
|---|---|
| Get on (when stopped) / get off | F |
| Drive | the same controls as a car |
| Metro horn (driver) | E |
| Lights (driver) | H |
| Lock / unlock (`qbx_vehiclekeys`) | L |

### Who can ride, who can drive
- **Passengers need no key.** Anyone can get on while the train is unlocked. A garage may hand it over locked. There is no limit on the number of riders (see `MaxRiders`).
- **Driving needs the key.** The player who spawned or bought the train has it, as with any vehicle. To let someone else drive, stand near the train and use `/givekeys <player id>` (`qbx_vehiclekeys`). Without `qbx_vehiclekeys`, anyone can drive.
- A locked train takes nobody.

### Getting off
- You can get off while moving. As with an ordinary car, you jump, tumble and may get hurt. A train without a driver rolls on until it stops.
- A passenger gets off: the rope gets shorter and the others move up.
- **The driver gets off, dies or disconnects: everyone gets off.** The rope drops to the ground and stays there. Press F to use it again. Like an ordinary car, it does not disappear with time; on Qbox, an admin can delete it with `/dv`.

Crashes, damage and fire follow the game's own rules: a hard crash can throw the driver off and hurt them.

## Settings (`config.lua`)
| Setting | Meaning |
|---|---|
| `MaxRiders` | Most riders, driver included. `0` = no limit (default) |
| `MaxSpeedKmh` / `ReverseKmh` | Top speed forwards / backwards. Default 250 / 15 |
| `BoardDistance` / `BoardSpeedKmh` | How close (m) and how slow (km/h) to get on. Default 2.0 / 5 |
| `DrawDistance` | How far away (m) the rope is drawn. Default 150 |
| `BellVolume` | Volume of the bell when someone gets on, 0 to 1. Default 0.35 |
| `TrainSound` | `false` turns the running sound off |

The other values fit the rope to the characters; leave them as they are. Messages are in Japanese when the game is in Japanese, otherwise in English (`Text`).

## Known issues
- Stopping this resource removes the trains that are out.
- **Do not restart this resource while someone is riding or while a train exists: the player's game can crash.** Get off and delete the trains, or have the players disconnect first.
- A damaged fuel tank leaks, as on any vehicle, and the train then stops.

## Rebuilding the model (optional)
The built files are already in `stream/`. To change them you need Blender 4.2 + Sollumz 2.9.x, Python with Pillow, and a command-line `xml2bin` converter built on CodeWalker.Core (not included). Set `DENSHA_BLENDER` and `DENSHA_XML2BIN`, then run `python -I -X utf8 tools/build_all.py`. `tools/make_release.py` builds the release zip. `dev/` holds test commands; it is not loaded.

## License
MIT (see `LICENSE`). Copyright (c) 2026 N.GORO & Claude.

The model, textures, bell, settings and scripts were made for this resource. The running motions, the train sounds and horn, and the smoke and fire are the game's own; they are only referenced by name and are not included.
