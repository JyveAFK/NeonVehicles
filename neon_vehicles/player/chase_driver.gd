class_name ChaseDriver
extends Node
## Drives a CarController after something that moves, over roads and open ground, and into it. It heads for where the other will be, steers round
## walls and rocks (rays), backs out when it is stuck, and after a hit drops back and then charges again, boosting. It only works the pedals and the
## wheel: what a hit does is Ramming's, and who is chased, and when it ends, is for whoever made it.
##
## Drop it in:
##   1. Make a CarController with bolPlayerControlled off and bolUseOverride on.
##   2. Add a ChaseDriver under it, call setup(car), and every physics tick tell it where the other is: follow(at, speed).
##   3. Call struck() when the two have touched. Set bolChasing off to have it roll to a stop.

## The wheel is right over when the way it wants is this far to the side, radians.
const FLT_FULL_LOCK: float = 0.55
## It aims for where the other will be by the time it gets there, but no further ahead than this, seconds.
const FLT_LEAD_MOST: float = 1.6
## It feels for walls this high over the ground, this many seconds ahead, but at least and at most this far, metres.
const FLT_FEEL_HEIGHT: float = 1.3
const FLT_FEEL_SECONDS: float = 1.1
const FLT_FEEL_LEAST: float = 7.0
const FLT_FEEL_MOST: float = 38.0
## The ways it feels, radians to the right and the left.
const ARR_FEELERS: Array[float] = [0.0, 0.28, -0.28, 0.7, -0.7]
## Slower than this for this long with the throttle open is stuck; then it backs out for this long. Metres a second, seconds.
const FLT_STUCK_SPEED: float = 2.0
const FLT_STUCK: float = 1.3
const FLT_BACK_OUT: float = 1.4
## Somebody who hardly moves, slower than this, and is too near to turn towards: it drives on until it is this far off, and turns there.
const FLT_SLOW: float = 8.0
const FLT_RUN_UP_NEAR: float = 20.0
const FLT_RUN_UP: float = 32.0
const FLT_RUN_UP_MOST: float = 3.0
## The other is behind it, further round than this (radians), with a wall on that side: it turns right about the other way, until the other is
## no further round than the second, or for this long, seconds.
const FLT_ABOUT: float = 1.4
const FLT_ABOUT_DONE: float = 0.8
const FLT_ABOUT_MOST: float = 7.0

## After a hit it drops back until it is this far off, metres, but no longer than this, seconds. Then it comes again.
var fltDropBack: float = 15.0
var fltRegroup: float = 2.0
## It keeps this far to the right of the other's path until it is near, metres, so that several don't all take the same one.
var fltAside: float = 0.0
## Nearer than this it charges: it boosts, if it points the right way. Metres.
var fltChargeFrom: float = 40.0
## Off: it lets go of everything and brakes to a stop.
var bolChasing: bool = true
## What it can't drive on, such as water: called with a scene position, returns true where it can. None: it drives on anything.
var cbIsOpen: Callable = Callable()

var nodCar: CarController
var vc3At: Vector3 = Vector3.ZERO
var vc3Speed: Vector3 = Vector3.ZERO
var fltStuck: float = 0.0
var fltBacking: float = 0.0
var fltResting: float = 0.0
## Driving on for a run-up, seconds left.
var fltRunUp: float = 0.0
var _fltTurnOut: float = 1.0
## Turning right about, away from a wall: -1 or 1 for which way, and for how much longer.
var _fltAbout: float = 1.0
var _fltAboutLeft: float = 0.0
## The way round something in front that it has picked, so that it doesn't dither: -1, 0 or 1, for this long.
var _fltRound: float = 0.0
var _fltRoundLeft: float = 0.0
var _arrThrough: Array[RID] = []
var _prmFeel: PhysicsRayQueryParameters3D


## arrThrough: what its feelers see through, such as the one it chases.
func setup(nodCarIn: CarController, arrThrough: Array[RID] = []) -> void:
	nodCar = nodCarIn
	_arrThrough = arrThrough.duplicate()
	# Before the car, which reads the pedals the same tick.
	process_physics_priority = nodCar.process_physics_priority - 1


