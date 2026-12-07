extends RefCounted

const Assets := "res://world/visual/namaqualand_assets/"
const Profiles := {
	"baixio": 1, "encosta":2, "muralha":2, "costa_cortante":3,
	"escarpa_vento":3, "falesias_trovao":3, "vale_abismo":4, "ponta_tempestade":4,
}
const GroundMaterials := [
	[], ["gravelly_sand","rock_face"], ["sandy_gravel_02","tiger_rock"],
	["sandy_gravel_02","cliff_side"], ["gravelly_sand","tiger_rock"],
]
const Models := [
	"flower_gazania","flower_ursinia","cheiridopsis_succulent","wild_rooibos_bush",
	"namaqualand_rocks_01","namaqualand_boulder_02","namaqualand_cliff_01","quiver_tree_01",
	"flower_empodium","flower_heliophila","flower_stinkkruid","crystalline_iceplant","leipoldtia_schultzei",
]
const N1PlantsPerCell := 18
const MeadowSpecies := [8,9,10]
const TerraceSpecies := [11,12]
const N1Species := {
	"baixio":MeadowSpecies, "encosta":MeadowSpecies,
	"costa_cortante":TerraceSpecies, "falesias_trovao":TerraceSpecies,
}
# The first entries of each palette supply the main accents; specimen trees stay rare.
const Mixes := [[], [0,1,0,2,3,4,5,7], [0,1,2,3,3,4,5,7],
	[1,2,2,3,4,5,6,6], [4,4,5,6,6,4,2,3]]
# Centers and radii in world meters, mostly around the first playable approaches.
const Clusters := {
	"baixio": [Vector3(-307,-18,20),Vector3(-323,-63,27),Vector3(-315,-104,19),Vector3(-314,-320,25)],
	"encosta":[Vector3(-438,-43,24),Vector3(-521,-49,30),Vector3(-621,-42,34),Vector3(-773,-43,22)],
	"muralha":[Vector3(-838,-47,24),Vector3(-930,-47,32),Vector3(-1032,-42,32),Vector3(-1168,-43,23)],
	"costa_cortante":[Vector3(1777,-583,17),Vector3(1748,-656,23),Vector3(1754,-728,21)],
	"escarpa_vento":[Vector3(1753,-772,20),Vector3(1806,-845,24),Vector3(1890,-894,17)],
	"falesias_trovao":[Vector3(2280,-805,24),Vector3(2308,-853,23),Vector3(2270,-906,17)],
	"vale_abismo":[Vector3(2207,-912,24),Vector3(2170,-886,25),Vector3(2121,-906,22)],
	"ponta_tempestade":[Vector3(2082,-915,23),Vector3(2044,-951,24),Vector3(1995,-986,26)],
}
# Relative linear RGB sampled above the horizon in Klippad Dawn 2 and Rogland Sunset.
const DawnLight := Vector3(.583,.729,1.0)
const SunsetLight := Vector3(.315,.554,1.0)

var meshes:Dictionary={}
var cluster_cells:Dictionary={}

static func surface_profile(id:String)->int:
	for region:String in Profiles:
		if id.begins_with(region+"_"):return Profiles[region]
	return 0

func index_clusters(cell_size:float)->void:
	for region:String in Clusters:
		for cluster:Vector3 in Clusters[region]:
			var center:=Vector2(cluster.x,cluster.y)
			var radius:=Vector2.ONE*cluster.z
			var first:=Vector2i(((center-radius)/cell_size).floor())
			var last:=Vector2i(((center+radius)/cell_size).floor())
			for x in range(first.x,last.x+1):
				for z in range(first.y,last.y+1):
					var key:=Vector2i(x,z)
					if not cluster_cells.has(key):cluster_cells[key]=[]
					cluster_cells[key].append([region,center,cluster.z])

static func bind_ground(mat:ShaderMaterial,profile:int)->void:
	if profile==0:return
	var names:Array=GroundMaterials[profile]
	for i in names.size():
		var prefix:="nama_sediment" if i==0 else "nama_rock"
		mat.set_shader_parameter(prefix+"_color",load(Assets+names[i]+"_color.webp"))
		mat.set_shader_parameter(prefix+"_surface",load(Assets+names[i]+"_surface.webp"))
	mat.set_shader_parameter("nama_detail",true)

func scatter(parent:Node3D,terrain:RefCounted,key:Vector2i,cell_size:float,region_at:Callable,
		authored:Array,palette:RefCounted)->void:
	var groups:=placements(terrain,key,cell_size,region_at,authored)
	var midpoint:=(Vector2(key)+Vector2.ONE*.5)*cell_size
	var center:=Vector3(midpoint.x,0,midpoint.y)
	for id:int in groups:
		var mesh:=get_mesh(id)
		if mesh==null:continue
		var transforms:Array[Transform3D]=groups[id]
		var colors:Array[Color]=[]
		colors.resize(transforms.size())
		colors.fill(Color.WHITE)
		for i in transforms.size():transforms[i].origin-=center
		palette.add_plant_group(parent,"Namaqualand_"+Models[id],mesh,transforms,colors,center)

