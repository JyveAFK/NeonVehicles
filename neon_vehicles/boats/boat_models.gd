class_name BoatModels
extends Shapes
## Boats for the background (Jyve, 2027-01-02), made in code: small ones first. Nobody rides them, so they have no controller; whoever has water sails
## them. All face -Z, with the water at y 0 and the middle of the boat at the origin, in the traffic's material (CarLook), their lights always on.

enum Kind { FISHING, CABIN, SAILING, TUG, CONTAINERS, PASSENGER }

const STR_NAMES: Array[String] = ["fishing boat", "cabin boat", "sailing boat", "tug with a barge", "container ship", "passenger ship"]
## Each hull: length, width, how high its deck is and how deep it goes, metres.
const ARR_HULLS: Array[Vector4] = [Vector4(13.0, 4.2, 1.3, 1.0), Vector4(15.0, 4.6, 1.4, 0.9), Vector4(14.0, 4.0, 1.1, 1.2), Vector4(18.0, 6.4, 1.7, 1.6), Vector4(96.0, 15.0, 5.5, 4.0), Vector4(84.0, 13.0, 4.5, 3.5)]
## How fast they go, metres a second.
const ARR_SPEEDS: Array[float] = [4.5, 7.0, 3.5, 3.5, 6.0, 7.0]
## How far back of the hull's end a bow begins to narrow: a share of its length.
const FLT_BOW: float = 0.3
## The barge behind the tug: its middle that far behind the tug's, its size.
const FLT_BARGE: float = 36.0
const VC3_BARGE: Vector3 = Vector3(9.0, 1.6, 34.0)

const COL_HULL: Color = Color(0.1, 0.12, 0.16)
const COL_RUST: Color = Color(0.34, 0.12, 0.08)
const COL_SEA_GREEN: Color = Color(0.06, 0.27, 0.27)
const COL_PALE: Color = Color(0.7, 0.71, 0.72)
const COL_DECK: Color = Color(0.3, 0.27, 0.23)
const COL_STEEL: Color = Color(0.25, 0.27, 0.3)
const COL_SAIL: Color = Color(0.78, 0.74, 0.66)
const COL_WARM: Color = Color(1.0, 0.78, 0.46)
const COL_LAMP: Color = Color(1.0, 0.95, 0.85)
const COL_LEFT: Color = Color(1.0, 0.1, 0.06)
const COL_RIGHT: Color = Color(0.1, 1.0, 0.35)
const COL_NEON: Color = Color(0.95, 0.15, 0.65)


static func count() -> int:
	return STR_NAMES.size()


static func speed(intKind: int) -> float:
	return ARR_SPEEDS[intKind]


static func mesh(intKind: int, matBoat: Material) -> ArrayMesh:
	var objTool: SurfaceTool = SurfaceTool.new()
	objTool.begin(Mesh.PRIMITIVE_TRIANGLES)
	objTool.set_uv2(Vector2.ZERO)
	objTool.set_smooth_group(-1) # Every face is flat.
	match intKind:
		Kind.FISHING:
			_fishing(objTool)
		Kind.CABIN:
			_cabin(objTool)
		Kind.SAILING:
			_sailing(objTool)
		Kind.TUG:
			_tug(objTool)
		Kind.CONTAINERS:
			_containers(objTool)
		Kind.PASSENGER:
			_passenger(objTool)
	objTool.generate_normals()
	var mshOut: ArrayMesh = objTool.commit()
	mshOut.surface_set_material(0, matBoat)
	return mshOut


## Its hull alone, without what reaches out over the water or is towed: what the foam along it is sized by.
static func hull(intKind: int) -> AABB:
	var vc4Hull: Vector4 = ARR_HULLS[intKind]
	return AABB(Vector3(-vc4Hull.y * 0.5, -vc4Hull.w, -vc4Hull.x * 0.5), Vector3(vc4Hull.y, vc4Hull.z + vc4Hull.w, vc4Hull.x))


