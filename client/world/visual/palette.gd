extends RefCounted

const CoastalReflection=preload("res://world/visual/coastal_reflection.gd")
const Ground=preload("res://world/visual/ground.gdshader")
const DayPanorama=preload("res://world/visual/day_sky.png")
const Water=preload("res://water.gdshader")
const Leaves=preload("res://world/visual/leaves.gdshader")
const Grass=preload("res://world/visual/grass.gdshader")

var ground_materials:Dictionary={}
var foliage_materials:Dictionary={}
var water_materials:Dictionary={}
var grass_material:ShaderMaterial
var tuft_mesh:ArrayMesh
var low:=false

func sky() -> Sky:
	var result:=Sky.new()
	result.radiance_size=Sky.RADIANCE_SIZE_64
	var material:=PanoramaSkyMaterial.new()
	material.panorama=DayPanorama
	result.sky_material=material
	return result

func sky_dome()->MeshInstance3D:
	# Keep the visible background independent of the renderer's sky/fog pass.
	var sphere:=SphereMesh.new()
	sphere.radius=520
	sphere.height=1040
	sphere.radial_segments=48
	sphere.rings=24
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=DayPanorama
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode=BaseMaterial3D.CULL_FRONT
	mat.depth_draw_mode=BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.disable_fog=true
	var dome:=MeshInstance3D.new()
	dome.name="CeuPanoramico"
	dome.layers=CoastalReflection.EXCLUDED_LAYER
	dome.mesh=sphere
	dome.material_override=mat
	dome.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return dome

func ground(distant:bool,road:bool)->ShaderMaterial:
	var id:=Vector2i(int(distant),int(road))
	if not ground_materials.has(id):
		var mat:=ShaderMaterial.new()
		mat.shader=Ground
		mat.set_shader_parameter("detail",not low and not distant)
		mat.set_shader_parameter("soil",.85 if road else .25)
		ground_materials[id]=mat
	return ground_materials[id]

func water(color:Color,sea:bool=false,distant:bool=false,mode:String="",current:float=0.0)->ShaderMaterial:
	var id:=str(color)+str(sea)+str(distant)+mode+str(current)
	if not water_materials.has(id):
		var mat:=ShaderMaterial.new()
		mat.shader=Water
		mat.set_shader_parameter("reflect_sky",true)
		mat.set_shader_parameter("sky_panorama",DayPanorama)
		mat.set_shader_parameter("deep_color",color)
		mat.set_shader_parameter("glow_color",color.lerp(Color("#81aeb0"),.48))
		mat.set_shader_parameter("wave_height",.12 if mode in ["sea","ocean"] else .045 if sea else 0.0)
		mat.set_shader_parameter("profile",1 if mode=="river" else 2 if mode=="sea" else 3 if mode=="pond" else 4 if mode=="ocean" else 0)
		mat.set_shader_parameter("flow_rate",current)
		mat.set_shader_parameter("shoreline",sea)
		mat.set_shader_parameter("fine_ripples",not low and not distant)
		mat.set_meta("distant",distant)
		water_materials[id]=mat
	return water_materials[id]

func dress_tree(tree:Node3D)->void:
	for child in tree.find_children("*","MeshInstance3D",true,false):
		var leaf_mesh:=child as MeshInstance3D
		for surface in range(leaf_mesh.mesh.get_surface_count()):
			var source:=leaf_mesh.get_active_material(surface) as StandardMaterial3D
			if source==null or not source.resource_name.to_lower().contains("leav") or source.albedo_texture==null:continue
			if not foliage_materials.has(source):
				var mat:=ShaderMaterial.new()
				mat.shader=Leaves
				mat.set_shader_parameter("leaf_texture",source.albedo_texture)
				mat.set_shader_parameter("leaf_color",source.albedo_color)
				mat.set_shader_parameter("wind_strength",.45 if low else 1.0)
				foliage_materials[source]=mat
			leaf_mesh.set_surface_override_material(surface,foliage_materials[source])
			leaf_mesh.extra_cull_margin=.4

