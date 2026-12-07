extends RefCounted
## The CPU and the terrain shader sample the same world-space paths.

const Atlas = preload("res://world/visual/trail_assets/trail_atlas.png")
const Tiles = preload("res://world/visual/trail_assets/trail_tiles.png")
const SandColor = preload("res://world/visual/trail_assets/sand_color.webp")
const SandSurface = preload("res://world/visual/trail_assets/sand_surface.webp")
const MAX_PRINTS := 24
const PRINT_LIFE := 9.0
const STRIDE := .48
const CITY_PATHS := ["north_loop","market_lane","work_lane","guild_lane","farm_lane",
	"plaza_west_lane","plaza_east_lane","plaza_north_lane","plaza_south_lane","prado_connector"]

var atlas:Image=Atlas.get_image()
var tiles:Image=Tiles.get_image()
var extent:Vector4
var padding:int
var prints:=PackedVector4Array()
var previous:=Vector2(INF,INF)
var right_foot:=false

func _init()->void:
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://world/visual/trail_assets/extent.json"))
	extent=Vector4(data.origin[0],data.origin[1],data.tile_meters,data.pixels)
	padding=data.pad

static func is_earth_path(id:String)->bool:
	return id.contains("road") or id.contains("trail") or id.contains("trilha") or id in CITY_PATHS

func bind(material:ShaderMaterial)->void:
	material.set_shader_parameter("trail_atlas",Atlas)
	material.set_shader_parameter("trail_tiles",Tiles)
	material.set_shader_parameter("trail_extent",extent)
	material.set_shader_parameter("trail_padding",float(padding))
	material.set_shader_parameter("sand_color",SandColor)
	material.set_shader_parameter("sand_surface",SandSurface)

func coverage(at:Vector2)->float:
	var grid:=(at-Vector2(extent.x,extent.y))/extent.z
	var cell:=Vector2i(grid.floor())
	if not Rect2i(Vector2i.ZERO,tiles.get_size()).has_point(cell):return 0.0
	var entry:=tiles.get_pixelv(cell)
	if entry.b<.5:return 0.0
	var origin:=Vector2(roundf(entry.r*255.0),roundf(entry.g*255.0))*(extent.w+2*padding)
	var pixel:=origin+(grid-Vector2(cell))*extent.w+Vector2.ONE*(padding-.5)
	var corner:=Vector2i(pixel.floor())
	var blend:=pixel-Vector2(corner)
	var a:=lerpf(atlas.get_pixelv(corner).r,atlas.get_pixelv(corner+Vector2i.RIGHT).r,blend.x)
	var b:=lerpf(atlas.get_pixelv(corner+Vector2i.DOWN).r,atlas.get_pixelv(corner+Vector2i.ONE).r,blend.x)
	return lerpf(a,b,blend.y)

func step(point:Vector2)->void:
	var delta:=point-previous
	var travel:=delta.length()
	if not previous.is_finite() or travel>2.25:
		previous=point
		return
	if travel<STRIDE:return
	previous=point
	var heading:=delta/travel
	right_foot=not right_foot
	var foot:=point+heading.orthogonal()*(.11 if right_foot else -.11)
	if coverage(foot)<.53:return
	if prints.size()==MAX_PRINTS:prints.remove_at(0)
	prints.append(Vector4(foot.x,foot.y,heading.angle(),PRINT_LIFE))

func clear_track()->void:
	previous=Vector2(INF,INF)

func advance(delta:float)->void:
	for i in range(prints.size()-1,-1,-1):
		var mark:=prints[i]
		mark.w-=delta
		if mark.w<=0:
			prints.remove_at(i)
		else:
			prints[i]=mark

func upload(materials:Dictionary)->void:
	var packed:=PackedVector4Array()
	packed.resize(MAX_PRINTS)
	for i in prints.size():
		var mark:=prints[i]
		mark.w=smoothstep(0.0,3.0,mark.w)
		packed[i]=mark
	for key:Vector4i in materials:
		if key.w==0:continue
		materials[key].set_shader_parameter("trail_print_count",prints.size())
		materials[key].set_shader_parameter("trail_prints",packed)
