extends Node3D

const Facets = preload("res://world/visual/faceted_mesh.gd")
const BRONZE := Color("#977c54")
const IRON := Color("#444a50")
const CLOTH := Color("#51464c")
const MIST := Color("#8acbc8")
const SPIRIT := Color("#ceece0")

static var sentinel: ArrayMesh
static var spear: ArrayMesh
static var shield: ArrayMesh
static var boot: ArrayMesh
static var wraith: ArrayMesh
static var shroud: ArrayMesh
var ghost: bool
var pivot: Node3D
var weapon_arm: Node3D
var shield_arm: Node3D
var legs: Array[Node3D] = []
var motion := "idle"
var age := 0.0
var cadence := 0.0

func _init(spectral: bool) -> void:
	ghost = spectral

func _ready() -> void:
	pivot = Node3D.new()
	add_child(pivot)
	if ghost:
		if wraith == null:
			bake_wraith()
		Facets.add_model(pivot,wraith).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Facets.add_model(pivot,shroud).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		if sentinel == null:
			bake_sentinel()
		Facets.add_model(pivot,sentinel)
		weapon_arm = add_joint(Vector3(.40,1.39,.08),spear)
		shield_arm = add_joint(Vector3(-.42,1.22,.23),shield)
		for side in [-1.0,1.0]:
			legs.append(add_joint(Vector3(side*.19,.79,-.01),boot))

func add_joint(at: Vector3, asset: ArrayMesh) -> Node3D:
	var joint := Node3D.new()
	pivot.add_child(joint)
	joint.position=at
	Facets.add_model(joint,asset)
	return joint

func play_motion(action: String) -> void:
	motion=action
	age=0.0

func _process(delta: float) -> void:
	age+=delta
	var traveling := motion in ["patrol","chase","return"]
	cadence+=delta*(8.8 if traveling else 3.7)
	var strike:=sin(clampf(age/.68,0,1)*PI) if motion=="attack" else 0.0
	var stagger:=sin(clampf(age/.56,0,1)*PI) if motion=="hit" else 0.0
	var fall:=smoothstep(0,.72,age) if motion=="dead" else 0.0
	if ghost:
		pivot.position=Vector3(.075*sin(cadence*.69),lerpf(.90+.15*sin(cadence*.53)-.36*strike,.12,fall),.32*strike)
		pivot.rotation=Vector3(-.16+.52*strike,.10*sin(cadence*.34),.22*stagger+.86*fall)
		pivot.scale=Vector3.ONE.lerp(Vector3(.75,.25,.75),fall)
	else:
		var stride:=sin(cadence)*(.52 if traveling else .043)
		pivot.position.y=lerpf(.04+.025*absf(stride),.21,fall)
		pivot.rotation=Vector3(.24*strike,.23*strike,.25*stagger+1.37*fall)
		weapon_arm.rotation=Vector3(-.28-1.38*strike+stride*.20,0,-.12)
		shield_arm.rotation=Vector3(-.08+.3*strike,0,.12)
		legs[0].rotation.x=stride
		legs[1].rotation.x=-stride

static func bake_sentinel() -> void:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	Facets.loft(surface,Vector3(0,.89,0),Vector3(.35,.20,.23),CLOTH)
	Facets.loft(surface,Vector3(0,1.24,0),Vector3(.41,.35,.24),IRON)
	Facets.loft(surface,Vector3(0,1.25,.22),Vector3(.24,.22,.11),BRONZE)
	Facets.loft(surface,Vector3(0,1.65,.03),Vector3(.25,.24,.26),IRON)
	Facets.loft(surface,Vector3(0,1.64,.246),Vector3(.20,.056,.093),BRONZE)
	Facets.loft(surface,Vector3(0,1.86,-.03),Vector3(.08,.15,.29),CLOTH)
	for side in [-1.0,1.0]:
		Facets.loft(surface,Vector3(side*.36,1.40,-.01),Vector3(.20,.17,.23),BRONZE)
		Facets.loft(surface,Vector3(side*.37,1.19,.025),Vector3(.13,.22,.15),IRON)
	sentinel=Facets.finish(surface)
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	Facets.loft(surface,Vector3(.06,-.23,.13),Vector3(.122,.20,.14),IRON)
	for y in [-.64,-.14,.38]:
		Facets.loft(surface,Vector3(.09,y,.30),Vector3(.039,.56,.045),Color("#836648"))
	Facets.loft(surface,Vector3(.09,1.00,.30),Vector3(.12,.31,.054),BRONZE)
	spear=Facets.finish(surface)
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	Facets.loft(surface,Vector3(-.05,-.09,.09),Vector3(.295,.44,.142),IRON)
	Facets.loft(surface,Vector3(-.05,-.09,.226),Vector3(.24,.35,.083),BRONZE)
	Facets.loft(surface,Vector3(-.05,-.09,.302),Vector3(.093,.105,.057),IRON.lightened(.18))
	shield=Facets.finish(surface)
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	Facets.loft(surface,Vector3(0,-.16,0),Vector3(.14,.26,.15),IRON)
	Facets.loft(surface,Vector3(0,-.51,0),Vector3(.105,.29,.14),BRONZE)
	Facets.loft(surface,Vector3(0,-.70,.10),Vector3(.12,.106,.22),IRON)
	boot=Facets.finish(surface)

static func bake_wraith() -> void:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	Facets.loft(surface,Vector3(0,.44,-.04),Vector3(.32,.38,.27),Color("#397c83"))
	Facets.loft(surface,Vector3(0,.79,.102),Vector3(.28,.30,.24),MIST)
	Facets.loft(surface,Vector3(0,.71,.30),Vector3(.167,.178,.082),Color("#214651"))
	for side in [-1.0,1.0]:
		Facets.loft(surface,Vector3(.069*side,.75,.357),Vector3(.041,.03,.04),SPIRIT)
		Facets.loft(surface,Vector3(.38*side,.23,.075),Vector3(.17,.17,.19),MIST)
	wraith=Facets.finish(surface)
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(9):
		var a:=TAU*i/9
		var b:=TAU*(i+1)/9
		var top:=Vector3(.39*cos(a),.51,.27*sin(a))
		var next:=Vector3(.39*cos(b),.51,.27*sin(b))
		var torn:=Vector3(.21*cos(a),-.58+.15*sin(i*3.4),.22*sin(a)-.28)
		var cloth:=MIST.darkened(.13*(i%3))
		Facets.face(surface,top,next,torn,cloth)
		Facets.face(surface,top,torn,Vector3(.19*cos(a-.7),-.36,.22*sin(a-.7)-.24),cloth)
	shroud=Facets.finish(surface)
	var veil:=shroud.surface_get_material(0) as StandardMaterial3D
	veil.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	veil.albedo_color=Color(1,1,1,.63)
	veil.emission_enabled=true
	veil.emission=Color("#386d72")
	veil.emission_energy_multiplier=.27