func placements(terrain:RefCounted,key:Vector2i,cell_size:float,region_at:Callable,authored:Array)->Dictionary:
	var patches:Array=cluster_cells.get(key,[])
	if patches.is_empty():return {}
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash(Vector3i(key.x,key.y,7641))
	var origin:=Vector2(key)*cell_size
	var groups:Dictionary={}
	for ix in 7:
		for iz in 7:
			var at:=origin+(Vector2(ix,iz)+Vector2(rng.randf_range(.12,.88),rng.randf_range(.12,.88)))*(cell_size/7)
			var patch:=find_patch(patches,at,region_at)
			if patch.is_empty():continue
			var strength:=1.0-smoothstep(.20,1.0,at.distance_to(patch[1])/float(patch[2]))
			if rng.randf()>strength*.84:continue
			var height:=placement_height(terrain,at,authored)
			if not is_finite(height):continue
			var choices:Array=Mixes[Profiles[patch[0]]]
			var id:int=choices[rng.randi_range(0,choices.size()-1)]
			if id==7 and rng.randf()>.16:id=3
			if not groups.has(id):groups[id]=[] as Array[Transform3D]
			var transforms:Array[Transform3D]=groups[id]
			transforms.append(decor_transform(at,height,id,rng))
			if id>1:continue
			for stem in range(3):
				var neighbor:=at+Vector2.from_angle(rng.randf_range(0,TAU))*rng.randf_range(.38,1.12)
				if not Rect2(origin,Vector2.ONE*cell_size).has_point(neighbor):continue
				if region_at.call(neighbor.x,neighbor.y)!=patch[0]:continue
				var root_height:=placement_height(terrain,neighbor,authored)
				if is_finite(root_height):transforms.append(decor_transform(neighbor,root_height,id,rng))
	add_n1_patches(terrain,key,cell_size,region_at,authored,patches,groups)
	return groups

func add_n1_patches(terrain:RefCounted,key:Vector2i,cell_size:float,region_at:Callable,authored:Array,
		patches:Array,groups:Dictionary)->void:
	var eligible:=patches.filter(func(patch:Array)->bool:return N1Species.has(patch[0]))
	if eligible.is_empty():return
	# Separate seed keeps earlier Namaqualand assets in their original positions.
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash(Vector3i(key.x,key.y,17641))
	var bounds:=Rect2(Vector2(key)*cell_size,Vector2.ONE*cell_size)
	var occupied:=PackedVector2Array()
	var remaining:=N1PlantsPerCell
	for group:Array in groups.values():
		for item:Transform3D in group:
			occupied.append(Vector2(item.origin.x,item.origin.z))
	for attempt in 12:
		var anchor:=bounds.position+Vector2(rng.randf(),rng.randf())*cell_size
		var patch:=find_patch(eligible,anchor,region_at)
		if patch.is_empty():continue
		var strength:=1.0-smoothstep(.24,1.0,anchor.distance_to(patch[1])/float(patch[2]))
		if rng.randf()>strength*.74:continue
		var species:Array=N1Species[patch[0]]
		var id:int=species[rng.randi_range(0,species.size()-1)]
		var coastal:=id>=TerraceSpecies[0]
		var added:=0
		for stem in 5:
			var point:=anchor if stem==0 else anchor+Vector2.from_angle(rng.randf_range(0,TAU))*rng.randf_range(.65,1.75)
			if not bounds.has_point(point) or region_at.call(point.x,point.y)!=patch[0]:continue
			var height:=placement_height(terrain,point,authored)
			if not is_finite(height) or (coastal and height<.30):continue
			if overlaps_plant(occupied,point):continue
			if not groups.has(id):groups[id]=[] as Array[Transform3D]
			groups[id].append(decor_transform(point,height,id,rng))
			occupied.append(point)
			remaining-=1
			if remaining==0:return
			added+=1
			if added>=(3 if coastal else 4):break

func overlaps_plant(points:PackedVector2Array,point:Vector2)->bool:
	for at in points:
		if point.distance_squared_to(at)<.52*.52:return true
	return false

func decor_transform(point:Vector2,height:float,id:int,rng:RandomNumberGenerator)->Transform3D:
	var scale:=rng.randf_range(.70,1.16)
	var size:=Vector3(1.08,2.28,1.08)*scale if id<2 else Vector3.ONE*scale
	if id in MeadowSpecies:size*=Vector3(1.17,2.45,1.17)
	elif id in TerraceSpecies:size*=Vector3(1.08,1.62,1.08)
	var basis:=Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(size)
	return Transform3D(basis,Vector3(point.x,height-.025,point.y))

func find_patch(patches:Array,point:Vector2,region_at:Callable)->Array:
	for patch:Array in patches:
		if point.distance_squared_to(patch[1])<float(patch[2])*float(patch[2]) and region_at.call(point.x,point.y)==patch[0]:
			return patch
	return []

static func placement_height(terrain:RefCounted,point:Vector2,props:Array)->float:
	# Use the existing vegetation clearances, water indexes and sand paths.
	if terrain.excluded(point) or not terrain.decorated(point) or terrain.trails.coverage(point)>.12:
		return -INF
	var ground:float=terrain.sample_height(point,terrain.surfaces.get(terrain.key(point),[]))
	if not is_finite(ground) or ground<-.18:return -INF
	for axis in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var edge:Vector2=point+axis*.42
		if terrain.excluded(edge) or not terrain.decorated(edge) or terrain.trails.coverage(edge)>.18:
			return -INF
		if absf(terrain.ground(edge)-ground)>.24:return -INF
	for prop:Dictionary in props:
		if point.distance_squared_to(Vector2(prop["x"],prop["z"]))<.79*.79:return -INF
	return ground

func get_mesh(id:int)->ArrayMesh:
	if not meshes.has(id):
		var scene:=load(Assets+"cw_nama_"+Models[id]+".glb") as PackedScene
		if scene==null:return null
		var model:=scene.instantiate()
		var part:=model as MeshInstance3D
		if part==null:
			var children:=model.find_children("*","MeshInstance3D",true,false)
			if not children.is_empty():part=children[0]
		if part!=null:meshes[id]=part.mesh
		model.free()
	return meshes.get(id) as ArrayMesh
