extends RefCounted

const CoastalReflection=preload("res://world/visual/coastal_reflection.gd")
const Ground=preload("res://world/visual/ground.gdshader")
const DaylightSky=preload("res://world/visual/daylight_sky.gdshader")
const DayPanorama=preload("res://world/visual/day_sky.png")
const CloudDensity=preload("res://world/visual/cloud_density.png")
const Water=preload("res://water.gdshader")
const Timber=preload("res://world/visual/timber_pier.gd")
const Leaves=preload("res://world/visual/leaves.gdshader")
const Grass=preload("res://world/visual/grass.gdshader")

var timber_materials:Dictionary={}
var ground_materials:Dictionary={}
var foliage_materials:Dictionary={}
var water_materials:Dictionary={}
var grass_material:ShaderMaterial
var tuft_mesh:ArrayMesh
var wildflower_mesh:ArrayMesh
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
	var mat:=ShaderMaterial.new()
	mat.shader=DaylightSky
	mat.set_shader_parameter("cloud_density",CloudDensity)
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
		mat.set_shader_parameter("cloud_density",CloudDensity)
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

func dress_timber(model:Node3D,sea_level:float,horizontal:bool)->void:
	for child in model.find_children("*","MeshInstance3D",true,false):
		var piece:=child as MeshInstance3D
		if piece.mesh==null:continue
		for surface in piece.mesh.get_surface_count():
			var source:=piece.get_active_material(surface) as StandardMaterial3D
			if source==null or source.albedo_texture!=null:continue
			if not source.resource_name.to_lower().contains("wood"):continue
			var material_id:=str(source.albedo_color)+str(horizontal)
			if not timber_materials.has(material_id):
				var timber:=Timber.material(sea_level,false)
				timber.set_shader_parameter("model_timber",true)
				timber.set_shader_parameter("timber_tint",source.albedo_color)
				timber.set_shader_parameter("horizontal_timber",horizontal)
				timber_materials[material_id]=timber
			piece.set_surface_override_material(surface,timber_materials[material_id])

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
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(3):
		var angle:=float(i)*2.4
		var stem:=Vector3(cos(angle)*.10,.29+.056*i,sin(angle)*.10)
		var side:=Vector3(cos(angle),0,sin(angle))*.015
		for vertex in [Vector3.ZERO-side,Vector3.ZERO+side,stem]:
			st.add_vertex(vertex)
		for petal in range(5):
			var a:=TAU*petal/5.0+angle
			var b:=a+TAU/5.0
			st.add_vertex(stem)
			st.add_vertex(stem+Vector3(cos(a),.22,sin(a))*.072)
			st.add_vertex(stem+Vector3(cos(b),.22,sin(b))*.072)
	st.generate_normals()
	st.set_material(grass_material)
	wildflower_mesh=st.commit()

func dress_cell(parent:Node3D,terrain:RefCounted,cell:Vector2i,cell_size:float)->void:
	if tuft_mesh==null:build_tuft()
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash(cell)
	var transforms:Array[Transform3D]=[]
	var colors:Array[Color]=[]
	var flowers:Array[Transform3D]=[]
	var flower_colors:Array[Color]=[]
	var slots:=24
	var spacing:=cell_size/slots
	var origin:=Vector2(cell)*cell_size
	for x in range(slots):
		for z in range(slots):
			var jitter:=Vector2(rng.randf_range(.08,.92),rng.randf_range(.08,.92))
			var point:=origin+(Vector2(x,z)+jitter)*spacing
			var meadow:=sin(point.x*.21+sin(point.y*.18))+cos(point.y*.30-point.x*.11)
			var density:=lerpf(.30,.93,smoothstep(-1.5,1.45,meadow))
			if rng.randf()>density:continue
			var ground:Vector4=terrain.grass_sample(point)
			if not is_finite(ground.w):continue
			var size:=rng.randf_range(.56,1.25)
			var basis:=Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(
				Vector3(size, size*rng.randf_range(.75,1.42),size))
			transforms.append(Transform3D(basis,Vector3(point.x,ground.w-.008,point.y)))
			var tint:=Color(ground.x,ground.y,ground.z)
			var foliage:=Color("#9ba358").lerp(Color("#728c42"),smoothstep(-.75,1.3,meadow))
			colors.append(tint.lerp(foliage,rng.randf_range(.32,.78)).darkened(rng.randf_range(.01,.16)))
			if meadow>.45 and (x*11+z*7)%23==0:
				flowers.append(Transform3D(basis,Vector3(point.x+.11,ground.w-.005,point.y)))
				flower_colors.append(Color("#bdab7e").lerp(Color("#b98a6a"),rng.randf()))
	for i in range(transforms.size()-1,0,-1):
		var j:=rng.randi_range(0,i)
		var transform:=transforms[i]
		var color:=colors[i]
		transforms[i]=transforms[j]
		colors[i]=colors[j]
		transforms[j]=transform
		colors[j]=color
	add_plant_group(parent,"Grama",tuft_mesh,transforms,colors)
	add_plant_group(parent,"FloresSilvestres",wildflower_mesh,flowers,flower_colors)

func add_plant_group(parent:Node3D,label:String,mesh:ArrayMesh,transforms:Array[Transform3D],colors:Array[Color])->void:
	if transforms.is_empty():return
	var multimesh:=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.use_colors=true
	multimesh.mesh=mesh
	multimesh.instance_count=transforms.size()
	for i in range(transforms.size()):
		multimesh.set_instance_transform(i,transforms[i])
		multimesh.set_instance_color(i,colors[i])
	var group:=MultiMeshInstance3D.new()
	group.layers=CoastalReflection.EXCLUDED_LAYER
	group.name=label
	group.multimesh=multimesh
	group.extra_cull_margin=.55
	group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(group)
	limit_grass(group)

func dress_bank(parent:Node3D,points:Array,sizes:Array,cell:Vector2i)->void:
	if points.is_empty():return
	if tuft_mesh==null:build_tuft()
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash(cell)+29
	var transforms:Array[Transform3D]=[]
	var colors:Array[Color]=[]
	for i in range(points.size()):
		var size:float=sizes[i]
		var basis:=Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(.66,2.4,.66)*size)
		transforms.append(Transform3D(basis,points[i]))
		colors.append(Color("#647042").lerp(Color("#ae9b56"),rng.randf_range(.15,.75)))
	add_plant_group(parent,"Juncos",tuft_mesh,transforms,colors)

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