## What is solid of each: its hull in two boxes, the bow's narrower, and what stands on it.
static func solid(intKind: int) -> Array[AABB]:
	var vc4Hull: Vector4 = ARR_HULLS[intKind]
	var fltBack: float = vc4Hull.x * (1.0 - FLT_BOW)
	var arrOut: Array[AABB] = [
		AABB(Vector3(-vc4Hull.y * 0.5, -vc4Hull.w, vc4Hull.x * 0.5 - fltBack), Vector3(vc4Hull.y, vc4Hull.z + vc4Hull.w, fltBack)),
		AABB(Vector3(-vc4Hull.y * 0.28, -vc4Hull.w, -vc4Hull.x * 0.47), Vector3(vc4Hull.y * 0.56, vc4Hull.z + vc4Hull.w, vc4Hull.x * FLT_BOW)),
	]
	match intKind:
		Kind.TUG:
			arrOut.append(AABB(Vector3(-VC3_BARGE.x * 0.5, -1.0, FLT_BARGE - VC3_BARGE.z * 0.5), VC3_BARGE + Vector3(0.0, 3.6, 0.0)))
			arrOut.append(AABB(Vector3(-1.8, 1.7, -3.5), Vector3(3.6, 5.0, 6.0)))
		Kind.CONTAINERS:
			arrOut.append(AABB(Vector3(-6.3, 5.5, -32.0), Vector3(12.6, 7.8, 58.0)))
			arrOut.append(AABB(Vector3(-6.0, 5.5, 31.0), Vector3(12.0, 17.0, 9.0)))
		Kind.PASSENGER:
			arrOut.append(AABB(Vector3(-5.6, 4.5, -20.0), Vector3(11.2, 9.0, 56.0)))
		_:
			arrOut.append(AABB(Vector3(-1.3, 1.0, -1.8), Vector3(2.6, 2.4, 4.0)))
	return arrOut


# ---------------------------------------------------------------- what they share

## A hull with a pointed bow, narrower under water, and a darker strip above the deck's edge.
static func _hull(objTool: SurfaceTool, vc4Hull: Vector4, colSide: Color, colDeck: Color) -> void:
	var arrTop: Array[Vector3] = _outline(vc4Hull, 1.0, vc4Hull.z)
	var arrLine: Array[Vector3] = _outline(vc4Hull, 0.93, 0.15)
	var arrKeel: Array[Vector3] = _outline(vc4Hull, 0.72, -vc4Hull.w)
	for intI: int in range(arrTop.size()):
		var intNext: int = (intI + 1) % arrTop.size()
		var vc3Out: Vector3 = Vector3.UP.cross(arrTop[intNext] - arrTop[intI])
		_four(objTool, arrLine[intI], arrLine[intNext], arrTop[intNext], arrTop[intI], vc3Out, colSide)
		_four(objTool, arrKeel[intI], arrKeel[intNext], arrLine[intNext], arrLine[intI], vc3Out, COL_RUST)
		if intI > 0 and intI < arrTop.size() - 1:
			flat(objTool, [arrTop[0], arrTop[intI], arrTop[intNext]], Vector3.UP, colDeck)


## Seen from above, from the bow's tip round by its right side.
static func _outline(vc4Hull: Vector4, fltShare: float, fltY: float) -> Array[Vector3]:
	var fltW: float = vc4Hull.y * 0.5 * fltShare
	var fltL: float = vc4Hull.x * 0.5
	var fltTip: float = -fltL * lerpf(0.8, 1.0, fltShare)
	return [Vector3(0.0, fltY, fltTip), Vector3(fltW * 0.62, fltY, -fltL + vc4Hull.x * FLT_BOW * 0.45), Vector3(fltW, fltY, -fltL + vc4Hull.x * FLT_BOW), Vector3(fltW * 0.94, fltY, fltL),
		Vector3(-fltW * 0.94, fltY, fltL), Vector3(-fltW, fltY, -fltL + vc4Hull.x * FLT_BOW), Vector3(-fltW * 0.62, fltY, -fltL + vc4Hull.x * FLT_BOW * 0.45)]


