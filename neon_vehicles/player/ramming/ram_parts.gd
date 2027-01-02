class_name RamParts
extends RefCounted
## What a strong chassis can bear to fight with (VehicleRecipe.intChassis): a heavy ram across the nose, a row of spikes down each side, and a
## hopper on the tail, in plain boxes, drums and cones sized to the vehicle. Only how they look: what the first two do is in Ramming.Party, for whoever has the
## two vehicles, and what the hopper is for is up to the game.
##
## Drop it in: RamParts.fit(model, half, ram, spikes, hopper) whenever that changes. It makes what is missing and hides what is off.

const STR_RAM: String = "HeavyRam"
const STR_SPIKES: String = "SideSpikes"
const STR_HOPPER: String = "TailHopper"
const COL_STEEL: Color = Color(0.3, 0.31, 0.33)
const COL_EDGE: Color = Color(0.72, 0.73, 0.75)
## How far they stick out, metres.
const FLT_RAM_OUT: float = 0.34
const FLT_SPIKE_OUT: float = 0.34
const FLT_SPIKES_APART: float = 0.55


## nodModel: its nose towards -z and the road at y 0. vc2Half: half its width and length, metres.
static func fit(nodModel: Node3D, vc2Half: Vector2, bolRam: bool, bolSpikes: bool, bolHopper: bool = false) -> void:
	_show(nodModel, STR_RAM, bolRam, _make_ram.bind(vc2Half))
	_show(nodModel, STR_SPIKES, bolSpikes, _make_spikes.bind(vc2Half))
	_show(nodModel, STR_HOPPER, bolHopper, _make_hopper.bind(vc2Half))


static func _show(nodModel: Node3D, strName: String, bolOn: bool, cbMake: Callable) -> void:
	var nodPart: Node3D = nodModel.get_node_or_null(strName) as Node3D
	if nodPart == null and bolOn:
		nodPart = Node3D.new()
		nodPart.name = strName
		nodModel.add_child(nodPart)
		cbMake.call(nodPart)
	if nodPart != null:
		nodPart.visible = bolOn


## Two thick beams, a toothed plate between them, and struts back to the chassis.
static func _make_ram(nodOn: Node3D, vc2Half: Vector2) -> void:
	var fltNose: float = -vc2Half.y
	var fltWide: float = vc2Half.x * 2.0
	PlayerModels._box(nodOn, "Plate", Vector3(0.0, 0.62, fltNose - 0.06), Vector3(fltWide * 0.92, 0.42, 0.08), COL_STEEL)
	for fltHigh: float in [0.42, 0.84]:
		PlayerModels._box(nodOn, "Beam", Vector3(0.0, fltHigh, fltNose - 0.16), Vector3(fltWide + 0.12, 0.15, 0.2), COL_STEEL)
	for intI: int in range(5):
		_cone(nodOn, Vector3((float(intI) - 2.0) * fltWide * 0.21, 0.63, fltNose - 0.1), Vector3.FORWARD, 0.13, FLT_RAM_OUT)
	for fltSide: float in [-1.0, 1.0]:
		PlayerModels._box(nodOn, "Strut", Vector3(fltSide * vc2Half.x * 0.55, 0.45, fltNose + 0.3), Vector3(0.13, 0.16, 0.8), COL_STEEL)


## A rail along each side between the wheels, with spikes on it.
static func _make_spikes(nodOn: Node3D, vc2Half: Vector2) -> void:
	var fltLong: float = vc2Half.y * 1.0
	var intSpikes: int = maxi(floori(fltLong / FLT_SPIKES_APART), 2)
	for fltSide: float in [-1.0, 1.0]:
		PlayerModels._box(nodOn, "Rail", Vector3(fltSide * (vc2Half.x + 0.02), 0.6, 0.0), Vector3(0.1, 0.12, fltLong), COL_STEEL)
		for intI: int in range(intSpikes):
			_cone(nodOn, Vector3(fltSide * (vc2Half.x + 0.06), 0.6, (float(intI) - float(intSpikes - 1) * 0.5) * fltLong / float(intSpikes)), Vector3(fltSide, 0.0, 0.0), 0.08,
				FLT_SPIKE_OUT)


## Three drums lying side by side in a cradle on the tail, over a chute that opens just above the road.
static func _make_hopper(nodOn: Node3D, vc2Half: Vector2) -> void:
	var fltTail: float = vc2Half.y
	var fltWide: float = vc2Half.x * 1.5
	PlayerModels._box(nodOn, "Cradle", Vector3(0.0, 0.74, fltTail + 0.2), Vector3(fltWide, 0.1, 0.44), COL_STEEL)
	for fltSide: float in [-1.0, 1.0]:
		PlayerModels._box(nodOn, "Arm", Vector3(fltSide * fltWide * 0.5, 0.86, fltTail + 0.18), Vector3(0.08, 0.36, 0.5), COL_STEEL)
	for intI: int in range(3):
		var mshDrum: CylinderMesh = CylinderMesh.new()
		mshDrum.top_radius = 0.18
		mshDrum.bottom_radius = 0.18
		mshDrum.height = fltWide * 0.3
		mshDrum.radial_segments = 10
		mshDrum.rings = 1
		mshDrum.material = PlayerModels._material(COL_EDGE, 0.0)
		var nodDrum: MeshInstance3D = MeshInstance3D.new()
		nodDrum.name = "Drum"
		nodDrum.mesh = mshDrum
		nodDrum.position = Vector3((float(intI) - 1.0) * fltWide * 0.32, 0.97, fltTail + 0.22)
		nodDrum.rotation.z = PI * 0.5
		nodOn.add_child(nodDrum)
	var nodChute: MeshInstance3D = PlayerModels._box(nodOn, "Chute", Vector3(0.0, 0.5, fltTail + 0.24), Vector3(fltWide * 0.6, 0.46, 0.1), COL_STEEL)
	nodChute.rotation.x = -0.35


## A spike whose foot is at vc3At, pointing vc3Way.
static func _cone(nodOn: Node3D, vc3At: Vector3, vc3Way: Vector3, fltRadius: float, fltLong: float) -> void:
	var mshCone: CylinderMesh = CylinderMesh.new()
	mshCone.top_radius = 0.0
	mshCone.bottom_radius = fltRadius
	mshCone.height = fltLong
	mshCone.radial_segments = 6
	mshCone.rings = 1
	mshCone.material = PlayerModels._material(COL_EDGE, 0.0)
	var nodCone: MeshInstance3D = MeshInstance3D.new()
	nodCone.name = "Spike"
	nodCone.mesh = mshCone
	nodCone.position = vc3At + vc3Way * fltLong * 0.5
	nodCone.basis = Basis(Quaternion(Vector3.UP, vc3Way))
	nodOn.add_child(nodCone)
