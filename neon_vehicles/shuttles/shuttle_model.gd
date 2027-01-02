class_name ShuttleModel
extends Shapes
## An air shuttle, made in code: an open deck between four ducted fans that carries whoever walks or rides a bike straight up to somewhere high. It
## looks the same from both ends and has a ramp at each, so it never has to turn round. Nobody rides it as their own, so it has no controller;
## whoever has a line for it flies it, lets the ramps down and carries what stands on it.
##
## Its frame: the deck at y 0, its ends at -Z and +Z. It is in the traffic's material (CarLook), its strips of light always on.

## Half its length and width, and half the way through at each end, metres.
const FLT_LONG: float = 9.0
const FLT_WIDE: float = 3.6
const FLT_GATE: float = 1.75
## How far out a ramp reaches.
const FLT_RAMP: float = 2.5
## Panels along the sides up to here, and open railing over them up to there, so nobody falls out on the way.
const FLT_PANEL: float = 1.05
const FLT_RAIL: float = 2.7
## The underside of its hull.
const FLT_BELLY: float = -0.9
## The middles of its fans (also with x and z the other way), and how large they are across, half.
const VC3_FAN: Vector3 = Vector3(6.5, 1.2, 5.4)
const FLT_FAN: float = 2.1
## The benches along both sides: depth, height and length.
const VC3_BENCH: Vector3 = Vector3(0.55, 0.46, 9.0)

const COL_DECK: Color = Color(0.2, 0.21, 0.23)
## What shines has alpha 0: without that an UNDERGLOW shines in the paint's colour.
const COL_TRIM_LIGHT: Color = Color(0.2, 0.85, 1.0, 0.0)
const COL_WARM: Color = Color(1.0, 0.8, 0.5, 0.0)
const COL_RIGHT: Color = Color(0.1, 1.0, 0.35, 0.0)
const COL_LEFT: Color = Color(1.0, 0.07, 0.04, 0.0)
const COL_BENCH: Color = Color(0.36, 0.22, 0.1)
const COL_PALE: Color = Color(0.62, 0.64, 0.67)


## All of it but the ramps.
static func mesh(matIn: Material) -> ArrayMesh:
	var objTool: SurfaceTool = _begin()
	# The hull: two long keels under a floor, tapering to both ends.
	var fltMid: float = FLT_LONG * 0.62
	prism(objTool, Transform3D.IDENTITY, [Vector2(-FLT_GATE, -FLT_LONG), Vector2(FLT_GATE, -FLT_LONG), Vector2(FLT_WIDE, -fltMid), Vector2(FLT_WIDE, fltMid), Vector2(FLT_GATE, FLT_LONG), Vector2(-FLT_GATE, FLT_LONG),
		Vector2(-FLT_WIDE, fltMid), Vector2(-FLT_WIDE, -fltMid)], FLT_BELLY, -0.12, "p")
	box(objTool, Vector3(0.0, -0.06, 0.0), Vector3(FLT_WIDE * 2.0, 0.12, FLT_LONG * 2.0), COL_DECK)
	for fltX: float in [-1.0, 1.0]:
		box(objTool, Vector3(fltX * 1.5, FLT_BELLY - 0.06, 0.0), Vector3(0.28, 0.12, FLT_LONG * 1.1), COL_TRIM_LIGHT, Part.UNDERGLOW)
		box(objTool, Vector3(fltX * (FLT_WIDE + 0.03), -0.3, 0.0), Vector3(0.08, 0.14, fltMid * 2.0), COL_TRIM_LIGHT, Part.UNDERGLOW)
		box(objTool, Vector3(fltX * FLT_GATE, 0.012, 0.0), Vector3(0.1, 0.02, FLT_LONG * 2.0 - 1.0), COL_WARM)
		_side(objTool, fltX)
		for fltZ: float in [-1.0, 1.0]:
			_end(objTool, fltX, fltZ)
			_arm(objTool, fltX, fltZ)
	# Hoops over the deck with a lamp in each.
	for fltZ: float in [-5.6, 0.0, 5.6]:
		for fltX: float in [-1.0, 1.0]:
			bar(objTool, Vector3(fltX * (FLT_WIDE - 0.1), FLT_RAIL, fltZ), Vector3(fltX * (FLT_WIDE - 1.3), 3.9, fltZ), 0.16, COL_PALE)
		box(objTool, Vector3(0.0, 3.9, fltZ), Vector3(FLT_WIDE * 2.0 - 2.5, 0.18, 0.18), COL_PALE)
		box(objTool, Vector3(0.0, 3.78, fltZ), Vector3(2.6, 0.06, 0.12), COL_WARM, Part.UNDERGLOW)
	objTool.generate_normals()
	var arrAll: Array[ArrayMesh] = [_done(objTool, matIn)]
	for fltX: float in [-1.0, 1.0]:
		for fltZ: float in [-1.0, 1.0]:
			arrAll.append(OwnMeshes.moved(VehicleKit.part("fan_cowled", matIn), Transform3D(Basis.from_scale(Vector3.ONE * FLT_FAN), VC3_FAN * Vector3(fltX, 1.0, fltZ))))
	return OwnMeshes.joined(arrAll)


