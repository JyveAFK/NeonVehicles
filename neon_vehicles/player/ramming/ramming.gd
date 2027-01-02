class_name Ramming
extends RefCounted
## Two vehicles, both being driven, that run into each other: whether they touch, how hard, what it does to the speed of each and how much it
## harms each. Only sums, with no physics bodies: whoever has the two gives their outlines and speeds as a Party each, and does to them what the
## Blow says. The heavier one is moved and harmed less. What is on the side it is touched on decides the rest: how much that side harms the other
## (Party.fltGives...) and how much it takes itself (fltTakes...).
##
## Drop it in: make a Party of each every physics tick, keep them from colliding in the physics, and call meet().

enum Flank { FRONT, SIDE, BACK }


## One of the two, level: x is the scene's x and y its z.
class Party:
	extends RefCounted
	var vc2At: Vector2 = Vector2.ZERO
	## The way its nose points, of length 1.
	var vc2Nose: Vector2 = Vector2(0.0, -1.0)
	var vc2Speed: Vector2 = Vector2.ZERO
	## The height of its own origin, metres.
	var fltHeight: float = 0.0
	## As Rides.shapes_of gives them.
	var arrShapes: Array[Array] = []
	## Half its width and length, metres.
	var vc2Half: Vector2 = Vector2(1.0, 2.1)
	## Kilograms.
	var fltWeight: float = 1300.0
	## How much its front, its sides and its back harm what it hits, and how much of a hit there each takes: times the usual.
	var fltGivesFront: float = 1.0
	var fltGivesSide: float = 1.0
	var fltGivesBack: float = 1.0
	var fltTakesFront: float = 1.0
	var fltTakesSide: float = 1.0
	var fltTakesBack: float = 1.0

	## As a body in the scene stands and moves.
	static func of(nodBody: Node3D, vc3Speed: Vector3, arrOutlines: Array[Array], vc2HalfSize: Vector2, fltKilos: float) -> Party:
		var objOut: Party = Party.new()
		objOut.vc2At = Vector2(nodBody.global_position.x, nodBody.global_position.z)
		objOut.vc2Nose = Vector2(-nodBody.global_basis.z.x, -nodBody.global_basis.z.z).normalized()
		objOut.vc2Speed = Vector2(vc3Speed.x, vc3Speed.z)
		objOut.fltHeight = nodBody.global_position.y
		objOut.arrShapes = arrOutlines
		objOut.vc2Half = vc2HalfSize
		objOut.fltWeight = fltKilos
		return objOut

	func right() -> Vector2:
		return Vector2(-vc2Nose.y, vc2Nose.x)

	func frame() -> Transform2D:
		return Transform2D(right(), -vc2Nose, vc2At)

	## Which side of it a spot is on.
	func side_of(vc2Spot: Vector2) -> Flank:
		var fltAhead: float = (vc2Spot - vc2At).dot(vc2Nose) / maxf(vc2Half.y, 0.1)
		var fltAside: float = absf((vc2Spot - vc2At).dot(right())) / maxf(vc2Half.x, 0.1)
		# A corner of the nose is still the nose.
		if fltAhead > 0.72 or (fltAhead > 0.0 and fltAhead >= fltAside):
			return Flank.FRONT
		return Flank.BACK if -fltAhead > fltAside else Flank.SIDE

	func gives(intSide: Flank) -> float:
		return fltGivesFront if intSide == Flank.FRONT else fltGivesSide if intSide == Flank.SIDE else fltGivesBack

	func takes(intSide: Flank) -> float:
		return fltTakesFront if intSide == Flank.FRONT else fltTakesSide if intSide == Flank.SIDE else fltTakesBack


