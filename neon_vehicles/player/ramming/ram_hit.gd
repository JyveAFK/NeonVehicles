class_name RamHit
extends VehicleHit
## A hit between two vehicles that are both being driven (Ramming), where the harm is worked out already, from the weight of both. Given to
## Rider.knock or nudge like any other, VehicleWear takes fltHarm off the vehicle instead of working it out from the hardness, which here is Ramming's own (0 to 1).

## Percent of damage, before what is fitted to the vehicle and the job at hand.
var fltHarm: float = 0.0


static func of(resFeel: HitFeel, vc3Velocity: Vector3, vc3Facing: Vector3, vc3Touch: Vector3) -> RamHit:
	var objFrom: VehicleHit = VehicleHit.make(resFeel, vc3Velocity, vc3Facing, vc3Touch)
	var objOut: RamHit = RamHit.new()
	objOut.fltSpeed = objFrom.fltSpeed
	objOut.fltAngle = objFrom.fltAngle
	objOut.fltHardness = objFrom.fltHardness
	objOut.fltAfter = objFrom.fltAfter
	objOut.vc3At = objFrom.vc3At
	objOut.vc3Out = objFrom.vc3Out
	return objOut
