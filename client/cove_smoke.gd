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
	world.add_child(player)
	player.setup(world,{},{ "x":20,"z":333},"")
	player.set_physics_process(false)
	var chart:=MapCanvas.new()
	root.add_child(chart)
	chart.setup(world,true)
	var pool:=Vector2(-118,409)
	var ok:=not player.walkable(pool) and not player.walkable(Vector2(76,380))
	var lagoon:=false
	for shore in chart.coast_holes:
		lagoon=lagoon or Geometry2D.is_point_in_polygon(pool,shore)
	ok=ok and lagoon
	var route:Array[Vector2]=[Vector2(20,333),Vector2(30,348),Vector2(33,370),Vector2(21,394),Vector2(-3,418),Vector2(-31,440),Vector2(-62,464),Vector2(-95,487),Vector2(-129,502),Vector2(-159,503),Vector2(-178,491)]
	for i in range(1,route.size()):
		ok=ok and player.route_clear(route[i-1],route[i])
		ok=ok and world.ground_at(route[i])>=-.06
	var click_path:PackedVector2Array=player.route_corridors.find(player,route[0],route[-1])
	ok=ok and click_path.size()>1
	ok=ok and world.region_at(33,370)=="varzea" and world.region_at(-178,491)=="charco"
	world.queue_free()
	chart.queue_free()
	await process_frame
	if ok:print("CW_COVE_OK")
	else:push_error("CW_COVE path, terrain, land boundary or pool diverged")
	quit(0 if ok else 1)
