extends Node3D

const Facets = preload("res://world/visual/faceted_mesh.gd")
const Crystal = preload("res://world/visual/storm_crystal.gd")
const PLUME := Color("#5d6979")
const WING := Color("#384352")
const IVORY := Color("#d1d0ca")
const IRON := Color("#555459")
const ROCK := Color("#7d786c")
static var tern: ArrayMesh
static var wing: ArrayMesh
static var golem: ArrayMesh
static var foot: ArrayMesh
var flying: bool
var pivot: Node3D
var limbs: Array[Node3D] = []
var phase := 0.0
var elapsed := 0.0
var motion := "idle"

func _init(bird: bool) -> void:
	flying=bird

func _ready() -> void:
	pivot=Node3D.new()
	add_child(pivot)
	if flying:
		if tern==null:
			bake_bird()
		Facets.add_model(pivot,tern)
		for side in [-1.0,1.0]:
			limb(Vector3(side*.16,.04,.03),side,wing)
	else:
		if golem==null:
			bake_golem()
		Facets.add_model(pivot,golem)
		for row in [-1.0,1.0]:
			for side in [-1.0,1.0]:
				limb(Vector3(side*.51,0,row*.53),side,foot)

func limb(origin:Vector3,side:float,asset:ArrayMesh)->void:
	var joint:=Node3D.new()
	pivot.add_child(joint)
	joint.position=origin
	Facets.add_model(joint,asset).scale.x=side
	limbs.append(joint)

func play_motion(action:String)->void:
	motion=action
	elapsed=0.0

func _process(delta:float)->void:
	elapsed+=delta
	var moving:=motion in ["patrol","chase","return"]
	phase+=delta*(9.2 if moving else 3.5)
	var strike:=sin(clampf(elapsed/.72,0,1)*PI) if motion=="attack" else 0.0
	var recoil:=sin(clampf(elapsed/.55,0,1)*PI) if motion=="hit" else 0.0
	var fall:=smoothstep(0,.74,elapsed) if motion=="dead" else 0.0
	if flying:
		var flap:=.18+.51*sin(phase)+.27*strike
		pivot.position=Vector3(.09*sin(phase*.53),lerpf(1.44+.10*cos(phase*.65)-.72*strike,.26,fall),strike*.23)
		pivot.rotation=Vector3(.37*strike,.13*sin(phase*.49),.26*recoil+1.30*fall)
		limbs[0].rotation=Vector3(0,.54*strike,-flap*(1.0-fall))
		limbs[1].rotation=Vector3(0,-.54*strike,flap*(1.0-fall))
	else:
		var gait:=sin(phase)*(.43 if moving else .04)
		pivot.position.y=lerpf(.51+absf(gait)*.12+.15*strike,.22,fall)
		pivot.rotation=Vector3(.31*strike,0,.23*recoil+.55*fall)
		for i in range(limbs.size()):
			var swing:=gait if i==0 or i==3 else -gait
			limbs[i].rotation.x=lerpf(swing-.90*strike if i>=2 else swing,.48,fall)

static func bake_bird() -> void:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	Facets.loft(surface,Vector3(0,0,-.13),Vector3(.22,.19,.57),PLUME)
	Facets.loft(surface,Vector3(0,.11,.29),Vector3(.15,.15,.22),IVORY)
	Facets.loft(surface,Vector3(0,.095,.47),Vector3(.062,.07,.22),Color("#d19550"))
	for side in [-1.0,1.0]:
		Facets.loft(surface,Vector3(.13*side,.15,.40),Vector3(.034,.037,.035),WING)
		Facets.loft(surface,Vector3(.10*side,-.02,-.61),Vector3(.105,.034,.37),WING)
	tern=Facets.finish(surface)
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var root:=Vector3(0,0,.24)
	var wrist:=Vector3(.62,.07,.15)
	var elbow:=Vector3(1.13,.04,-.10)
	var tail:=Vector3(.29,.04,-.36)
	Facets.face(surface,root,wrist,tail,PLUME)
	Facets.face(surface,wrist,elbow,tail,WING)
	for i in range(5):
		var a:=elbow.lerp(tail,i/5.0)
		var b:=elbow.lerp(tail,(i+1)/5.0)
		var tip:=Vector3(1.72-i*.19,-.07,-.44-i*.021)
		Facets.face(surface,a,tip,b,IVORY if i<2 else WING.lightened(.12))
	wing=Facets.finish(surface)

static func bake_golem() -> void:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	Facets.loft(surface,Vector3(0,.31,-.11),Vector3(.63,.44,.84),IRON)
	Facets.loft(surface,Vector3(0,.15,.60),Vector3(.37,.32,.39),ROCK)
	Facets.loft(surface,Vector3(0,.20,.90),Vector3(.21,.12,.14),IRON)
	for side in [-1.0,1.0]:
		Facets.loft(surface,Vector3(.41*side,.26,.40),Vector3(.32,.42,.40),ROCK)
		Facets.loft(surface,Vector3(.13*side,.23,.97),Vector3(.058,.039,.05),Crystal.QUARTZ)
		Crystal.prism(surface,Vector3(.27*side,.44,-.34),Vector3(.33*side,1.15,-.49),.16)
	Crystal.prism(surface,Vector3(0,.54,.04),Vector3(.14,1.31,.08),.21)
	golem=Facets.finish(surface)
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	Facets.loft(surface,Vector3(.05,-.09,0),Vector3(.20,.24,.23),IRON)
	Facets.loft(surface,Vector3(.10,-.35,.11),Vector3(.20,.24,.28),ROCK)
	Facets.loft(surface,Vector3(.13,-.49,.155),Vector3(.20,.11,.28),IRON)
	foot=Facets.finish(surface)