static func _four(objTool: SurfaceTool, vc3A: Vector3, vc3B: Vector3, vc3C: Vector3, vc3D: Vector3, vc3Out: Vector3, colIn: Color) -> void:
	flat(objTool, [vc3A, vc3B, vc3C], vc3Out, colIn)
	flat(objTool, [vc3A, vc3C, vc3D], vc3Out, colIn)


static func _light(objTool: SurfaceTool, vc3At: Vector3, vc3Size: Vector3, colIn: Color) -> void:
	box(objTool, vc3At, vc3Size, colIn, Part.INSIDE)


## Red on the left, green on the right, and a white one at the top of the mast.
static func _lights(objTool: SurfaceTool, fltWide: float, fltY: float, fltZ: float, vc3Mast: Vector3, fltSize: float) -> void:
	_light(objTool, Vector3(-fltWide, fltY, fltZ), Vector3.ONE * fltSize, COL_LEFT)
	_light(objTool, Vector3(fltWide, fltY, fltZ), Vector3.ONE * fltSize, COL_RIGHT)
	_light(objTool, vc3Mast, Vector3.ONE * fltSize, COL_LAMP)


## A row of lit windows along both sides.
static func _windows(objTool: SurfaceTool, fltWide: float, fltY: float, fltFrom: float, fltTo: float, fltEvery: float, vc2Size: Vector2, colIn: Color) -> void:
	var fltZ: float = fltFrom
	while fltZ <= fltTo:
		for fltSide: float in [-1.0, 1.0]:
			_light(objTool, Vector3(fltWide * fltSide, fltY, fltZ), Vector3(0.06, vc2Size.y, vc2Size.x), colIn)
		fltZ += fltEvery


# ---------------------------------------------------------------- each of them

static func _fishing(objTool: SurfaceTool) -> void:
	_hull(objTool, ARR_HULLS[Kind.FISHING], COL_SEA_GREEN, COL_DECK)
	box(objTool, Vector3(0.0, 2.35, -1.0), Vector3(2.4, 2.1, 2.8), COL_PALE)
	box(objTool, Vector3(0.0, 3.48, -1.0), Vector3(2.9, 0.16, 3.4), COL_STEEL)
	_light(objTool, Vector3(0.0, 2.8, -2.42), Vector3(1.9, 0.7, 0.06), COL_WARM)
	_windows(objTool, 1.22, 2.8, -1.6, -0.4, 1.2, Vector2(0.8, 0.7), COL_WARM)
	# The frame for the nets, with the lamp they work by.
	for fltSide: float in [-1.0, 1.0]:
		bar(objTool, Vector3(1.6 * fltSide, 1.3, 4.6), Vector3(1.1 * fltSide, 5.0, 4.9), 0.16, COL_STEEL)
		bar(objTool, Vector3(0.0, 5.6, 0.0), Vector3(3.9 * fltSide, 6.4, 1.6), 0.1, COL_STEEL)
	bar(objTool, Vector3(-1.1, 5.0, 4.9), Vector3(1.1, 5.0, 4.9), 0.16, COL_STEEL)
	bar(objTool, Vector3(0.0, 3.5, 0.0), Vector3(0.0, 7.2, 0.0), 0.14, COL_STEEL)
	_light(objTool, Vector3(0.0, 4.8, 4.8), Vector3(0.7, 0.16, 0.3), COL_LAMP)
	box(objTool, Vector3(0.0, 1.65, 3.2), Vector3(2.2, 0.7, 1.6), COL_CARGO_B)
	_lights(objTool, 1.5, 3.7, -1.4, Vector3(0.0, 7.3, 0.0), 0.22)


