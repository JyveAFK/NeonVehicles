# NeonVehicles code map

A one-page guide to where things are. What each script does is in [neon_vehicles/CODEMAP.md](neon_vehicles/CODEMAP.md), which goes along with the folder into the games that use it.
The rules are in [CLAUDE.md](CLAUDE.md), the design in [neon_vehicles/docs/DESIGN.md](neon_vehicles/docs/DESIGN.md).
**Keep both current:** a PR that adds, moves, renames or repurposes a script updates them.

## How it fits together

- A recipe (`VehicleRecipe`, `neon_vehicles/kit/recipes/`) says what a vehicle is made of; `VehicleKit` makes it from the kit's parts, or your own models (`OwnModels`).
- `Rides` numbers the vehicles a player can use and `PlayerVehicles` has the details of the later ones. A controller (`neon_vehicles/player/*_controller.gd`) drives each, with the numbers of its file in `handling/`. `VehicleWear` takes its hits and burns its fuel.
- `TrafficModels` gives the vehicles for a city's traffic, and `FlyerMaker` makes up flying craft. Driving and flying those about is the city's work, not done here.
- It never names a city or a game. What a game fills in: [README.md](README.md), "Using it in a game".

| Folder | What | Change it |
| --- | --- | --- |
| `neon_vehicles/` | everything of the vehicles | here |
| `neon_shared/`, `addons/model_override/`, `tools/` | fixed copies ([code map](neon_shared/CODEMAP.md)); `parts.cfg` says which version | in [NeonShared](https://github.com/JyveAFK/NeonShared) |
| `own_vehicles/` | what you save in the vehicle editor; made the first time you save | here |

## Where to start for common jobs

- Try a vehicle: F5, the test track (`neon_vehicles/player/test/vehicle_test.tscn`). Make or change one: the vehicle editor (`neon_vehicles/kit/editor/vehicle_editor.tscn`, F6).
- How a vehicle drives, or how quickly the keys steer: its file in `neon_vehicles/player/handling/`.
- Hard landings, damage, smoke or how long a tank lasts: `neon_vehicles/player/wear_settings.tres`. How hard crashes are: `neon_shared/hits/`, in NeonShared.
- Add a vehicle to ride: the header of `neon_vehicles/player/player_vehicles.gd`.
- Add a part: `neon_vehicles/kit/kit_parts.gd` (flying craft: `kit_flyer_parts.gd`), its cost in `kit_costs.tres`, its ModelSlot in `neon_vehicles/models/vehicle_slots.tscn`.
- Add a hull or a flying part: `kit_flyer.gd` or `kit_flyer_parts.gd`, then `DIC_FITS` in `flyer_maker.gd`; run `neon_vehicles/tools/check_flyers.gd`.
- Models of your own: [neon_shared/docs/OWN_MODELS.md](neon_shared/docs/OWN_MODELS.md).
