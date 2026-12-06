extends SceneTree

const World=preload("res://world/bravamar.gd")
const Player=preload("res://world/player.gd")
const MapCanvas=preload("res://world/map_canvas.gd")

func _initialize()->void:
	call_deferred("run")

func run()->void:
	var world:=World.new()
	root.add_child(world)
	world.set_process(false)
	var player:=Player.new()
	world.player=player
	world.add_child(player)
	player.setup(world,{"id":"pilot"},{"x":1970,"z":-388.5,"map":"farol_vigilia"},"")
	player.set_physics_process(false)
	var ok:=world.region_at(1970,-388.5)=="farol_vigilia" and world.anchors.has("farol_mestre")
	for z in range(-448,-388):
		ok=ok and player.walkable(Vector2(1970,z))
	ok=ok and not player.walkable(Vector2(1970,-382.8))
	ok=ok and world.ground_at(Vector2(1970,-390))>.38 and world.ground_at(Vector2(1970,-450))>1.0
	var west_start:=Vector2(1920,-485)
	var west_end:=Vector2(1860,-485)
	ok=ok and world.region_at(west_start.x,west_start.y)=="farol_vigilia"
	ok=ok and world.region_at(west_end.x,west_end.y)=="ancoradouro_nevoa"
	for x in range(1860,1920):
		var at:=Vector2(x,-485)
		ok=ok and player.walkable(at) and world.ground_at(at)>.5
	ok=ok and world.anchors.has("ancoradouro_nevoa_resgatador")
	var join:=Vector2(1777,-551)
	var last_height:=world.ground_at(join)
	for z in range(-551,-590,-1):
		var at:=Vector2(1777,z)
		var district:="costa_cortante" if z < -568 else "ancoradouro_nevoa"
		var height:=world.ground_at(at)
		ok=ok and world.region_at(at.x,at.y)==district and player.walkable(at)
		ok=ok and height>-.5 and absf(height-last_height)<.65
		last_height=height
	ok=ok and world.anchors.has("costa_cortante_vigia_lidia")
	ok=ok and world.mob_nodes.has("costa_cortante_cliff_gull_00")
	ok=ok and world.resource_nodes.has("costa_cortante_sal_00")
	last_height=world.ground_at(Vector2(1753,-737))
	for z in range(-737,-773,-1):
		var at:=Vector2(1753,z)
		var district:="escarpa_vento" if z < -750 else "costa_cortante"
		var height:=world.ground_at(at)
		ok=ok and world.region_at(at.x,at.y)==district and player.walkable(at)
		ok=ok and height>-.45 and absf(height-last_height)<.68
		last_height=height
	for x in range(1849,1866):
		ok=ok and player.walkable(Vector2(x,-884))
	ok=ok and not player.walkable(Vector2(1872.4,-883))
	ok=ok and world.ground_at(Vector2(1865,-884))>13.0
	ok=ok and world.anchors.has("escarpa_vento_celina") and world.anchors.has("escarpa_vento_bento")
	ok=ok and world.mob_nodes.has("escarpa_vento_ridge_harpy_00") and world.mob_nodes.has("escarpa_vento_ridge_cat_00")
	ok=ok and world.resource_nodes.has("escarpa_vento_fibra_00")
	last_height=world.ground_at(Vector2(1885,-894))
	for x in range(1885,1921):
		var at:=Vector2(x,-894)
		var district:="coroa_ilha" if x>=1900 else "escarpa_vento"
		var height:=world.ground_at(at)
		ok=ok and world.region_at(at.x,at.y)==district and player.walkable(at)
		ok=ok and height>5.0 and absf(height-last_height)<.75
		last_height=height
	ok=ok and world.ground_at(Vector2(1990,-829))>31.0
	ok=ok and player.walkable(Vector2(1990,-829)) and not player.walkable(Vector2(1994,-829))
	ok=ok and world.anchors.has("coroa_ilha_alda")
	ok=ok and world.mob_nodes.has("coroa_ilha_guardiao_00")
	ok=ok and world.resource_nodes.has("coroa_ilha_veio_00")
	last_height=world.ground_at(Vector2(2001,-579))
	for z in range(-579,-617,-1):
		var at:=Vector2(2001,z)
		var district:="farol_vigilia" if z>=-593 else "ruinas_vigia"
		var height:=world.ground_at(at)
		ok=ok and world.region_at(at.x,at.y)==district and player.walkable(at)
		ok=ok and height>-.45 and absf(height-last_height)<.70
		last_height=height
	ok=ok and player.walkable(Vector2(2005,-625)) and not player.walkable(Vector2(2001,-625))
	ok=ok and absf(world.ground_at(Vector2(2005,-625))-world.ground_at(Vector2(2005,-624)))<.40
	last_height=world.ground_at(Vector2(2024,-648))
	for z in range(-648,-685,-1):
		var at:=Vector2(2024,z)
		var district:="coroa_ilha" if z<=-660 else "ruinas_vigia"
		var height:=world.ground_at(at)
		ok=ok and world.region_at(at.x,at.y)==district and player.walkable(at) and height>0.0
		ok=ok and absf(height-last_height)<.75
		last_height=height
	ok=ok and world.anchors.has("ruinas_vigia_isadora")
	ok=ok and world.mob_nodes.has("ruinas_vigia_watch_sentinel_00") and world.mob_nodes.has("ruinas_vigia_watch_wraith_00")
	ok=ok and world.resource_nodes.has("ruinas_vigia_fragmento_00")
	last_height=world.ground_at(Vector2(2085,-772))
	for x in range(2085,2118):
		var at:=Vector2(x,-772)
		var district:="jardim_coral" if x>=2100 else "coroa_ilha"
		var height:=world.ground_at(at)
		ok=ok and world.region_at(at.x,at.y)==district and player.walkable(at)
		ok=ok and height>.8 and absf(height-last_height)<.85
		last_height=height
	ok=ok and player.walkable(Vector2(2185,-655)) and player.walkable(Vector2(2284,-677))
	ok=ok and not player.walkable(Vector2(2230,-685))
	ok=ok and world.ground_at(Vector2(2230,-697))<=world.shoreline.level
	ok=ok and world.anchors.has("jardim_coral_nina")
	ok=ok and world.mob_nodes.has("jardim_coral_tide_crab_00") and world.mob_nodes.has("jardim_coral_tide_elemental_00")
	ok=ok and world.resource_nodes.has("jardim_coral_fossil_00")
	var coast_extent:Array=world.shoreline.data["extent"]
	ok=ok and float(coast_extent[0])+float(coast_extent[2])>2330.0 and float(coast_extent[1]) < -940.0
	last_height=world.ground_at(Vector2(2280,-752))
	for z in range(-752,-806,-1):
		var at:=Vector2(2280,z)
		var district:="jardim_coral" if z>=-785 else "falesias_trovao"
		var height:=world.ground_at(at)
		ok=ok and world.region_at(at.x,at.y)==district and player.walkable(at)
		ok=ok and height>.8 and absf(height-last_height)<.85
		last_height=height
	ok=ok and player.walkable(Vector2(2295,-850)) and not player.walkable(Vector2(2299.68,-849.84))
	ok=ok and absf(world.ground_at(Vector2(2295,-850))-world.ground_at(Vector2(2295,-851)))<.60
	ok=ok and world.anchors.has("falesias_trovao_dora")
	ok=ok and world.mob_nodes.has("falesias_trovao_storm_tern_00") and world.mob_nodes.has("falesias_trovao_storm_golem_00")
	ok=ok and world.resource_nodes.has("falesias_trovao_quartzo_00")
	ok=ok and float(coast_extent[0])+float(coast_extent[2])>2380.0 and float(coast_extent[1]) < -970.0
	last_height=world.ground_at(Vector2(2271,-909))
	for x in range(2271,2230,-1):
		var at:=Vector2(x,-909)
		var district:="falesias_trovao" if x>=2248 else "vale_abismo"
		var height:=world.ground_at(at)
		ok=ok and world.region_at(at.x,at.y)==district and player.walkable(at)
		ok=ok and height>1.0 and absf(height-last_height)<.92
		last_height=height
	ok=ok and player.walkable(Vector2(2197,-891)) and player.walkable(Vector2(2171,-917))
	ok=ok and not player.walkable(Vector2(2200,-883))
	ok=ok and world.ground_at(Vector2(2178,-894))+12.0<world.ground_at(Vector2(2270,-909))
	ok=ok and world.anchors.has("vale_abismo_tomas") and world.anchors.has("vale_abismo_lia")
	ok=ok and world.mob_nodes.has("vale_abismo_abyss_hound_00") and world.mob_nodes.has("vale_abismo_abyss_sentinel_00")
	ok=ok and world.resource_nodes.has("vale_abismo_obsidiana_00")
	var crossing:=[Vector2(2120,-901),Vector2(2113,-905),Vector2(2104,-907),Vector2(2095,-922),Vector2(2084,-936)]
	last_height=world.ground_at(crossing[0])
	for i in range(1,crossing.size()):
		for j in range(1,21):
			var at:Vector2=crossing[i-1].lerp(crossing[i],float(j)/20)
			var district:="vale_abismo" if at.x>=2104 else "ponta_tempestade"
			var height:=world.ground_at(at)
			ok=ok and world.region_at(at.x,at.y)==district and player.walkable(at)
			ok=ok and height>1.0 and absf(height-last_height)<.82
			last_height=height
	ok=ok and world.anchors.has("ponta_tempestade_ines")
	ok=ok and world.mob_nodes.has("ponta_tempestade_elite") and world.building_catalog.has("vigil_lantern")
	ok=ok and world.ground_at(Vector2(2005,-987.2))>world.ground_at(Vector2(2104,-907))+8.0
	ok=ok and player.walkable(Vector2(1992,-992)) and not player.walkable(Vector2(1991.694,-996.306))
	ok=ok and world.voyage["bounds"][2]<=-1060 and float(coast_extent[1])< -1045
	# Compare the two sides of the E02 crossing at the same audit stations.
	for pair in [[Vector2(2099,-772),Vector2(2101,-772)],
			[Vector2(2280,-786),Vector2(2280,-784)],[Vector2(2247,-909),Vector2(2249,-909)]]:
		ok=ok and absf(world.ground_at(pair[0])-world.ground_at(pair[1]))<.40
	var chart:=MapCanvas.new()
	root.add_child(chart)
	chart.setup(world,false)
	ok=ok and not chart.charting()
	player.boat_id="pilot"
	chart.recenter()
	ok=ok and chart.charting() and chart.center==chart.chart_bounds.get_center()
	ok=ok and chart.chart_bounds.has_point(Vector2(-1335,-775)) and chart.chart_bounds.has_point(Vector2(2220,1180))
	var land_seen:=false
	for region in chart.regions:
		if region.has("outline"):
			land_seen=not Geometry2D.triangulate_polygon(region["outline"]).is_empty()
	ok=ok and land_seen
	world.apply_naval({"licensed":true,"boat":{"owner":"pilot","x":1970,"z":-382.8,"heading":PI,"moored":true,"dock":"vigilia","expedition":true}})
	await process_frame
	await process_frame
	ok=ok and absf(world.coastal_boat.position.y-world.shoreline.level-.08)<.036
	chart.queue_free()
	world.queue_free()
	await process_frame
	if ok:print("CW_VOYAGE_OK")
	else:push_error("CW_VOYAGE island quay, coastal trails and map must agree with the shared voyage geometry")
	quit(0 if ok else 1)
