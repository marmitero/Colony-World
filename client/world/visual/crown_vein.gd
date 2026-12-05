extends Node3D

const Facets = preload("res://world/visual/faceted_mesh.gd")
static var deposit: ArrayMesh

func _ready() -> void:
	if deposit == null:
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		Facets.loft(surface,Vector3(-.21,.22,-.07),Vector3(.46,.25,.51),Color("#615f59"))
		Facets.loft(surface,Vector3(.27,.23,.08),Vector3(.40,.27,.38),Color("#777265"))
		Facets.loft(surface,Vector3(.09,.31,-.22),Vector3(.32,.22,.38),Color("#535957"))
		for shard in [
			[Vector3(-.22,.75,.04),Vector3(-.36,.36,.03),.126],
			[Vector3(.18,.88,-.06),Vector3(.10,.37,.015),.16],
			[Vector3(.41,.66,.20),Vector3(.29,.33,.18),.11],
			[Vector3(-.06,.62,.31),Vector3(-.14,.31,.21),.106],
		]:
			crystal(surface,shard[0],shard[1],shard[2])
		deposit = Facets.finish(surface)
	Facets.add_model(self,deposit)

static func crystal(surface: SurfaceTool, tip: Vector3, root: Vector3, radius: float) -> void:
	var rim := root.lerp(tip,.67)
	var colors := [Color("#a36e3d"),Color("#be9b67"),Color("#d7b780"),Color("#b08b53"),Color("#825a35")]
	for i in range(colors.size()):
		var a := TAU*i/colors.size()
		var b := TAU*(i+1)/colors.size()
		var da := Vector3(cos(a),0,sin(a))*radius
		var db := Vector3(cos(b),0,sin(b))*radius
		Facets.face(surface,root+da,rim+da,rim+db,colors[i])
		Facets.face(surface,root+da,rim+db,root+db,colors[i])
		Facets.face(surface,rim+da,tip,rim+db,colors[i].lightened(.13))
