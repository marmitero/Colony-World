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
	root.add_child(player)
	player.setup(world,{},{ "x":7,"z":30},"")
	player.set_physics_process(false)
	var chart:=MapCanvas.new()
	root.add_child(chart)
	chart.setup(world,true)
	var mainland:=false
	var island:=false
	var offshore:=true
	for outline in chart.coast_outlines:
		mainland=mainland or Geometry2D.is_point_in_polygon(Vector2(35,151),outline)
		island=island or Geometry2D.is_point_in_polygon(Vector2(1970,-451),outline)
		offshore=offshore and not Geometry2D.is_point_in_polygon(Vector2(95,154),outline)
	var ok:=mainland and island and offshore
	ok=ok and world.terrain.ground(Vector2(35,151))>=0.0
	ok=ok and player.walkable(Vector2(7,32)) and world.ground_at(Vector2(7,32))>.04
	ok=ok and not player.walkable(Vector2(7,37))
	ok=ok and world.public_root.has_node("Oceano") and not world.public_root.has_node("MarDeBravamar")
	ok=ok and chart.waters.size()>=5 and world.public_root.find_children("Praia_*","MeshInstance3D",false,false).size()>12
	world.shoreline.focus(Vector2(1970,-382))
	ok=ok and absf(world.shoreline.ocean.position.x-1970)<12 and is_equal_approx(world.shoreline.ocean.position.y,world.shoreline.level)
	player.queue_free()
	chart.queue_free()
	world.queue_free()
	await process_frame
	if ok:print("CW_SHORELINE_OK")
	else:push_error("CW_SHORELINE mainland, quay, ocean or map geometry inconsistent")
	quit(0 if ok else 1)