## What comes of it, for the first (A) and the second (B).
class Blow:
	extends RefCounted
	## Where they touch, and the way out of B into A.
	var vc2Touch: Vector2 = Vector2.ZERO
	var vc2Out: Vector2 = Vector2.ZERO
	## How deep they are in each other, metres, and how fast they meet, metres a second (below 0 they part).
	var fltDeep: float = 0.0
	var fltMeet: float = 0.0
	## Hard enough to harm: otherwise it is a push and no more.
	var bolHit: bool = false
	## So hard that it spins, with nobody steering for a moment: the lighter one sooner.
	var bolKnocksA: bool = false
	var bolKnocksB: bool = false
	## The sides they touch on.
	var intSideA: Flank = Flank.FRONT
	var intSideB: Flank = Flank.FRONT
	## What it changes their speeds by, and how fast it spins them (left is positive).
	var vc3ChangeA: Vector3 = Vector3.ZERO
	var vc3ChangeB: Vector3 = Vector3.ZERO
	var fltSpinA: float = 0.0
	var fltSpinB: float = 0.0
	## Percent of damage.
	var fltHarmA: float = 0.0
	var fltHarmB: float = 0.0
	## As each of them would report it.
	var objHitA: RamHit = null
	var objHitB: RamHit = null


## What happens between them now, or null if they don't touch.
static func meet(objA: Party, objB: Party, resFeel: HitFeel, resSettings: RamSettings) -> Blow:
	var fltFar: float = objA.vc2Half.length() + objB.vc2Half.length() + 2.0
	if objA.vc2At.distance_squared_to(objB.vc2At) > fltFar * fltFar:
		return null
	for arrA: Array in objA.arrShapes:
		for arrB: Array in objB.arrShapes:
			if objA.fltHeight + float(arrA[1]) > objB.fltHeight + float(arrB[2]) or objB.fltHeight + float(arrB[1]) > objA.fltHeight + float(arrA[2]):
				continue
			var objBlow: Blow = _touch(objA.frame() * (arrA[0] as PackedVector2Array), objB.frame() * (arrB[0] as PackedVector2Array), objA.vc2At - objB.vc2At)
			if objBlow != null:
				_judge(objBlow, objA, objB, resFeel, resSettings)
				return objBlow
	return null


## How hard a hit is that meets this fast, 0 to 1.
static func hardness(fltMeet: float, resSettings: RamSettings) -> float:
	return clampf((fltMeet - resSettings.fltLeast) / maxf(resSettings.fltHardest - resSettings.fltLeast, 0.1), 0.0, 1.0)


## Percent of damage from a hit this hard (0 to 1): to one of fltOwn kilograms from one of fltOther.
static func harm(fltHardness: float, fltOwn: float, fltOther: float, resFeel: HitFeel, resSettings: RamSettings) -> float:
	var fltTimes: float = clampf(fltOther / maxf(fltOwn, 1.0), 1.0 / resSettings.fltWeightMost, resSettings.fltWeightMost)
	return resFeel.fltDamageMost * fltHardness * fltTimes


## Whether two outlines overlap, and the shortest way out. vc2Apart: from B's middle to A's.
static func _touch(pckA: PackedVector2Array, pckB: PackedVector2Array, vc2Apart: Vector2) -> Blow:
	var arrOver: Array[PackedVector2Array] = Geometry2D.intersect_polygons(pckA, pckB)
	if arrOver.is_empty():
		return null
	var objBlow: Blow = Blow.new()
	objBlow.fltDeep = INF
	for pckOf: PackedVector2Array in [Geometry2D.convex_hull(pckA), Geometry2D.convex_hull(pckB)] as Array[PackedVector2Array]:
		for intI: int in range(pckOf.size() - 1):
			var vc2Edge: Vector2 = pckOf[intI + 1] - pckOf[intI]
			if vc2Edge.length_squared() < 0.0001:
				continue
			var vc2Way: Vector2 = vc2Edge.orthogonal().normalized()
			if vc2Way.dot(vc2Apart) < 0.0:
				vc2Way = -vc2Way
			var fltDeep: float = _reach(pckB, vc2Way) + _reach(pckA, -vc2Way)
			if fltDeep < objBlow.fltDeep:
				objBlow.fltDeep = fltDeep
				objBlow.vc2Out = vc2Way
	for vc2P: Vector2 in arrOver[0]:
		objBlow.vc2Touch += vc2P / float(arrOver[0].size())
	return objBlow


