extends Node3D

const Facets = preload("res://world/visual/faceted_mesh.gd")
const FEATHER := Color("#73686d")
const FLIGHT := Color("#3b4359")
const BONE := Color("#d8c3a1")
const TALON := Color("#b88042")
const FUR := Color("#a18c72")
const STRIPES := Color("#584c40")
const CHIN := Color("#d0bda0")

static var harpy_body: ArrayMesh
static var harpy_wing: ArrayMesh
static var cat_body: ArrayMesh
static var cat_leg: ArrayMesh
static var cat_tail: ArrayMesh
var harpy: bool
var body: Node3D
var joints: Array[Node3D] = []
var tail: Node3D
var motion := "idle"
var age := 0.0
var cycle := 0.0

func _init(is_harpy: bool) -> void:
	harpy = is_harpy

func _ready() -> void:
	body = Node3D.new()
	add_child(body)
	if harpy:
		if harpy_body == null:
			build_harpy()
		Facets.add_model(body, harpy_body)
		for side in [-1.0, 1.0]:
			var wing := Node3D.new()
			body.add_child(wing)
			wing.position = Vector3(side*.27, .35, -.06)
			var feathers := Facets.add_model(wing, harpy_wing)
			feathers.scale.x = side
			joints.append(wing)
	else:
		if cat_body == null:
			build_cat()
		Facets.add_model(body, cat_body)
		for fore in [false, true]:
			for side in [-1.0, 1.0]:
				var leg := Node3D.new()
				body.add_child(leg)
				leg.position = Vector3(side*.21, -.085, .45 if fore else -.49)
				var limb := Facets.add_model(leg, cat_leg)
				limb.rotation.x = PI*.5
				joints.append(leg)
		tail = Node3D.new()
		body.add_child(tail)
		tail.position = Vector3(0, .04, -.76)
		Facets.add_model(tail, cat_tail)
	set_pose()

func play_motion(action: String) -> void:
	motion = action
	age = 0.0

func _process(delta: float) -> void:
	age += delta
	var traveling := motion in ["patrol", "chase", "return"]
	cycle += delta*(9.8 if traveling else 4.5)
	set_pose()

func set_pose() -> void:
	var traveling := motion in ["patrol", "chase", "return"]
	var strike := sin(clampf(age/.66, 0, 1)*PI) if motion=="attack" else 0.0
	var stagger := sin(clampf(age/.50, 0, 1)*PI) if motion=="hit" else 0.0
	var fall := smoothstep(0.0,.62,age) if motion=="dead" else 0.0
	if harpy:
		var beats := cycle+position.z*.19
		var flap := .16+.64*sin(beats)+strike*.51
		body.position.y = lerpf(1.65+.12*cos(beats*.49)-.75*strike-.17*stagger,.26,fall)
		body.rotation = Vector3(-.16+.54*strike,0,.37*stagger+.44*fall)
		joints[0].rotation.z = -lerpf(flap,0.05,fall)
		joints[1].rotation.z = lerpf(flap,0.05,fall)
	else:
		var stride := .51 if traveling else .045
		body.position.y = lerpf(.56+(absf(sin(cycle))*.065 if traveling else sin(cycle)*.014)+.19*strike,.24,fall)
		body.rotation = Vector3(-.27*strike,0,.39*stagger+1.31*fall)
		for i in range(joints.size()):
			var swing := sin(cycle+(PI if i==1 or i==2 else 0.0))*stride
			joints[i].rotation.x = lerpf(swing+(.65 if i>1 else -.30)*strike,.44,fall)
		tail.rotation = Vector3(.24+strike*.42,.24*sin(cycle*.61),0)

static func build_harpy() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	Facets.loft(surface,Vector3(0,.29,.04),Vector3(.39,.44,.30),FEATHER)
	Facets.loft(surface,Vector3(0,-.18,-.15),Vector3(.27,.40,.32),FLIGHT)
	Facets.loft(surface,Vector3(0,.59,.23),Vector3(.251,.253,.243),BONE)
	Facets.loft(surface,Vector3(0,.52,.47),Vector3(.092,.122,.19),TALON)
	for side in [-1.0, 1.0]:
		Facets.loft(surface,Vector3(side*.174,.64,.397),Vector3(.039,.039,.050),FLIGHT)
		Facets.loft(surface,Vector3(side*.22,.70,.06),Vector3(.098,.138,.29),FEATHER)
		Facets.loft(surface,Vector3(side*.156,-.35,.10),Vector3(.077,.23,.085),TALON)
		Facets.loft(surface,Vector3(side*.17,-.54,.22),Vector3(.102,.064,.191),TALON)
		Facets.loft(surface,Vector3(side*.108,-.26,-.34),Vector3(.13,.16,.41),FLIGHT)
	harpy_body = Facets.finish(surface)

	surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var root := Vector3(0,.015,.24)
	var shoulder := Vector3(.46,.16,.30)
	var elbow := Vector3(.92,.17,.21)
	var wrist := Vector3(1.17,.05,-.02)
	var trailing := Vector3(.54,-.05,-.43)
	Facets.face(surface,root,shoulder,trailing,FEATHER)
	Facets.face(surface,shoulder,elbow,trailing,FEATHER)
	Facets.face(surface,elbow,wrist,trailing,FLIGHT)
	Facets.face(surface,root,trailing,Vector3(.11,-.06,-.42),FLIGHT)
	# Narrow primary feathers keep the outline distinct even at low LOD.
	for i in range(6):
		var a := wrist.lerp(trailing,i/6.0)
		var b := wrist.lerp(trailing,(i+1)/6.0)
		var point := Vector3(1.83-i*.17,-.18,-.49-i*.075)
		Facets.face(surface,a,point,b,FLIGHT.lightened(.04*(i%2)))
	harpy_wing = Facets.finish(surface)

static func build_cat() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	Facets.loft(surface,Vector3(0,.02,-.03),Vector3(.27,.29,.85),FUR)
	Facets.loft(surface,Vector3(0,.14,.39),Vector3(.29,.25,.44),FUR)
	Facets.loft(surface,Vector3(0,.22,.66),Vector3(.242,.21,.279),FUR)
	Facets.loft(surface,Vector3(0,.12,.877),Vector3(.178,.102,.182),CHIN)
	Facets.loft(surface,Vector3(0,.17,.993),Vector3(.065,.06,.084),STRIPES)
	for side in [-1.0,1.0]:
		Facets.loft(surface,Vector3(side*.173,.263,.829),Vector3(.047,.032,.047),Color("#d5a357"))
		Facets.loft(surface,Vector3(side*.162,.403,.614),Vector3(.085,.105,.083),STRIPES)
		Facets.loft(surface,Vector3(side*.21,-.004,-.43),Vector3(.13,.202,.38),FUR.darkened(.11))
		Facets.loft(surface,Vector3(side*.17,.220,.294),Vector3(.060,.083,.162),STRIPES)
		Facets.loft(surface,Vector3(side*.17,.218,.005),Vector3(.067,.069,.15),STRIPES)
	cat_body = Facets.finish(surface)
	surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	Facets.loft(surface,Vector3(0,0,.16),Vector3(.099,.11,.26),FUR)
	Facets.loft(surface,Vector3(0,.063,.43),Vector3(.112,.16,.081),CHIN)
	cat_leg = Facets.finish(surface)
	surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	Facets.loft(surface,Vector3(0,.02,-.23),Vector3(.102,.106,.31),FUR)
	Facets.loft(surface,Vector3(.012,.036,-.48),Vector3(.073,.076,.235),STRIPES)
	cat_tail = Facets.finish(surface)