## Where the other is now, a scene position, and how fast and which way it goes, metres a second.
func follow(vc3There: Vector3, vc3Going: Vector3) -> void:
	vc3At = vc3There
	vc3Speed = vc3Going


## They have hit each other.
func struck() -> void:
	fltResting = fltRegroup
	fltStuck = 0.0
	if fltBacking <= 0.0 and bolChasing and _level(vc3Speed).length() < FLT_SLOW and absf(nodCar.fltSpeed) < FLT_SLOW:
		# Nose to it, with no room to hit it again: straight back first.
		fltBacking = FLT_BACK_OUT
		_fltTurnOut = 0.0


func _physics_process(fltDelta: float) -> void:
	if nodCar == null or nodCar.nodBall == null or not nodCar.is_physics_processing():
		return
	_fltRoundLeft = maxf(_fltRoundLeft - fltDelta, 0.0)
	nodCar.bolBoostOverride = false
	if not bolChasing:
		nodCar.fltSteerOverride = 0.0
		nodCar.fltThrottleOverride = -signf(nodCar.fltSpeed) if absf(nodCar.fltSpeed) > 1.0 else 0.0
		return
	if fltBacking > 0.0:
		fltBacking -= fltDelta
		nodCar.fltThrottleOverride = -0.8
		nodCar.fltSteerOverride = _fltTurnOut
		return
	var vc2To: Vector2 = _aim()
	var fltTurn: float = _turn_to(vc2To)
	var fltNear: float = _level(vc3At - nodCar.global_position).length()
	if fltRunUp > 0.0:
		fltRunUp = fltRunUp - fltDelta if fltNear < FLT_RUN_UP else 0.0
		fltTurn = 0.0
	elif fltNear < FLT_RUN_UP_NEAR and absf(fltTurn) > 0.9 and _level(vc3Speed).length() < FLT_SLOW:
		fltRunUp = FLT_RUN_UP_MOST
	var fltAround: float = _round_walls(vc2To.length() if fltRunUp <= 0.0 else FLT_FEEL_MOST)
	if fltAround != 0.0 and fltRunUp <= 0.0 and _fltAboutLeft <= 0.0 and absf(fltTurn) > FLT_ABOUT and fltTurn * fltAround < 0.0:
		_fltAbout = signf(fltAround)
		_fltAboutLeft = FLT_ABOUT_MOST
	if _fltAboutLeft > 0.0:
		_fltAboutLeft = _fltAboutLeft - fltDelta if absf(fltTurn) > FLT_ABOUT_DONE else 0.0
		if fltAround == 0.0 and _fltAboutLeft > 0.0:
			fltTurn = _fltAbout * PI * 0.5
	if fltAround != 0.0:
		fltTurn = fltAround
	nodCar.fltSteerOverride = clampf(fltTurn / FLT_FULL_LOCK, -1.0, 1.0)
	var fltGas: float = 1.0
	if absf(fltTurn) > 1.2 and nodCar.fltSpeed > 9.0:
		fltGas = 0.25 # Right round: it turns tighter slower.
	if fltResting > 0.0:
		fltResting = fltResting - fltDelta if fltNear < fltDropBack else 0.0
		# No faster than lets the other draw away. One that stands still it drives on past.
		if absf(fltTurn) < 1.0 and _level(vc3Speed).length() > FLT_SLOW:
			fltGas = 0.0 if nodCar.fltSpeed < _level(vc3Speed).length() - 6.0 else -0.5
	nodCar.fltThrottleOverride = fltGas
	nodCar.bolBoostOverride = fltGas >= 1.0 and absf(fltTurn) < 0.3 and fltRunUp <= 0.0 and fltNear < fltChargeFrom
	_mind_stuck(fltDelta, fltTurn)


