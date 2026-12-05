extends RefCounted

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

# A tapered six-sided profile, for drawing low-poly body parts.
static func loft(surface: SurfaceTool, center: Vector3, size: Vector3, color: Color) -> void:
	for i in range(6):
		var a := TAU*i/6.0
		var b := TAU*(i+1)/6.0
		var left := center + Vector3(cos(a)*size.x, sin(a)*size.y, 0)
		var right := center + Vector3(cos(b)*size.x, sin(b)*size.y, 0)
		var shade := color.darkened(.16 if sin((a+b)*.5) < 0.0 else .02)
		face(surface, left, right, center + Vector3(0, 0, size.z), shade)
		face(surface, right, left, center - Vector3(0, 0, size.z), shade)