static func _cabin(objTool: SurfaceTool) -> void:
	_hull(objTool, ARR_HULLS[Kind.CABIN], COL_PALE, COL_DECK)
	box(objTool, Vector3(0.0, 2.1, 0.6), Vector3(3.4, 1.4, 7.0), COL_PALE)
	box(objTool, Vector3(0.0, 2.25, -3.0), Vector3(3.0, 1.0, 0.5), COL_GLASS)
	_windows(objTool, 1.72, 2.3, -2.0, 3.4, 1.35, Vector2(1.05, 0.55), COL_WARM)
	box(objTool, Vector3(0.0, 2.88, 0.9), Vector3(3.7, 0.16, 7.8), COL_STEEL)
	box(objTool, Vector3(0.0, 3.3, -0.6), Vector3(2.4, 0.7, 0.14), COL_GLASS)
	box(objTool, Vector3(0.0, 4.5, 1.2), Vector3(3.0, 0.12, 3.0), COL_PALE)
	for fltSide: float in [-1.0, 1.0]:
		bar(objTool, Vector3(1.4 * fltSide, 2.9, 2.5), Vector3(1.4 * fltSide, 4.5, 1.8), 0.14, COL_PALE)
		# A line of neon along the hull.
		_light(objTool, Vector3(2.24 * fltSide, 0.95, 1.6), Vector3(0.06, 0.1, 9.5), COL_NEON)
	_lights(objTool, 1.8, 3.0, -2.2, Vector3(0.0, 4.9, 1.2), 0.18)


static func _sailing(objTool: SurfaceTool) -> void:
	_hull(objTool, ARR_HULLS[Kind.SAILING], COL_HULL, COL_DECK)
	box(objTool, Vector3(0.0, 1.5, 0.8), Vector3(2.2, 0.8, 4.6), COL_PALE)
	_windows(objTool, 1.12, 1.6, -0.8, 2.6, 1.1, Vector2(0.7, 0.3), COL_WARM)
	bar(objTool, Vector3(0.0, 1.0, -1.2), Vector3(0.0, 16.5, -1.0), 0.2, COL_RIM)
	bar(objTool, Vector3(0.0, 2.9, -1.1), Vector3(1.1, 2.9, 5.4), 0.16, COL_RIM)
	# Each sail is seen from both sides, and lit a little from the deck.
	for arrSail: Array in [[Vector3(0.05, 3.1, -1.0), Vector3(1.1, 3.1, 5.3), Vector3(0.0, 15.9, -0.9)], [Vector3(0.0, 2.0, -6.7), Vector3(0.9, 2.3, -1.6), Vector3(0.0, 13.6, -1.1)]]:
		var arrThree: Array[Vector3] = []
		arrThree.assign(arrSail)
		for fltSide: float in [-1.0, 1.0]:
			flat(objTool, arrThree.duplicate(), Vector3(fltSide, 0.0, 0.0), COL_SAIL)
	_light(objTool, Vector3(0.0, 2.0, 3.6), Vector3(0.3, 0.1, 0.3), COL_WARM)
	_lights(objTool, 1.1, 1.3, -4.0, Vector3(0.0, 16.7, -1.0), 0.18)