## A ramp: from its hinge at the origin out along +z.
static func ramp(matIn: Material) -> ArrayMesh:
	var objTool: SurfaceTool = _begin()
	box(objTool, Vector3(0.0, -0.05, FLT_RAMP * 0.5), Vector3(FLT_GATE * 2.0, 0.1, FLT_RAMP), COL_DECK)
	for fltX: float in [-1.0, 1.0]:
		box(objTool, Vector3(fltX * (FLT_GATE - 0.08), 0.0, FLT_RAMP * 0.5), Vector3(0.14, 0.14, FLT_RAMP), Color.WHITE, Part.PAINT)
	for intI: int in range(4):
		box(objTool, Vector3(0.0, 0.012, 0.4 + 0.55 * float(intI)), Vector3(FLT_GATE * 2.0 - 0.6, 0.02, 0.12), COL_WARM)
	box(objTool, Vector3(0.0, -0.11, FLT_RAMP - 0.15), Vector3(FLT_GATE * 2.0 - 0.4, 0.04, 0.14), COL_TRIM_LIGHT, Part.UNDERGLOW)
	objTool.generate_normals()
	return _done(objTool, matIn)


## What is solid of it, but for the ramps: [where, size].
static func solid() -> Array[Array]:
	var arrOut: Array[Array] = [[Transform3D(Basis.IDENTITY, Vector3(0.0, FLT_BELLY * 0.5, 0.0)), Vector3(FLT_WIDE * 2.0, -FLT_BELLY, FLT_LONG * 2.0)]]
	for fltX: float in [-1.0, 1.0]:
		arrOut.append([Transform3D(Basis.IDENTITY, Vector3(fltX * (FLT_WIDE - 0.1), 1.5, 0.0)), Vector3(0.2, 3.0, FLT_LONG * 2.0)])
		arrOut.append([Transform3D(Basis.IDENTITY, _bench_at(fltX)), VC3_BENCH])
		for fltZ: float in [-1.0, 1.0]:
			arrOut.append([Transform3D(Basis.IDENTITY, Vector3(fltX * (FLT_GATE + FLT_WIDE) * 0.5, 1.5, fltZ * (FLT_LONG - 0.1))), Vector3(FLT_WIDE - FLT_GATE, 3.0, 0.2)])
			arrOut.append([Transform3D(Basis.IDENTITY, VC3_FAN * Vector3(fltX, 1.0, fltZ)), Vector3(FLT_FAN * 1.8, FLT_FAN * 0.5, FLT_FAN * 1.8)])
	return arrOut


static func _bench_at(fltX: float) -> Vector3:
	return Vector3(fltX * (FLT_WIDE - 0.25 - VC3_BENCH.x * 0.5), VC3_BENCH.y * 0.5, 0.0)


