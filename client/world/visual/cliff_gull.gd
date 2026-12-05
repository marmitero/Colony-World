extends Node3D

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
		loft(surface, Vector3(0, 0, -.08), Vector3(.26, .24, .57), PLUMAGE)
		loft(surface, Vector3(0, .15, .34), Vector3(.17, .19, .25), PLUMAGE)
		loft(surface, Vector3(0, .12, .58), Vector3(.085, .061, .21), BILL)
		loft(surface, Vector3(0, .02, -.61), Vector3(.24, .044, .28), WING)
		for side in [-1.0, 1.0]:
			loft(surface, Vector3(side*.146, .21, .43), Vector3(.034, .039, .045), TIPS)
		body_mesh = finish(surface)
		surface = SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var shoulder := Vector3(0, .015, .21)
		var elbow := Vector3(.68, .075, .22)
		var wrist := Vector3(1.05, .035, -.01)
		var tip := Vector3(1.43, -.065, -.38)
		var feather := Vector3(.99, -.02, -.41)
		var trailing := Vector3(.46, -.07, -.39)
		var root := Vector3(0, -.035, -.24)
		face(surface, shoulder, elbow, trailing, WING)
		face(surface, shoulder, trailing, root, PLUMAGE)
		face(surface, elbow, wrist, feather, WING)
		face(surface, elbow, feather, trailing, WING)
		face(surface, wrist, tip, feather, TIPS)
		wing_mesh = finish(surface)
	body = Node3D.new()
	add_child(body)
	body.position.y = .92
	add_model(body, body_mesh)
	for side in [-1.0, 1.0]:
		var pivot := Node3D.new()
		body.add_child(pivot)
		pivot.position.x = side*.17
		var model := add_model(pivot, wing_mesh)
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

static func add_model(parent: Node3D, mesh: ArrayMesh) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	parent.add_child(instance)
	return instance

static func finish(surface: SurfaceTool) -> ArrayMesh:
	surface.generate_normals()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = .85
	surface.set_material(material)
	return surface.commit()

static func face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	for vertex in [a, b, c]:
		surface.set_color(color)
		surface.add_vertex(vertex)

# A tapered six-sided profile, shared by the body, tail, bill and eye patches.
static func loft(surface: SurfaceTool, center: Vector3, size: Vector3, color: Color) -> void:
	for i in range(6):
		var a := TAU*i/6.0
		var b := TAU*(i+1)/6.0
		var left := center + Vector3(cos(a)*size.x, sin(a)*size.y, 0)
		var right := center + Vector3(cos(b)*size.x, sin(b)*size.y, 0)
		var shade := color.darkened(.16 if sin((a+b)*.5) < 0.0 else .02)
		face(surface, left, right, center + Vector3(0, 0, size.z), shade)
		face(surface, right, left, center - Vector3(0, 0, size.z), shade)