## From it to where it wants to be, level, metres.
func _aim() -> Vector2:
	var vc2To: Vector2 = _level(vc3At - nodCar.global_position)
	var vc2Theirs: Vector2 = _level(vc3Speed)
	var fltFar: float = vc2To.length()
	var fltPace: float = maxf(nodCar.fltMaxSpeed, 5.0)
	vc2To += vc2Theirs * minf(fltFar / fltPace, FLT_LEAD_MOST)
	if fltAside != 0.0 and fltFar > 12.0:
		var vc2Way: Vector2 = vc2Theirs.normalized() if vc2Theirs.length() > 3.0 else vc2To.normalized()
		vc2To += Vector2(-vc2Way.y, vc2Way.x) * fltAside * clampf((fltFar - 12.0) / 25.0, 0.0, 1.0)
	return vc2To


## How far it has to turn to go that way, radians, right is positive.
func _turn_to(vc2To: Vector2) -> float:
	var vc2Nose: Vector2 = Vector2(-sin(nodCar.fltHeading), -cos(nodCar.fltHeading))
	return vc2Nose.angle_to(vc2To) if vc2To.length() > 0.5 else 0.0


## Something in the way, nearer than the other: how far to turn to get round it, or 0.
func _round_walls(fltFar: float) -> float:
	var fltReach: float = minf(clampf(absf(nodCar.fltSpeed) * FLT_FEEL_SECONDS, FLT_FEEL_LEAST, FLT_FEEL_MOST), fltFar - 3.0)
	if fltReach < 3.0:
		_fltRoundLeft = 0.0
		return 0.0
	var arrFree: Array[float] = []
	for fltWay: float in ARR_FEELERS:
		arrFree.append(_free(fltWay, fltReach * (1.0 if absf(fltWay) < 0.5 else 0.6)))
	if minf(arrFree[0], minf(arrFree[1], arrFree[2])) >= 1.0:
		return 0.0
	if _fltRoundLeft <= 0.0:
		var fltRight: float = arrFree[1] + arrFree[3]
		var fltLeft: float = arrFree[2] + arrFree[4]
		_fltRound = 1.0 if fltRight > fltLeft else -1.0 if fltLeft > fltRight else signf(_turn_to(_level(vc3At - nodCar.global_position)))
		if _fltRound == 0.0:
			_fltRound = 1.0
	_fltRoundLeft = 0.5
	return _fltRound * lerpf(1.0, 0.25, minf(arrFree[0], minf(arrFree[1], arrFree[2])))


## The share of fltReach that is clear that way.
func _free(fltWay: float, fltReach: float) -> float:
	var vc3Way: Vector3 = (-nodCar.global_basis.z).rotated(nodCar.global_basis.y.normalized(), -fltWay)
	var vc3From: Vector3 = nodCar.global_position + nodCar.global_basis.y * FLT_FEEL_HEIGHT
	if _prmFeel == null:
		_arrThrough.append(nodCar.nodBall.get_rid())
		_prmFeel = PhysicsRayQueryParameters3D.create(vc3From, vc3From, nodCar.intGroundMask, _arrThrough)
	_prmFeel.from = vc3From
	_prmFeel.to = vc3From + vc3Way * fltReach
	var dicHit: Dictionary = nodCar.get_world_3d().direct_space_state.intersect_ray(_prmFeel)
	# A slope isn't a wall.
	if not dicHit.is_empty() and absf((dicHit["normal"] as Vector3).y) < 0.6:
		return vc3From.distance_to(dicHit["position"]) / fltReach
	if cbIsOpen.is_valid() and absf(fltWay) < 0.5 and not cbIsOpen.call(vc3From + vc3Way * fltReach * 0.7):
		return 0.5
	return 1.0


func _mind_stuck(fltDelta: float, fltTurn: float) -> void:
	fltStuck = fltStuck + fltDelta if absf(nodCar.fltSpeed) < FLT_STUCK_SPEED and nodCar.bolGrounded and not nodCar.is_knocked() else 0.0
	if fltStuck < FLT_STUCK:
		return
	fltStuck = 0.0
	fltBacking = FLT_BACK_OUT
	# Backwards the nose goes the other way.
	_fltTurnOut = -1.0 if fltTurn > 0.0 else 1.0


static func _level(vc3Of: Vector3) -> Vector2:
	return Vector2(vc3Of.x, vc3Of.z)
