extends Node3D

const Facets = preload("res://world/visual/faceted_mesh.gd")
const BASALT := Color("#59605f")
const FACE := Color("#7f8277")
const LICHEN := Color("#8c8d66")
const OCHRE := Color("#d19a59")

static var torso_mesh: ArrayMesh
static var arm_mesh: ArrayMesh
static var leg_mesh: ArrayMesh
var pivot: Node3D
var arms: Array[Node3D] = []
var legs: Array[Node3D] = []
var motion := "idle"
var age := 0.0
var cadence := 0.0

func _ready() -> void:
	if torso_mesh == null:
		bake_meshes()
	pivot = Node3D.new()
	add_child(pivot)
	pivot.position.y = .07
	Facets.add_model(pivot, torso_mesh)
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		pivot.add_child(arm)
		arm.position = Vector3(side*.66,1.84,0)
		Facets.add_model(arm, arm_mesh)
		arms.append(arm)
		var leg := Node3D.new()
		pivot.add_child(leg)
		leg.position = Vector3(side*.33, .88, 0)
		Facets.add_model(leg, leg_mesh)
		legs.append(leg)

func play_motion(action: String) -> void:
	motion = action
	age = 0.0

func _process(delta: float) -> void:
	age += delta
	var moving := motion in ["patrol","chase","return"]
	cadence += delta*(6.0 if moving else 2.3)
	var gait := sin(cadence)*(.33 if moving else .045)
	var windup := smoothstep(0.0,.24,age)*(1.0-smoothstep(.25,.52,age)) if motion=="attack" else 0.0
	var impact := smoothstep(.23,.46,age)*(1.0-smoothstep(.46,.81,age)) if motion=="attack" else 0.0
	var stagger := sin(clampf(age/.60,0,1)*PI) if motion=="hit" else 0.0
	var drift := smoothstep(.02,.71,age) if motion=="dead" else 0.0
	pivot.position.y = lerpf(.045 + .035*absf(gait)-.07*impact,.12,drift)
	pivot.rotation = Vector3(.26*impact-.12*windup, .29*windup, .29*stagger+1.32*drift)
	arms[0].rotation = Vector3(-gait+.48*impact, 0, -.11)
	arms[1].rotation = Vector3(gait-2.11*windup-.65*impact, 0, .19+.20*windup)
	legs[0].rotation.x = gait
	legs[1].rotation.x = -gait

static func bake_meshes() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	Facets.loft(surface,Vector3(0,1.06,0),Vector3(.43,.37,.29),BASALT)
	Facets.loft(surface,Vector3(0,1.58,-.02),Vector3(.59,.57,.37),BASALT)
	Facets.loft(surface,Vector3(0,1.69,.24),Vector3(.38,.27,.19),FACE)
	Facets.loft(surface,Vector3(0,2.19,.06),Vector3(.30,.37,.26),FACE)
	Facets.loft(surface,Vector3(0,2.25,.273),Vector3(.21,.095,.118),BASALT.darkened(.34))
	Facets.loft(surface,Vector3(0,1.70,.406),Vector3(.115,.20,.079),OCHRE)
	for side in [-1.0,1.0]:
		Facets.loft(surface,Vector3(side*.12,2.24,.358),Vector3(.061,.032,.045),OCHRE)
		Facets.loft(surface,Vector3(side*.31,1.91,-.19),Vector3(.21,.25,.20),LICHEN)
		Facets.loft(surface,Vector3(side*.35,1.31,.11),Vector3(.15,.246,.234),FACE)
	torso_mesh = Facets.finish(surface)

	surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	Facets.loft(surface,Vector3(0,-.11,0),Vector3(.31,.29,.32),LICHEN)
	Facets.loft(surface,Vector3(.02,-.44,.03),Vector3(.22,.29,.21),BASALT)
	Facets.loft(surface,Vector3(-.04,-.76,.10),Vector3(.26,.32,.25),FACE)
	Facets.loft(surface,Vector3(-.03,-1.04,.19),Vector3(.222,.21,.218),BASALT)
	arm_mesh = Facets.finish(surface)

	surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	Facets.loft(surface,Vector3(0,-.22,0),Vector3(.23,.32,.26),BASALT)
	Facets.loft(surface,Vector3(0,-.60,.009),Vector3(.167,.29,.21),FACE)
	Facets.loft(surface,Vector3(0,-.79,.176),Vector3(.20,.10,.29),BASALT)
	leg_mesh = Facets.finish(surface)
