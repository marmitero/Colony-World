extends Node3D

const Facets = preload("res://world/visual/faceted_mesh.gd")
static var frame: ArrayMesh
static var glass: ArrayMesh

func _ready()->void:
	if frame==null:
		bake()
	Facets.add_model(self,frame)
	Facets.add_model(self,glass)

static func bake()->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var copper:=Color("#90633b")
	var dark:=Color("#4d413b")
	Facets.loft(st,Vector3(0,.10,0),Vector3(.32,.10,.27),dark)
	Facets.loft(st,Vector3(0,.29,0),Vector3(.12,.18,.13),copper)
	Facets.loft(st,Vector3(0,.47,0),Vector3(.29,.08,.26),dark)
	Facets.loft(st,Vector3(0,.98,0),Vector3(.34,.14,.29),copper)
	Facets.loft(st,Vector3(0,1.11,0),Vector3(.14,.16,.14),dark)
	for angle in range(6):
		var theta:=TAU*angle/6.0
		Facets.loft(st,Vector3(.22*cos(theta),.70,.22*sin(theta)),Vector3(.032,.242,.034),copper)
	frame=Facets.finish(st)
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Facets.loft(st,Vector3(0,.69,0),Vector3(.19,.245,.19),Color("#ffe4ae"))
	glass=Facets.finish(st)
	var material:=glass.surface_get_material(0) as StandardMaterial3D
	material.emission_enabled=true
	material.emission=Color("#eeb856")
	material.emission_energy_multiplier=.28
