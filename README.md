# Neon Vehicles

Ground and flying vehicles for Godot 4.8: handling, a kit of swappable parts, a vehicle editor, ready-made vehicles, and hits and damage. Games pick the ones they want to use.

Moved here from [BubbleCity](https://github.com/JyveAFK/BubbleCity) on 2027-01-01; its history up to then is there.

## Trying it

Open the project in Godot.

- **F5**: the test track (`neon_vehicles/player/test/vehicle_test.tscn`). 1 to 5, 8, 9, 0 and - change vehicle, Page Down goes through all of them.
- **The vehicle editor**: open `neon_vehicles/kit/editor/vehicle_editor.tscn` and press F6. How to use it: [VEHICLE_EDITOR.md](neon_vehicles/docs/VEHICLE_EDITOR.md).
- **Models of your own**: [OWN_MODELS.md](neon_shared/docs/OWN_MODELS.md).

## What is where

- `neon_vehicles/`: everything. What each file does: [neon_vehicles/CODEMAP.md](neon_vehicles/CODEMAP.md).
- `neon_shared/`, `addons/model_override/`, `tools/`: a fixed copy of [NeonShared](https://github.com/JyveAFK/NeonShared). Change it there, not here.
- `own_vehicles/`: what you save in the editor. It belongs to the project you save it in.

## Using it in a game

Copy `neon_vehicles/`, and NeonShared's two folders, to the same paths in the game, and list them in `parts.cfg`; [NeonShared](https://github.com/JyveAFK/NeonShared) says how. The
game then chooses which vehicles it uses, and fills in what the vehicles ask of it: `WreckRules.resNow` (what wrecking things does) and `VehicleEditor.cbIsSold` (which ones are for sale).