static func _reach(pckOf: PackedVector2Array, vc2Way: Vector2) -> float:
	var fltMost: float = -INF
	for vc2P: Vector2 in pckOf:
		fltMost = maxf(fltMost, vc2P.dot(vc2Way))
	return fltMost


static func _judge(objBlow: Blow, objA: Party, objB: Party, resFeel: HitFeel, resSettings: RamSettings) -> void:
	# The lighter one has the most of it.
	var fltShareA: float = objB.fltWeight / (objA.fltWeight + objB.fltWeight)
	var vc2Against: Vector2 = objA.vc2Speed - objB.vc2Speed
	objBlow.fltMeet = -vc2Against.dot(objBlow.vc2Out)
	objBlow.intSideA = objA.side_of(objBlow.vc2Touch)
	objBlow.intSideB = objB.side_of(objBlow.vc2Touch)
	var fltApart: float = minf(objBlow.fltDeep * resSettings.fltApart, resSettings.fltApartMost)
	# Part at least this fast: as they bounce, or out of each other.
	var fltPush: float = maxf(objBlow.fltMeet, 0.0) + maxf(objBlow.fltMeet * resSettings.fltBounce, fltApart + minf(objBlow.fltMeet, 0.0))
	fltPush = maxf(fltPush, 0.0)
	var vc3Out: Vector3 = Vector3(objBlow.vc2Out.x, 0.0, objBlow.vc2Out.y)
	objBlow.vc3ChangeA = vc3Out * minf(fltPush * fltShareA, resSettings.fltKnockMost)
	objBlow.vc3ChangeB = -vc3Out * minf(fltPush * (1.0 - fltShareA), resSettings.fltKnockMost)
	objBlow.bolHit = objBlow.fltMeet >= resSettings.fltLeast
	if not objBlow.bolHit:
		return
	var vc3Touch: Vector3 = Vector3(objBlow.vc2Touch.x, (objA.fltHeight + objB.fltHeight) * 0.5 + 0.6, objBlow.vc2Touch.y)
	objBlow.objHitA = RamHit.of(resFeel, Vector3(vc2Against.x, 0.0, vc2Against.y), vc3Out, vc3Touch)
	objBlow.objHitB = RamHit.of(resFeel, Vector3(-vc2Against.x, 0.0, -vc2Against.y), -vc3Out, vc3Touch)
	var fltHard: float = hardness(objBlow.fltMeet, resSettings)
	objBlow.objHitA.fltHardness = fltHard
	objBlow.objHitB.fltHardness = fltHard
	objBlow.fltHarmA = harm(fltHard, objA.fltWeight, objB.fltWeight, resFeel, resSettings) * objB.gives(objBlow.intSideB) * objA.takes(objBlow.intSideA)
	objBlow.fltHarmB = harm(fltHard, objB.fltWeight, objA.fltWeight, resFeel, resSettings) * objA.gives(objBlow.intSideA) * objB.takes(objBlow.intSideB)
	objBlow.objHitA.fltHarm = objBlow.fltHarmA
	objBlow.objHitB.fltHarm = objBlow.fltHarmB
	objBlow.bolKnocksA = fltHard * fltShareA * 2.0 >= resSettings.fltSpinFrom
	objBlow.bolKnocksB = fltHard * (1.0 - fltShareA) * 2.0 >= resSettings.fltSpinFrom
	if objBlow.bolKnocksA:
		objBlow.fltSpinA = _spin(objBlow.vc2Touch - objA.vc2At, objBlow.vc2Out, objBlow.fltMeet * fltShareA, resSettings)
	if objBlow.bolKnocksB:
		objBlow.fltSpinB = _spin(objBlow.vc2Touch - objB.vc2At, -objBlow.vc2Out, objBlow.fltMeet * (1.0 - fltShareA), resSettings)


## How fast a push at vc2At from the middle spins it, radians a second. One right through the middle doesn't.
static func _spin(vc2At: Vector2, vc2Push: Vector2, fltPush: float, resSettings: RamSettings) -> float:
	return clampf(vc2Push.cross(vc2At) * fltPush * resSettings.fltSpinShare, -resSettings.fltSpinMost, resSettings.fltSpinMost)
