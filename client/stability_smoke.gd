extends SceneTree
const Village=preload("res://world/bravamar.gd")
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var config:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("CW_STABILITY_FIXTURE")))
	var village=Village.new()
	village.selected=config["character"]
	village.state=config["state"]
	village.session_token=config["token"]
	root.add_child(village)
	var p=village.player
	var start:Vector2=p.authority
	var slow:=false
	var disconnected:=false
	var backwards:=0.0
	var prev:float=p.position.x+p.visual.position.x
	p.test_direction=Vector2(1,0)
	for i in range(100):
		await create_timer(.05).timeout
		slow=slow or p.slow_connection
		disconnected=disconnected or not p.online
		var x:float=p.position.x+p.visual.position.x
		backwards=maxf(backwards,prev-x)
		prev=x
	p.test_direction=Vector2.ZERO
	await create_timer(2).timeout
	var error:float=Vector2(p.position.x,p.position.z).distance_to(p.authority)
	print("CW_P121_STABILITY displacement=",p.authority.distance_to(start)," slow=",slow," disconnected=",disconnected," hard=",p.hard_corrections," reverse=",backwards," error=",error," compact=",p.compact_replies)
	if not slow or disconnected or not p.online or p.hard_corrections>0 or p.compact_replies<3 or p.authority.distance_to(start)<1 or backwards>.25 or error>.25:
		push_error("CW_P121_STABILITY_FAIL")
		quit(1)
	else:quit(0)