static func _tug(objTool: SurfaceTool) -> void:
	_hull(objTool, ARR_HULLS[Kind.TUG], COL_RUST, COL_STEEL)
	box(objTool, Vector3(0.0, 2.9, -0.5), Vector3(3.8, 2.4, 6.4), COL_PALE)
	box(objTool, Vector3(0.0, 5.3, -1.6), Vector3(3.2, 2.3, 3.0), COL_PALE)
	box(objTool, Vector3(0.0, 6.55, -1.6), Vector3(3.8, 0.2, 3.6), COL_STEEL)
	_light(objTool, Vector3(0.0, 5.7, -3.12), Vector3(2.7, 0.9, 0.06), COL_WARM)
	_windows(objTool, 1.62, 5.7, -2.4, -0.9, 1.5, Vector2(1.1, 0.9), COL_WARM)
	_windows(objTool, 1.92, 3.1, -2.8, 1.8, 1.5, Vector2(0.6, 0.6), COL_WARM)
	tube_up(objTool, Vector3(0.0, 4.1, 2.0), 0.6, 2.9, COL_HULL)
	bar(objTool, Vector3(0.0, 6.6, -1.2), Vector3(0.0, 10.4, -1.2), 0.18, COL_STEEL)
	# The line to the barge, and its heaps of scrap.
	var fltFront: float = FLT_BARGE - VC3_BARGE.z * 0.5
	bar(objTool, Vector3(0.0, 2.2, 7.6), Vector3(0.0, 1.4, fltFront), 0.1, COL_TRIM)
	box(objTool, Vector3(0.0, VC3_BARGE.y * 0.5 - 0.7, FLT_BARGE), Vector3(VC3_BARGE.x, VC3_BARGE.y + 1.0, VC3_BARGE.z), COL_RUST)
	for intI: int in range(5):
		var fltZ: float = fltFront + 4.0 + float(intI) * 6.4
		turned_box(objTool, Transform3D(Basis(Vector3.UP, float(intI) * 0.7), Vector3(0.4 - float(intI % 2), 1.9 + float(intI % 3) * 0.3, fltZ)), Vector3.ZERO, Vector3(5.6, 2.2 + float(intI % 3) * 0.6, 4.4),
			COL_CARGO_C if intI % 2 == 0 else COL_STEEL)
	for fltZ: float in [fltFront + 0.5, FLT_BARGE + VC3_BARGE.z * 0.5 - 0.5]:
		bar(objTool, Vector3(0.0, 1.0, fltZ), Vector3(0.0, 4.4, fltZ), 0.12, COL_STEEL)
		_light(objTool, Vector3(0.0, 4.5, fltZ), Vector3.ONE * 0.3, COL_LAMP)
	_lights(objTool, 2.0, 6.0, -1.6, Vector3(0.0, 10.5, -1.2), 0.28)


static func _containers(objTool: SurfaceTool) -> void:
	_hull(objTool, ARR_HULLS[Kind.CONTAINERS], COL_HULL, COL_STEEL)
	# Stacks five wide, each a little different in height.
	for intRow: int in range(9):
		for intAcross: int in range(5):
			var intHigh: int = 1 + (intRow * 7 + intAcross * 5) % 3
			for intUp: int in range(intHigh):
				var intColour: int = (intRow * 3 + intAcross * 2 + intUp) % 4
				box(objTool, Vector3((float(intAcross) - 2.0) * 2.55, 6.85 + float(intUp) * 2.6, -29.0 + float(intRow) * 6.35), Vector3(2.45, 2.55, 6.1),
					[COL_CARGO, COL_CARGO_B, COL_CARGO_C, COL_SEA_GREEN][intColour])
	# The house, with the bridge across its top.
	box(objTool, Vector3(0.0, 12.0, 35.5), Vector3(11.0, 13.0, 8.0), COL_PALE)
	box(objTool, Vector3(0.0, 19.9, 34.5), Vector3(15.0, 2.8, 6.0), COL_PALE)
	_light(objTool, Vector3(0.0, 20.3, 31.45), Vector3(13.4, 1.1, 0.1), COL_WARM)
	for intFloor: int in range(4):
		_windows(objTool, 5.53, 8.0 + float(intFloor) * 2.9, 32.6, 38.6, 1.9, Vector2(0.9, 0.9), COL_WARM)
		for intI: int in range(5):
			_light(objTool, Vector3((float(intI) - 2.0) * 2.0, 8.0 + float(intFloor) * 2.9, 39.54), Vector3(0.9, 0.9, 0.06), COL_WARM)
	tube_up(objTool, Vector3(0.0, 18.4, 42.0), 1.5, 6.0, COL_RUST)
	box(objTool, Vector3(0.0, 12.0, 42.0), Vector3(5.0, 13.0, 4.0), COL_PALE)
	for fltZ: float in [-42.0, 35.0]:
		var fltFoot: float = 5.5 if fltZ < 0.0 else 21.3
		bar(objTool, Vector3(0.0, fltFoot, fltZ), Vector3(0.0, fltFoot + 8.0, fltZ), 0.35, COL_STEEL)
		_light(objTool, Vector3(0.0, fltFoot + 8.2, fltZ), Vector3.ONE * 0.6, COL_LAMP)
	# Lamps along the deck.
	for intI: int in range(6):
		for fltSide: float in [-1.0, 1.0]:
			_light(objTool, Vector3(7.1 * fltSide, 6.6, -30.0 + float(intI) * 12.0), Vector3(0.3, 0.3, 0.5), COL_LAMP)
	_lights(objTool, 7.5, 19.9, 33.0, Vector3(0.0, 29.0, 35.0), 0.6)


