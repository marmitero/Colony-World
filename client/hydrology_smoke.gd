extends SceneTree

const World=preload("res://world/bravamar.gd")
const Player=preload("res://world/player.gd")
const MapCanvas=preload("res://world/map_canvas.gd")

func _initialize()->void:
	call_deferred("run")

func check(result:bool,label:String)->bool:
	if not result:push_error("CW_HYDRO "+label)
	return result

func run()->void:
	var world:=World.new()
	root.add_child(world)
	world.set_process(false)
	var player:=Player.new()
	world.add_child(player)
	player.setup(world,{},{"x":-320,"z":-30},"")
	player.set_physics_process(false)
	var map:=MapCanvas.new()
	root.add_child(map)
	map.setup(world,true)
	var ok:=true
	for polygon in map.waters:
		ok=check(not Geometry2D.triangulate_polygon(polygon).is_empty(),"water outline must triangulate") and ok
	var wet:=Vector2(-312.0,-50.0)
	var shelf:=Vector2(-314.95,-50.0)
	var dry:=Vector2(-319.5,-50.0)
	var deck:=Vector2(-312,-25)
	var river:=world.public_root.get_node("baixio_riacho") as MeshInstance3D
	var sea:=world.public_root.get_node("Oceano") as MeshInstance3D
	var river_material:=river.mesh.surface_get_material(0) as ShaderMaterial
	var sea_material:=sea.material_override as ShaderMaterial
	ok=check(river_material.get_shader_parameter("profile")==1 and river_material.get_shader_parameter("flow_rate")>0.0,"river needs directional current") and ok
	ok=check(sea_material.get_shader_parameter("profile")==4 and sea_material.get_shader_parameter("wave_height")>0.0,"coast needs wave displacement") and ok
	ok=check(world.terrain.ground(wet)<-1.45 and world.terrain.ground(wet)<world.terrain.ground(shelf) and world.terrain.ground(shelf)<world.terrain.ground(dry),
		"river needs a sloping bed between shallows and center") and ok
	ok=check(not player.walkable(wet) and player.walkable(dry) and player.walkable(deck) and world.ground_at(deck)>0.0,
		"player must use the bridges") and ok
	ok=check(world.terrain.ground(Vector2(-374,1017))<-.65 and world.terrain.ground(Vector2(-375,1036))<-1.0 and player.walkable(Vector2(-375,1014)) and not player.walkable(Vector2(-375,1022)),
		"coastal bed and pier access") and ok
	var channel:Dictionary
	for profile in world.terrain.hydro.profiles:
		if profile["id"]=="varzea_curso":
			channel=profile
			break
	var tidal_data:=sea_material.get_shader_parameter("tidal_channel") as ImageTexture
	ok=check(not channel.is_empty() and is_equal_approx(float(channel["level"]),world.shoreline.level)
		and tidal_data!=null and not world.public_root.has_node("varzea_curso"),
		"the tidal channel and ocean must share a single surface at sea level") and ok
	ok=check(map.tidal_waters.size()==1 and not Geometry2D.triangulate_polygon(map.tidal_waters[0]).is_empty(),
		"both mouths need a continuous outline in the map") and ok
	var middle:=Vector2(51,223.6)
	var north_shelf:=Vector2(51,218.7)
	var south_shelf:=Vector2(51,228.5)
	ok=check(world.terrain.ground(middle)<world.shoreline.level-2.0
		and world.terrain.ground(north_shelf)>world.terrain.ground(middle)+1.2
		and world.terrain.ground(south_shelf)>world.terrain.ground(middle)+1.2,
		"the tidal bed must be deeper in the center, with a shallow shelf on each bank") and ok
	ok=check(not player.walkable(middle) and player.walkable(Vector2(51,231))
		and player.walkable(Vector2(-189,224)),"the banks and bridge must keep their walk access") and ok
	world.update_visual_cells(dry,true)
	var reeds:=false
	for cell in world.visual_cell_roots.values():
		if cell.has_node("Juncos"):reeds=true
	ok=check(reeds,"river banks must have streamed reeds") and ok
	world.queue_free()
	map.queue_free()
	await process_frame
	if ok:print("CW_HYDROLOGY_OK")
	quit(0 if ok else 1)
