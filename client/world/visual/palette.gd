extends RefCounted

const CoastalReflection=preload("res://world/visual/coastal_reflection.gd")
const Namaqualand=preload("res://world/visual/namaqualand.gd")
const Biomes=preload("res://world/visual/world_biomes.gd")
const Ground=preload("res://world/visual/ground.gdshader")
const DaylightSky=preload("res://world/visual/daylight_sky.gdshader")
const DayPanorama=preload("res://world/visual/day_sky.png")
const CloudDensity=preload("res://world/visual/cloud_density.png")
const Water=preload("res://water.gdshader")
const Timber=preload("res://world/visual/timber_pier.gd")
const Leaves=preload("res://world/visual/leaves.gdshader")
const Grass=preload("res://world/visual/grass.gdshader")
const Fern=preload("res://world/forest_assets/fern.glb")

var biomes:=Biomes.new()
var timber_materials:Dictionary={}
var ground_materials:Dictionary={}
var foliage_materials:Dictionary={}
var geology_materials:Dictionary={}
var water_materials:Dictionary={}
var grass_material:ShaderMaterial
var tuft_mesh:ArrayMesh
var low_tuft_mesh:ArrayMesh
var reed_mesh:ArrayMesh
var wildflower_mesh:ArrayMesh
const FlowerColors := [
	[Color("#ffc84a"),Color("#ec668f"),Color("#fff2bc")],
	[Color("#9963dd"),Color("#e46cae"),Color("#dec8fc")],
	[Color("#ffbe3f"),Color("#ff9455"),Color("#cb67d9")],
	[Color("#fbb944"),Color("#fb895e"),Color("#ffe2a2")],
	[Color("#c86bd8"),Color("#8b7ae2"),Color("#e6adef")],
	[Color("#f9d259"),Color("#ec649a"),Color("#c4a0f2")],
	[Color("#a48aec"),Color("#e581c2"),Color("#cbd5ff")],
	[Color("#ffac62"),Color("#b977df"),Color("#ffe7ae")],
	[Color("#f5a761"),Color("#c379d6"),Color("#ffd182")],
]
const FlowerDensity := [.83,.70,1.0,.74,.72,.80,.65,.68,.47]
const FlowerLimit := 52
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

func ground(distant:bool,road:bool,meadow:bool,trails:RefCounted=null,rock:bool=false,nama_profile:int=0)->ShaderMaterial:
	var id:=Vector4i(int(distant),int(road),int(meadow)+2*int(rock)+4*nama_profile,int(trails!=null))
	if not ground_materials.has(id):
		var mat:=ShaderMaterial.new()
		mat.shader=Ground
		mat.set_shader_parameter("detail",not low and not distant)
		mat.set_shader_parameter("soil",.85 if road else .25)
		mat.set_shader_parameter("meadow",meadow)
		mat.set_shader_parameter("exposed_rock",rock)
		if trails!=null:
			mat.set_shader_parameter("use_trails",true)
			trails.bind(mat)
			biomes.bind_grade(mat)
		Namaqualand.bind_ground(mat,nama_profile)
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

func dress_rock(model:Node3D,region:String,casts_shadow:bool)->void:
	# Grade the scans against the existing local ground palettes and keep their baked surface maps.
	var tints:={
		"muralha":Color("#e2b6a0"), "escarpa_vento":Color("#c1beb0"),
		"falesias_trovao":Color("#b0bdc1"), "vale_abismo":Color("#a29a96"),
	}
	var tint:Color=tints.get(region,Color.WHITE)
	if not geology_materials.has(region):geology_materials[region]={}
	var cache:Dictionary=geology_materials[region]
	for rock:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if not casts_shadow:rock.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for surface in rock.mesh.get_surface_count():
			var source:=rock.get_active_material(surface) as StandardMaterial3D
			if source==null:continue
			if not cache.has(source):
				var stone:=source.duplicate() as StandardMaterial3D
				stone.albedo_color*=tint
				cache[source]=stone
			rock.set_surface_override_material(surface,cache[source])