static func _passenger(objTool: SurfaceTool) -> void:
	_hull(objTool, ARR_HULLS[Kind.PASSENGER], COL_PALE, COL_DECK)
	_windows(objTool, 6.2, 2.9, -16.0, 36.0, 2.6, Vector2(1.0, 0.8), COL_WARM)
	# Decks, each a little shorter than the one below, lit all along.
	for intDeck: int in range(4):
		var fltY: float = 5.9 + float(intDeck) * 2.8
		var fltFront: float = -22.0 + float(intDeck) * 4.0
		var fltBack: float = 37.0 - float(intDeck) * 3.0
		var fltWide: float = 11.4 - float(intDeck) * 0.7
		box(objTool, Vector3(0.0, fltY, (fltFront + fltBack) * 0.5), Vector3(fltWide, 2.4, fltBack - fltFront), COL_PALE)
		box(objTool, Vector3(0.0, fltY + 1.4, (fltFront + fltBack) * 0.5), Vector3(fltWide + 0.9, 0.4, fltBack - fltFront + 1.4), COL_SEA_GREEN)
		_windows(objTool, fltWide * 0.5 + 0.03, fltY + 0.1, fltFront + 1.6, fltBack - 1.4, 2.2, Vector2(1.6, 1.2), COL_WARM if intDeck % 2 == 0 else Color(0.95, 0.9, 0.8))
		_light(objTool, Vector3(0.0, fltY + 0.2, fltFront - 0.03), Vector3(fltWide - 1.4, 1.1, 0.06), COL_WARM)
	for fltSide: float in [-1.0, 1.0]:
		_light(objTool, Vector3(6.3 * fltSide, 4.3, 8.0), Vector3(0.1, 0.22, 60.0), COL_NEON)
	box(objTool, Vector3(0.0, 18.4, 15.0), Vector3(3.6, 4.4, 6.0), COL_SEA_GREEN)
	_light(objTool, Vector3(0.0, 19.4, 15.0), Vector3(3.7, 0.5, 6.1), COL_NEON)
	bar(objTool, Vector3(0.0, 16.0, -6.0), Vector3(0.0, 23.0, -5.0), 0.3, COL_STEEL)
	_lights(objTool, 5.4, 15.4, -8.0, Vector3(0.0, 23.2, -5.0), 0.5)


## An upright round thing from its foot, open at no end.
static func tube_up(objTool: SurfaceTool, vc3Foot: Vector3, fltRadius: float, fltHigh: float, colIn: Color) -> void:
	for intK: int in range(INT_ROUND):
		var vc3A: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * float(intK) / float(INT_ROUND)) * fltRadius
		var vc3B: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * float(intK + 1) / float(INT_ROUND)) * fltRadius
		var vc3High: Vector3 = Vector3.UP * fltHigh
		_four(objTool, vc3Foot + vc3A, vc3Foot + vc3B, vc3Foot + vc3B + vc3High, vc3Foot + vc3A + vc3High, vc3A + vc3B, colIn)
		flat(objTool, [vc3Foot + vc3High, vc3Foot + vc3A + vc3High, vc3Foot + vc3B + vc3High], Vector3.UP, colIn)
