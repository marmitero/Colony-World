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
	else:push_error("CW_VOYAGE island quay, western trail and map must agree with the shared voyage geometry")
	quit(0 if ok else 1)