## A side: a painted panel with a bench behind it, and a railing over that.
static func _side(objTool: SurfaceTool, fltX: float) -> void:
	var fltAt: float = fltX * (FLT_WIDE - 0.1)
	box(objTool, Vector3(fltAt, FLT_PANEL * 0.5, 0.0), Vector3(0.18, FLT_PANEL, FLT_LONG * 2.0), Color.WHITE, Part.PAINT)
	box(objTool, Vector3(fltAt + fltX * 0.1, FLT_PANEL * 0.55, 0.0), Vector3(0.06, 0.24, FLT_LONG * 1.5), COL_ACCENT)
	box(objTool, Vector3(fltAt, FLT_RAIL, 0.0), Vector3(0.14, 0.14, FLT_LONG * 2.0), COL_PALE)
	for fltY: float in [1.5, 1.95, 2.35]:
		box(objTool, Vector3(fltAt, fltY, 0.0), Vector3(0.04, 0.04, FLT_LONG * 2.0), COL_PALE)
	for intI: int in range(11):
		box(objTool, Vector3(fltAt, (FLT_PANEL + FLT_RAIL) * 0.5, lerpf(-FLT_LONG + 0.1, FLT_LONG - 0.1, float(intI) / 10.0)), Vector3(0.09, FLT_RAIL - FLT_PANEL, 0.09), COL_PALE)
	box(objTool, _bench_at(fltX), VC3_BENCH, COL_BENCH)
	box(objTool, _bench_at(fltX) * Vector3(1.0, 0.0, 1.0) + Vector3(-fltX * (VC3_BENCH.x * 0.5 + 0.02), 0.08, 0.0), Vector3(0.05, 0.06, VC3_BENCH.z), COL_WARM, Part.UNDERGLOW)


## Beside the way through at an end, with lamps to both sides of it.
static func _end(objTool: SurfaceTool, fltX: float, fltZ: float) -> void:
	var fltMid: float = fltX * (FLT_GATE + FLT_WIDE) * 0.5
	box(objTool, Vector3(fltMid, FLT_PANEL * 0.5, fltZ * (FLT_LONG - 0.1)), Vector3(FLT_WIDE - FLT_GATE, FLT_PANEL, 0.18), Color.WHITE, Part.PAINT)
	box(objTool, Vector3(fltX * FLT_GATE, FLT_RAIL * 0.5, fltZ * (FLT_LONG - 0.1)), Vector3(0.2, FLT_RAIL, 0.2), COL_ACCENT)
	box(objTool, Vector3(fltMid, FLT_RAIL, fltZ * (FLT_LONG - 0.1)), Vector3(FLT_WIDE - FLT_GATE, 0.14, 0.14), COL_PALE)
	box(objTool, Vector3(fltMid, 1.85, fltZ * (FLT_LONG - 0.1)), Vector3(FLT_WIDE - FLT_GATE, 0.05, 0.05), COL_PALE)
	box(objTool, Vector3(fltMid, 0.75, fltZ * (FLT_LONG + 0.02)), Vector3(1.1, 0.22, 0.08), COL_HEADLIGHT, Part.HEADLIGHT)


## Out to a fan.
static func _arm(objTool: SurfaceTool, fltX: float, fltZ: float) -> void:
	var vc3Fan: Vector3 = VC3_FAN * Vector3(fltX, 1.0, fltZ)
	for fltOff: float in [-0.9, 0.9]:
		bar(objTool, Vector3(fltX * (FLT_WIDE - 0.1), -0.45, vc3Fan.z + fltOff), Vector3(vc3Fan.x - fltX * FLT_FAN * 0.82, vc3Fan.y - 0.1, vc3Fan.z + fltOff), 0.3, COL_PALE)
	box(objTool, vc3Fan + Vector3(fltX * FLT_FAN, 0.0, 0.0), Vector3(0.16, 0.24, 0.5), COL_LEFT if fltX < 0.0 else COL_RIGHT, Part.UNDERGLOW)


static func _begin() -> SurfaceTool:
	var objTool: SurfaceTool = SurfaceTool.new()
	objTool.begin(Mesh.PRIMITIVE_TRIANGLES)
	objTool.set_uv2(Vector2.ZERO)
	objTool.set_smooth_group(-1) # Every face is flat.
	return objTool


static func _done(objTool: SurfaceTool, matIn: Material) -> ArrayMesh:
	var mshOut: ArrayMesh = objTool.commit()
	mshOut.surface_set_material(0, matIn)
	return mshOut
