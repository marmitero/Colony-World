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
	for sample in [[Vector2(542,-3),"ferrugem"],[Vector2(543,-3),"mata_sal"],
			[Vector2(942,247),"mata_sal"],[Vector2(943,247),"vigilia_alta"],
			[Vector2(1142,260),"vigilia_alta"],[Vector2(1143,260),"passagem_cedros"],
			[Vector2(-108.5,40),"bosque"],[Vector2(-108.5,43),"varzea"],
			[Vector2(-106,40.5),"bosque"],[Vector2(-106,42.5),"varzea"],
			[Vector2(-215,440),"varzea"],[Vector2(-215,443),"charco"],
			[Vector2(-375,840),"charco"],[Vector2(-375,843),"porto_junco"],
			[Vector2(-474,947),"porto_junco"],[Vector2(-476,947),"costa_mares"]]:
		ok=ok and world.region_at(sample[0].x,sample[0].y)==sample[1] and player.walkable(sample[0])
	for bridge in [Vector2(-189,224),Vector2(-270,616),Vector2(-375,1014)]:
		ok=ok and player.walkable(bridge) and not player.walkable(bridge+Vector2(-10,0))
	for region in ["varzea","charco","porto_junco","costa_mares","mata_sal","vigilia_alta","passagem_cedros"]:
		ok=ok and world.public_root.has_node(region+"_0_floor_distant")
	ok=ok and world.public_root.has_node("Oceano") and minimap.waters.size()>=5 and minimap.coast_outlines.size()>=2
	for npc in ["varzea_barqueiro","charco_boticaria","porto_corretor","porto_boticaria","porto_cozinheiro","costa_guia"]:
		ok=ok and world.anchors.has(npc)
	ok=ok and world.resource_nodes.has("varzea_tide_fish_00") and world.resource_nodes.has("costa_mares_tide_fish_04")
	for npc in ["mata_guarda","vigilia_lapidaria","vigilia_corretor","cedros_pesquisadora"]:
		ok=ok and world.anchors.has(npc)
	ok=ok and world.resource_nodes.has("passagem_cedros_raw_quartz_00")
	world.update_visual_cells(Vector2(1142,260),true)
	ok=ok and world.visual_cell_roots.has(world.visual_cell_key(Vector2(1120,260)))
	ok=ok and world.visual_cell_roots.has(world.visual_cell_key(Vector2(1170,260)))
	world.update_visual_cells(Vector2(-475,947),true)
	ok=ok and not world.visual_cell_roots.has(world.visual_cell_key(Vector2(1170,260)))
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
	ok=await check_long_routes(player) and ok
	world.show_instance("quartz_fixture")
	var floor_piece:={"id":1,"recipe":"quartz_floor","x":5,"z":5,"rotation":0}
	var building:=world.make_building(world.residence_root,floor_piece,false)
	ok=ok and building.get_child_count()==5 and building.find_children("*","StaticBody3D",true,false).is_empty()
	world.show_instance("")
	host.queue_free()
	await process_frame
	if ok:print("CW_P23_SUDOESTE_OK")
	else:push_error("CW_P23_SUDOESTE_FAILED")
	quit(0 if ok else 1)


func check_long_routes(player:Node)->bool:
	var corridors:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://world/route_corridors.json"))
	for corridor in corridors.values():
		for i in range(1,corridor.size()):
			var a:=Vector2(corridor[i-1][0],corridor[i-1][1])
			var b:=Vector2(corridor[i][0],corridor[i][1])
			if not player.route_clear(a,b) or not player.route_clear(b,a):
				push_error("Invalid corridor link %s -> %s" % [a,b])
				return false
	var start:=Vector2(220,-3)
	var coast:=Vector2(-842,938)
	player.position=Vector3(start.x,0,start.y)
	var begin:=Time.get_ticks_usec()
	player.walk_to(coast)
	var first_click_ms:=(Time.get_ticks_usec()-begin)/1000.0
	if player.route_pending or player.target!=coast or not player.auto_run:
		push_error("Long click should install a runnable path immediately")
		return false
	await physics_frame
	player.last_send_at=Time.get_ticks_msec()
	player._physics_process(1.0/60.0)
	if player.position==Vector3(start.x,0,start.y) or not player.running:
		push_error("Long click did not start movement on the next physics step")
		return false
	player.cancel_destination()
	var routes:=[ [coast,start], [Vector2(99,-3),Vector2(-620,1035)], [Vector2(-1199,-40),Vector2(475,-3)],
		[Vector2(-620,1035),Vector2(-300,-430)],
		[Vector2(220,-3),Vector2(1512,460)], [Vector2(1512,460),Vector2(475,-3)] ]
	for pair in routes:
		player.position=Vector3(pair[0].x,0,pair[0].y)
		begin=Time.get_ticks_usec()
		player.walk_to(pair[1])
		if player.route_pending or player.target!=pair[1] or player.walk_path.is_empty():
			push_error("Long route did not find connected corridors: %s" % [pair])
			return false
		var elapsed:=(Time.get_ticks_usec()-begin)/1000.0
		var cursor:Vector2=pair[0]
		for point in player.walk_path:
			if not player.route_clear(cursor,point):return false
			cursor=point
		if cursor!=pair[1]:return false
		print("CW_CLICK_ROUTE_MS ",pair," preparation=",elapsed)
		player.cancel_destination()
	print("CW_CLICK_ROUTE_FIRST_MS ",first_click_ms)
	return true
