extends Node3D

const Facets = preload("res://world/visual/faceted_mesh.gd")
const PLUMAGE := Color("#dfd9c7")
const WING := Color("#8293a0")
const TIPS := Color("#344052")
const BILL := Color("#e1a841")
static var body_mesh: ArrayMesh
static var wing_mesh: ArrayMesh
var wings: Array[Node3D] = []
var body: Node3D
var motion := "idle"
var age := 0.0

func _ready() -> void:
	if body_mesh == null:
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		Facets.loft(surface, Vector3(0, 0, -.08), Vector3(.26, .24, .57), PLUMAGE)
		Facets.loft(surface, Vector3(0, .15, .34), Vector3(.17, .19, .25), PLUMAGE)
		Facets.loft(surface, Vector3(0, .12, .58), Vector3(.085, .061, .21), BILL)
		Facets.loft(surface, Vector3(0, .02, -.61), Vector3(.24, .044, .28), WING)
		for side in [-1.0, 1.0]:
			Facets.loft(surface, Vector3(side*.146, .21, .43), Vector3(.034, .039, .045), TIPS)
		body_mesh = Facets.finish(surface)
		surface = SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var shoulder := Vector3(0, .015, .21)
		var elbow := Vector3(.68, .075, .22)
		var wrist := Vector3(1.05, .035, -.01)
		var tip := Vector3(1.43, -.065, -.38)
		var feather := Vector3(.99, -.02, -.41)
		var trailing := Vector3(.46, -.07, -.39)
		var root := Vector3(0, -.035, -.24)
		Facets.face(surface, shoulder, elbow, trailing, WING)
		Facets.face(surface, shoulder, trailing, root, PLUMAGE)
		Facets.face(surface, elbow, wrist, feather, WING)
		Facets.face(surface, elbow, feather, trailing, WING)
		Facets.face(surface, wrist, tip, feather, TIPS)
		wing_mesh = Facets.finish(surface)
	body = Node3D.new()
	add_child(body)
	body.position.y = .92
	Facets.add_model(body, body_mesh)
	for side in [-1.0, 1.0]:
		var pivot := Node3D.new()
		body.add_child(pivot)
		pivot.position.x = side*.17
		var model := Facets.add_model(pivot, wing_mesh)
		model.scale.x = side
		wings.append(pivot)

func play_motion(action: String) -> void:
	motion = action
	age = 0.0

func _process(delta: float) -> void:
	age += delta
	var phase := age*4.7 + fposmod(position.x*.62, TAU)
	var flap := .13 + .57*sin(phase)
	var height := .92 + .13*sin(phase*.5)
	var pitch := .04*cos(phase)
	var roll := .05*sin(phase*.41)
	match motion:
		"attack":
			flap = .30 + .82*sin(age*13.0)
			height -= .53*sin(clampf(age/.76, 0, 1)*PI)
			pitch = .4*sin(clampf(age/.66, 0, 1)*TAU)
		"hit":
			roll = .54*sin(clampf(age/.65, 0, 1)*TAU)
		"dead":
			var fall := smoothstep(0.0, .65, age)
			height = lerpf(height, .21, fall)
			flap = lerpf(flap, .02, fall)
			roll = .39*fall
	body.position.y = height
	body.rotation = Vector3(pitch, 0, roll)
	wings[0].rotation.z = -flap
	wings[1].rotation.z = flap
