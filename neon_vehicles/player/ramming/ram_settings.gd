class_name RamSettings
extends Resource
## What happens when two vehicles that are both being driven ram each other (Ramming). The most a hit harms comes from HitFeel, like every other;
## how hard one is doesn't, as two that go the same way never meet as fast as one meets a wall. The values in use are in neon_vehicles/player/ramming/ram_settings.tres: open it in the Inspector to change them.

const STR_PATH: String = "res://neon_vehicles/player/ramming/ram_settings.tres"

@export_group("Harm")
## Meeting this fast is the hardest hit there is, metres a second. Below it the harm is less in step, down to none at fltLeast.
@export_range(5.0, 60.0, 0.5) var fltHardest: float = 28.0
## Each is harmed as many times more as the other is heavier than it, but never more than this, nor less than one over this.
@export_range(1.0, 20.0, 0.5) var fltWeightMost: float = 3.0
## Touches that meet slower than this are only a push, metres a second.
@export_range(0.0, 10.0, 0.1) var fltLeast: float = 2.5
## Seconds before the same two can harm each other again.
@export_range(0.0, 3.0, 0.05) var fltRest: float = 0.5

## How much of a hit a vehicle takes by its chassis (VehicleRecipe.Chassis), times the usual.
@export var pckChassisTakes: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 0.75, 0.5])

@export_group("Moving")
## The share of the speed they met with that they bounce apart with.
@export_range(0.0, 1.0, 0.05) var fltBounce: float = 0.3
## The most a hit changes the speed of either, metres a second, and the fastest it spins one, radians a second.
@export var fltKnockMost: float = 16.0
@export var fltSpinMost: float = 8.0
## One is knocked into a spin, with nobody steering for a moment, by a hit this hard (0 to 1) from another as heavy. From a heavier one it
## takes less, from a lighter one more.
@export_range(0.0, 1.0, 0.01) var fltSpinFrom: float = 0.4
## How fast a push spins it, radians a second for each metre a second.
@export var fltSpinShare: float = 0.5
## Into each other, they are pushed apart this fast for each metre, and at most this fast, metres a second.
@export var fltApart: float = 5.0
@export var fltApartMost: float = 4.0


func chassis_takes(intChassis: int) -> float:
	return pckChassisTakes[clampi(intChassis, 0, pckChassisTakes.size() - 1)]


## How many of the ram and the spikes a chassis can bear.
static func pieces(intChassis: int) -> int:
	return maxi(intChassis - VehicleRecipe.Chassis.STANDARD, 0)


static func load_shared() -> RamSettings:
	var resOut: RamSettings = load(STR_PATH) as RamSettings
	return resOut if resOut != null else RamSettings.new()