func dress_tree(tree:Node3D,woody:bool=false,tall_tree:bool=false)->void:
	for child in tree.find_children("*","MeshInstance3D",true,false):
		var leaf_mesh:=child as MeshInstance3D
		for surface in range(leaf_mesh.mesh.get_surface_count()):
			var source:=leaf_mesh.get_active_material(surface) as StandardMaterial3D
			if source==null or source.albedo_texture==null:continue
			if not woody and not source.resource_name.to_lower().contains("leav"):continue
			if not foliage_materials.has(source):
				var mat:=ShaderMaterial.new()
				mat.shader=Leaves
				mat.set_shader_parameter("leaf_texture",source.albedo_texture)
				mat.set_shader_parameter("leaf_color",source.albedo_color)
				mat.set_shader_parameter("wind_strength",.45 if low else 1.0)
				if woody:
					var height:=leaf_mesh.mesh.get_aabb().end.y
					mat.set_shader_parameter("woody_plant",true)
					mat.set_shader_parameter("canopy_range",Vector2(height*(.46 if tall_tree else .18),height))
					mat.set_shader_parameter("bend_strength",.14 if tall_tree else .09)
				foliage_materials[source]=mat
			leaf_mesh.set_surface_override_material(surface,foliage_materials[source])
			leaf_mesh.extra_cull_margin=.4
			if woody and not tall_tree:
				leaf_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func build_tuft()->void:
	grass_material=ShaderMaterial.new()
	grass_material.shader=Grass
	update_grass_material()
	tuft_mesh=build_blade_mesh(10,3,false)
	low_tuft_mesh=build_blade_mesh(5,2,false)
	reed_mesh=build_blade_mesh(5,2,true)

	wildflower_mesh=build_wildflowers()

func build_wildflowers()->ArrayMesh:
	var mesh:=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var angle:=float(i)*2.4
		var radial:=Vector3(cos(angle),0,sin(angle))
		var side:=Vector3(-radial.z,0,radial.x)*.015
		var bloom:=radial*.17+Vector3.UP*(.55+.105*i)
		flower_face(mesh,Vector3.ZERO-side,Vector3.ZERO+side,bloom,.25)
		var joint:=bloom*.42
		flower_face(mesh,joint,joint+Vector3.UP*.14,joint+radial*.14+Vector3.UP*.12,.25)
		for petal in 5:
			var a:=angle+TAU*petal/5.0
			var ray:=Vector3(cos(a),0,sin(a))
			var edge:=Vector3(-ray.z,0,ray.x)
			var outer:=bloom+ray*.084+Vector3.UP*.028
			flower_face(mesh,bloom+edge*.015,outer+edge*.040,outer+ray*.038,.98)
			flower_face(mesh,bloom+edge*.015,outer+ray*.038,outer-edge*.040,.98)
			var end:=a+TAU/5.0
			flower_face(mesh,bloom+Vector3.UP*.018,bloom+ray*.030+Vector3.UP*.013,
				bloom+Vector3(cos(end),.43,sin(end))*.030,.62)
	mesh.generate_normals()
	mesh.set_material(grass_material)
	return mesh.commit()

func flower_face(mesh:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,part:float)->void:
	for point in [a,b,c]:
		mesh.set_uv(Vector2(part,clampf(point.y/.83,0,1)))
		mesh.add_vertex(point)