func build_tuft()->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(4):
		var angle:=float(i)*2.4
		var side:=Vector3(cos(angle),0,sin(angle))
		var center:=Vector3(sin(angle),0,cos(angle))*.09
		var bottom:=side*.048
		var middle:=center+Vector3.UP*(.20+.025*i)+side*.05
		var tip:=center+Vector3.UP*(.36+.045*i)+side*.13
		for p in [center-bottom,middle-side*.027,center+bottom,center+bottom,middle-side*.027,middle+side*.027,
				middle-side*.027,tip,middle+side*.027]:
			st.add_vertex(p)
	st.generate_normals()
	grass_material=ShaderMaterial.new()
	grass_material.shader=Grass
	grass_material.set_shader_parameter("wind_strength",.35 if low else 1.0)
	st.set_material(grass_material)
	tuft_mesh=st.commit()

func dress_cell(parent:Node3D,surfaces:Array,terrain:RefCounted,cell:Vector2i)->void:
	if tuft_mesh==null:build_tuft()
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash(cell)
	var transforms:Array[Transform3D]=[]
	var colors:Array[Color]=[]
	for surface in surfaces:
		if not surface.get("grass",false):continue
		var tint:=Color(surface["color"])
		var vertices:Array=surface["vertices"]
		for face in surface["faces"]:
			var a:Array=vertices[face[0]]
			var b:Array=vertices[face[1]]
			var c:Array=vertices[face[2]]
			var origin:=Vector2(a[0],a[2])
			var ab:=Vector2(b[0],b[2])-origin
			var ac:=Vector2(c[0],c[2])-origin
			var count:=clampi(roundi(absf(ab.cross(ac))*.20),1,9)
			for i in range(count):
				var u:=rng.randf()
				var v:=rng.randf()
				if u+v>1.0:
					u=1.0-u
					v=1.0-v
				var point:=origin+ab*u+ac*v
				var density:=.45+.26*sin(point.x*.41+point.y*.18)+.14*cos(point.y*.35-point.x*.23)
				if rng.randf()>density or not terrain.decorated(point):continue
				var scale:=rng.randf_range(.55,1.3)
				var basis:=Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*scale)
				var y:=float(a[1])+u*(float(b[1])-float(a[1]))+v*(float(c[1])-float(a[1]))
				transforms.append(Transform3D(basis,Vector3(point.x,y-.008,point.y)))
				colors.append(tint.lerp(Color("#8e9750"),rng.randf_range(.2,.72)).darkened(rng.randf_range(.02,.18)))
	if transforms.is_empty():return
	var multimesh:=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.use_colors=true
	multimesh.mesh=tuft_mesh
	multimesh.instance_count=transforms.size()
	for i in range(transforms.size()):
		multimesh.set_instance_transform(i,transforms[i])
		multimesh.set_instance_color(i,colors[i])
	var group:=MultiMeshInstance3D.new()
	group.layers=CoastalReflection.EXCLUDED_LAYER
	group.name="Grama"
	group.multimesh=multimesh
	group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(group)
	limit_grass(group)

func dress_bank(parent:Node3D,points:Array,sizes:Array,cell:Vector2i)->void:
	if points.is_empty():return
	if tuft_mesh==null:build_tuft()
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash(cell)+29
	var plant:=MultiMesh.new()
	plant.transform_format=MultiMesh.TRANSFORM_3D
	plant.use_colors=true
	plant.mesh=tuft_mesh
	plant.instance_count=points.size()
	for i in range(points.size()):
		var size:float=sizes[i]
		var basis:=Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(.66,2.4,.66)*size)
		plant.set_instance_transform(i,Transform3D(basis,points[i]))
		plant.set_instance_color(i,Color("#647042").lerp(Color("#ae9b56"),rng.randf_range(.15,.75)))
	var group:=MultiMeshInstance3D.new()
	group.layers=CoastalReflection.EXCLUDED_LAYER
	group.name="Juncos"
	group.multimesh=plant
	group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(group)
	limit_grass(group)

func limit_grass(group:MultiMeshInstance3D)->void:
	group.visibility_range_end=22.0 if low else 39.0
	group.visibility_range_end_margin=4.0
	group.multimesh.visible_instance_count=ceili(group.multimesh.instance_count*.34) if low else -1

func set_low(value:bool)->void:
	low=value
	if grass_material!=null:grass_material.set_shader_parameter("wind_strength",.35 if low else 1.0)
	for id in ground_materials:
		ground_materials[id].set_shader_parameter("detail",not low and id.x==0)
	for mat in water_materials.values():
		mat.set_shader_parameter("fine_ripples",not low and not mat.get_meta("distant"))
	for mat in foliage_materials.values():
		mat.set_shader_parameter("wind_strength",.45 if low else 1.0)
