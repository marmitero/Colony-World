extends SceneTree

const World=preload("res://world/bravamar.gd")
const Player=preload("res://world/player.gd")

func _initialize()->void:
	call_deferred("run")

func run()->void:
	var world:=World.new()
	root.add_child(world)
	world.set_process(false)
	var player:=Player.new()
	root.add_child(player)
	world.player=player
	player.setup(world,{},{ "x":7,"z":29},"")
	player.set_physics_process(false)
	var ok:=true
	for sample in [["bravamar",Vector2(-.5,27)],["bosque",Vector2(-76,45.5)],["baixio",Vector2(-319,-466)],
			["varzea",Vector2(65,158)],["charco",Vector2(-475.5,674)],["porto_junco",Vector2(-359,1008)],
			["costa_mares",Vector2(-622,1060)],["passagem_cedros",Vector2(1390,606)],["farol_vigilia",Vector2(1993,-585)]]:
		var point:Vector2=sample[1]
		if not player.walkable(point) or world.region_at(point.x,point.y)!=sample[0] or world.ground_at(point)<world.shoreline.level-.045:
			push_error("CW_BANKS invalid coast "+str(sample)+" y="+str(world.ground_at(point)))
			ok=false
	for sample in [Vector2(0,37),Vector2(90,158),Vector2(-319,-489),Vector2(-622,1080),Vector2(1993,-604),Vector2(-118,409),Vector2(-117.5,19.1)]:
		if player.walkable(sample):
			push_error("CW_BANKS water admitted "+str(sample))
			ok=false
	ok=ok and player.walkable(Vector2(-126,19.1))
	ok=ok and world.ground_at(Vector2(-117.5,19.1))<-.5
	world.queue_free()
	player.queue_free()
	await process_frame
	if ok:print("CW_BANKS_OK")
	quit(0 if ok else 1)