func build_blade_mesh(blades:int,segments:int,reed:bool)->ArrayMesh:
	var mesh:=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for blade in blades:
		var angle:=float(blade)*2.39996
		var radial:=Vector3(cos(angle),0,sin(angle))
		var side:=Vector3(-radial.z,0,radial.x)
		var height:=lerpf(.29,.86,float((blade*7)%11)/10.0)
		var root:=radial*(.025+.022*float(blade%5))
		var arch:=height*lerpf(.30,.62,float((blade*3)%7)/6.0)
		var width:=lerpf(.032,.054,float((blade*5)%9)/8.0)
		if segments==2 and not reed:
			root*=1.48
			width*=1.23
		if reed:
			arch*=.43
			width*=.74
		for row in segments:
			var a:=float(row)/segments
			var b:=float(row+1)/segments
			var lower:=root+radial*(arch*a*a)+Vector3.UP*(height*a)
			var upper:=root+radial*(arch*b*b)+Vector3.UP*(height*b)
			var bottom:=side*width*(1.0-a*.79)*.5
			if row==segments-1:
				emit_blade_vertex(mesh,lower-bottom,a)
				emit_blade_vertex(mesh,upper,b)
				emit_blade_vertex(mesh,lower+bottom,a)
			else:
				var top:=side*width*(1.0-b*.79)*.5
				emit_blade_vertex(mesh,lower-bottom,a)
				emit_blade_vertex(mesh,upper-top,b)
				emit_blade_vertex(mesh,lower+bottom,a)
				emit_blade_vertex(mesh,lower+bottom,a)
				emit_blade_vertex(mesh,upper-top,b)
				emit_blade_vertex(mesh,upper+top,b)
	mesh.generate_normals()
	mesh.set_material(grass_material)
	return mesh.commit()

func emit_blade_vertex(mesh:SurfaceTool,point:Vector3,height:float)->void:
	mesh.set_uv(Vector2(0,height))
	mesh.add_vertex(point)

func cover_at(point:Vector2)->float:
	var field:=sin(point.x*.125+sin(point.y*.081)*1.4)+.72*cos(point.y*.19-point.x*.087)
	var flecks:=.18*sin(point.x*.65+point.y*.44)*cos(point.y*.61-point.x*.21)
	return smoothstep(-1.4,1.44,field+flecks)

func dress_cell(parent:Node3D,terrain:RefCounted,cell:Vector2i,cell_size:float,section:int,region:String="bravamar")->void:
	if tuft_mesh==null:build_tuft()
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash(Vector3i(cell.x,cell.y,section))
	var transforms:Array[Transform3D]=[]
	var colors:Array[Color]=[]
	var flowers:Array[Transform3D]=[]
	var flower_rng:=RandomNumberGenerator.new()
	flower_rng.seed=hash(Vector3i(cell.x,cell.y,section+3079))
	var biome:int=Biomes.PROFILES.get(region,0)
	var flower_palette:Array=FlowerColors[biome]
	var flower_density:float=FlowerDensity[biome]
	var flower_colors:Array[Color]=[]
	var fern_count:=0
	var sector:=cell_size*.5
	var origin:=Vector2(cell)*cell_size+Vector2(section%2,section>>1)*sector
	var center:=Vector3(origin.x+sector*.5,0,origin.y+sector*.5)
	# Each 12 m tile is built independently to keep long streaming jobs bounded.
	const SLOTS:=24
	var spacing:=sector/SLOTS
	for x in SLOTS:
		for z in SLOTS:
			# Height and color vary in patches while every eligible site is planted.
			var jitter:=Vector2(rng.randf_range(.18,.82),rng.randf_range(.18,.82))
			var corner:=origin+Vector2(x,z)*spacing
			var point:=corner+jitter*spacing
			var ground:Vector4=terrain.grass_sample(point)
			if not is_finite(ground.w):
				point=corner+Vector2.ONE*(spacing*.5)
				ground=terrain.grass_sample(point)
				if not is_finite(ground.w):continue
			var cover:=cover_at(point)
			var spread:=rng.randf_range(1.0,1.51)
			var size:=rng.randf()
			var shelter:=.5+.5*sin(point.x*.027+sin(point.y*.033)*1.9)
			var height:=lerpf(.34,1.20,pow(size,1.36))*lerpf(.78,1.12,cover)*lerpf(.92,1.12,shelter)
			var basis:=Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(spread,height,spread))
			transforms.append(Transform3D(basis,Vector3(point.x,ground.w-.012,point.y)-center))
			var transition:=biomes.grade_at(point)
			var tint:=Color(ground.x,ground.y,ground.z).lerp(Color(transition,1.0),transition.a)
			var verdant:=Color("#6d854b").lerp(Color("#a4a260"),rng.randf())
			var straw:=Color("#c0ae76").lerp(verdant,cover)
			colors.append(tint.lerp(straw,lerpf(.48,.67,cover)).darkened(rng.randf_range(.0,.22)))
			if cover>.34 and fern_count<2 and rng.randf()<.038 and terrain.under_crown(point):
				var fern:=Fern.instantiate() as Node3D
				parent.add_child(fern)
				fern.position=Vector3(point.x,ground.w,point.y)
				fern.scale*=rng.randf_range(.64,.98)
				fern.rotation.y=rng.randf_range(0,TAU)
				dress_tree(fern)
				fern_count+=1
			# Keep the original grass and fern random stream stable.
			var original_flower:=cover>.49 and rng.randf()<.022
			if original_flower:rng.randf()
			if flowers.size()>=FlowerLimit:continue
			if not original_flower and (x%2!=0 or z%2!=0):continue
			var patch:=cover_at(point*.57+Vector2(70,-90))
			if not original_flower and flower_rng.randf()>patch*patch*.94*flower_density:continue
			if terrain.trails.coverage(point)>.12:continue
			var stem_scale:=Vector3(.92,flower_rng.randf_range(.88,1.34),.92)
			var flower_basis:=Basis(Vector3.UP,flower_rng.randf_range(0,TAU)).scaled(stem_scale)
			var color_patch:=cover_at(point*.33+Vector2(-139,62))
			var color_index:=mini(2,floori(color_patch*3.0))
			if flower_rng.randf()<.30:color_index=(color_index+1+flower_rng.randi_range(0,1))%3
			flowers.append(Transform3D(flower_basis,Vector3(point.x,ground.w-.008,point.y)-center))
			flower_colors.append(flower_palette[color_index].lerp(flower_palette[(color_index+1)%3],flower_rng.randf()*.20))
	add_plant_group(parent,"Grama_%d"%section,tuft_mesh,transforms,colors,center)
	add_plant_group(parent,"FloresSilvestres_%d"%section,wildflower_mesh,flowers,flower_colors,center)

