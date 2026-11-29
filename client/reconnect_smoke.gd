extends SceneTree
const Village=preload("res://world/bravamar.gd")
func _initialize()->void:
	call_deferred("run")
func fail(message:String)->void:
	push_error("CW_P13_RECONNECT_FAIL "+message)
	quit(1)
func run()->void:
	var fixture:String=OS.get_environment("CW_RECONNECT_FIXTURE")
	var config:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(fixture))
	var village:=Village.new()
	village.selected=config["character"]
	village.state=config["state"]
	village.session_token=config["token"]
	root.add_child(village)
	var player=village.player
	var start:Vector2=player.authority
	player.test_direction=Vector2(1,0)
	await create_timer(1.2).timeout
	player.test_direction=Vector2.ZERO
	await create_timer(2.4).timeout
	var saved:Vector2=player.authority
	if saved.distance_to(start)<2:fail("movement");return
	var f:=FileAccess.open(fixture+".ready",FileAccess.WRITE)
	f.store_string(JSON.stringify({"x":saved.x,"z":saved.y}))
	f.close()
	for i in range(100):
		if not player.online:break
		await create_timer(.1).timeout
	if player.online:fail("outage not detected");return
	if not player.recovering:fail("recovery not scheduled");return
	print("CW_P13_OUTAGE_DETECTED")
	for i in range(220):
		if player.online:break
		await create_timer(.1).timeout
	if not player.online:fail("not reconnected");return
	if player.authority.distance_to(saved)>.7:fail("position lost "+str(player.authority)+" expected "+str(saved));return
	if player.authority.distance_to(start)<2:fail("returned to spawn");return
	if player.auto_target!="" or village.gathering.get("active","")!="":fail("actions replayed");return
	print("CW_P13_RECONNECTED_POSITION_OK")
	quit(0)
