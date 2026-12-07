extends RefCounted

const Hydrology=preload("res://world/visual/hydrology.gd")
const CoastalReflection=preload("res://world/visual/coastal_reflection.gd")
const CloudDensity=preload("res://world/visual/cloud_density.png")
const DistanceField=preload("res://world/shore_distance.png")
const Water=preload("res://water.gdshader")
const Ocean=preload("res://world/visual/ocean.gdshader")
const OCEAN_COLOR:=Color("#163753")
const OCEAN_LIGHT:=Color("#448b93")

var data:Dictionary
var level:float
var outlines:Array[PackedVector2Array]=[]
var ocean:MeshInstance3D
var material:ShaderMaterial

func _init()->void:
	data=JSON.parse_string(FileAccess.get_file_as_string("res://world/shoreline.json"))
	level=float(data["level"])
	for chain in data["outlines"]:
		var outline:=PackedVector2Array()
		for p in chain:outline.append(Vector2(p[0],p[1]))
		outlines.append(outline)

func apron_meshes()->Array:
	var archive:Dictionary=data["apron"]
	var raw:=Marshalls.base64_to_raw(archive["deflate"]).decompress(int(archive["size"]),FileAccess.COMPRESSION_DEFLATE)
	return JSON.parse_string(raw.get_string_from_utf8())

func bind_coast(shader:ShaderMaterial)->void:
	var extent:Array=data["extent"]
	shader.set_shader_parameter("coast_extent",Vector4(extent[0],extent[1],extent[2],extent[3]))
	shader.set_shader_parameter("coast_distance",DistanceField)
	shader.set_shader_parameter("distance_scale",float(data["distance"]))
	shader.set_shader_parameter("use_coast",true)
	if shader.shader in [Water,Ocean]:shader.set_shader_parameter("sea_level",level)

func attach(parent:Node3D,low:bool)->void:
	var plane:=PlaneMesh.new()
	plane.size=Vector2(672,672)
	plane.subdivide_width=95 if low else 127
	plane.subdivide_depth=95 if low else 127
	material=ShaderMaterial.new()
	material.shader=Ocean
	material.set_shader_parameter("reflect_sky",true)
	material.set_shader_parameter("cloud_density",CloudDensity)
	bind_coast(material)
	material.set_shader_parameter("deep_color",OCEAN_COLOR)
	material.set_shader_parameter("glow_color",OCEAN_LIGHT)
	material.set_shader_parameter("wave_height",.19)
	material.set_shader_parameter("profile",4)
	material.set_shader_parameter("sheltered_cove",Vector4(-121.0,415.0,77.0,70.0))
	material.set_shader_parameter("fine_ripples",not low)
	ocean=MeshInstance3D.new()
	ocean.name="Oceano"
	ocean.layers=CoastalReflection.EXCLUDED_LAYER
	ocean.mesh=plane
	ocean.material_override=material
	ocean.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ocean)

func bind_tidal_channel(channel:Dictionary)->void:
	# Pack the cross-sections for the single ocean surface at one sample per meter.
	var sections:Array=channel["sections"]
	var from:=float(sections.front()[0])
	var to:=float(sections.back()[0])
	var count:=ceili(to-from)+1
	var origin:Vector2=channel["origin"]
	var bounds:=Vector2(INF,-INF)
	var samples:=Image.create_empty(count,1,false,Image.FORMAT_RGBAF)
	for i in range(count):
		var shape:=Hydrology.section(channel,lerpf(from,to,float(i)/(count-1)))
		var center:=shape.x+origin.y
		samples.set_pixel(i,0,Color(center,shape.y,shape.z,1.0))
		bounds.x=minf(bounds.x,center-shape.y)
		bounds.y=maxf(bounds.y,center+shape.y)
	material.set_shader_parameter("tidal_bounds",Vector4(from+origin.x,to+origin.x,bounds.x,bounds.y))
	material.set_shader_parameter("tidal_texel",1.0/count)
	material.set_shader_parameter("tidal_channel",ImageTexture.create_from_image(samples))

func focus(at:Vector2)->void:
	var origin:=(at/12.0).floor()*12.0
	ocean.position=Vector3(origin.x,level,origin.y)

func set_low(low:bool)->void:
	if not is_instance_valid(material):return
	material.set_shader_parameter("fine_ripples",not low)
	var plane:=ocean.mesh as PlaneMesh
	plane.subdivide_width=95 if low else 127
	plane.subdivide_depth=plane.subdivide_width