func add_plant_group(parent:Node3D,label:String,mesh:ArrayMesh,transforms:Array[Transform3D],
		colors:Array[Color],center:Vector3)->void:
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
	group.position=center
	group.extra_cull_margin=.9
	group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(group)
	limit_grass(group)

func dress_bank(parent:Node3D,points:Array,sizes:Array,cell:Vector2i)->void:
	if points.is_empty():return
	if tuft_mesh==null:build_tuft()
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash(cell)+29
	var center:=Vector3(points[0].x,0,points[0].z)
	var transforms:Array[Transform3D]=[]
	var colors:Array[Color]=[]
	for i in range(points.size()):
		var size:float=sizes[i]
		var basis:=Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(.8,1.9,.8)*size)
		transforms.append(Transform3D(basis,points[i]-center))
		colors.append(Color("#647042").lerp(Color("#ae9b56"),rng.randf_range(.15,.75)))
	add_plant_group(parent,"Juncos",reed_mesh,transforms,colors,center)

func limit_grass(group:MultiMeshInstance3D)->void:
	# Per-instance distance fading is done in the shader; this is a conservative tile cull.
	group.visibility_range_end=40.0 if low else 63.0
	var meadow_tile:=group.name.begins_with("Grama_")
	group.multimesh.visible_instance_count=ceili(group.multimesh.instance_count*.55) if low and not meadow_tile else -1
	if meadow_tile:
		group.multimesh.mesh=low_tuft_mesh if low else tuft_mesh
	if low:
		group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func update_grass_material()->void:
	if grass_material==null:return
	grass_material.set_shader_parameter("wind_strength",.47 if low else 1.0)
	grass_material.set_shader_parameter("fade_range",Vector2(19,31) if low else Vector2(30,46))

func set_low(value:bool)->void:
	low=value
	update_grass_material()
	for id in ground_materials:
		ground_materials[id].set_shader_parameter("detail",not low and id.x==0)
	for mat in water_materials.values():
		mat.set_shader_parameter("fine_ripples",not low and not mat.get_meta("distant"))
	for mat in foliage_materials.values():
		mat.set_shader_parameter("wind_strength",.45 if low else 1.0)
