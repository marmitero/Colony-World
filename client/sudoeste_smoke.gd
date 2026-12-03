extends SceneTree

const Bravamar=preload("res://world/bravamar.gd")
const Player=preload("res://world/player.gd")
const MapCanvas=preload("res://world/map_canvas.gd")
const ClickRoute=preload("res://world/click_route.gd")

class TestHost extends Node3D:
	var public_map_bounds:Rect2

func _initialize()->void:
	call_deferred("run")

func run()->void:
	var host:=TestHost.new()
	root.add_child(host)
	var world:=Bravamar.new()
	host.add_child(world)
	world.set_process(false)
	var player:=Player.new()
	world.add_child(player)
	player.setup(world,{},{"x":-189,"z":210},"")
	player.set_physics_process(false)
	world.player=player
	var minimap:=MapCanvas.new()
	host.add_child(minimap)
	minimap.setup(world,true)
	host.public_map_bounds=minimap.bounds
	var ok:=true
	for sample in [[Vector2(-108.5,40),"bosque"],[Vector2(-108.5,43),"varzea"],
			[Vector2(-215,440),"varzea"],[Vector2(-215,443),"charco"],
			[Vector2(-375,840),"charco"],[Vector2(-375,843),"porto_junco"],
			[Vector2(-474,947),"porto_junco"],[Vector2(-476,947),"costa_mares"]]:
		ok=ok and world.region_at(sample[0].x,sample[0].y)==sample[1] and player.walkable(sample[0])
	for bridge in [Vector2(-189,224),Vector2(-270,616),Vector2(-375,1014)]:
		ok=ok and player.walkable(bridge) and not player.walkable(bridge+Vector2(-10,0))
	for region in ["varzea","charco","porto_junco","costa_mares"]:
		ok=ok and world.public_root.has_node(region+"_0_floor_distant")
	ok=ok and world.public_root.has_node("costa_mares_water_2_distant") and minimap.waters.size()>=10
	for npc in ["varzea_barqueiro","charco_boticaria","porto_corretor","porto_boticaria","porto_cozinheiro","costa_guia"]:
		ok=ok and world.anchors.has(npc)
	ok=ok and world.resource_nodes.has("varzea_tide_fish_00") and world.resource_nodes.has("costa_mares_tide_fish_04")
	world.update_visual_cells(Vector2(-475,947),true)
	ok=ok and world.visual_cell_roots.has(world.visual_cell_key(Vector2(-455,947)))
	ok=ok and world.visual_cell_roots.has(world.visual_cell_key(Vector2(-500,947)))
	world.update_visual_cells(Vector2(-106,49),true)
	ok=ok and not world.visual_cell_roots.has(world.visual_cell_key(Vector2(-500,947)))
	var from:=Vector2(-211,216)
	var to:=Vector2(-208,232)
	ok=ok and not player.route_clear(from,to)
	var route:=await ClickRoute.find(player,from,to,player.route_request)
	ok=ok and not route.is_empty()
	for step in route:
		ok=ok and player.route_clear(from,step)
		from=step
	ok=ok and from.distance_to(to)<.01
	host.queue_free()
	await process_frame
	if ok:print("CW_P23_SUDOESTE_OK")
	else:push_error("CW_P23_SUDOESTE_FAILED")
	quit(0 if ok else 1)
