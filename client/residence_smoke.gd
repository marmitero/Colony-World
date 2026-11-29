extends SceneTree
func _initialize()->void:call_deferred("run")
func fail(msg:String)->void:
	push_error("CW_P13_RESIDENCE_FAIL "+msg)
	quit(1)
func idle(app:Node)->bool:
	for i in range(100):
		if app.pending=="":return true
		await create_timer(.1).timeout
	return false
func wait_property(world:Node)->bool:
	for i in range(100):
		if not world.residence_pending:return true
		await create_timer(.1).timeout
	return false
func run()->void:
	var app=load("res://main.tscn").instantiate()
	root.add_child(app)
	if not await idle(app) or not app.online:fail("health");return
	app.email.text="residence-owner@example.test"
	app.password.text="fixture-only-password-123"
	app.submit_auth()
	if not await idle(app) or not is_instance_valid(app.character_screen):fail("login");return
	app.open_world_preview(app.character_screen.slots[0])
	if not await idle(app) or not is_instance_valid(app.world_preview):fail("world");return
	var w=app.world_preview
	if w.village.nearest_npc()!="sela":fail("Sela location "+str(w.village.player.authority));return
	w.open_residence()
	if not await wait_property(w) or not w.residence_panel.visible or w.residence_view.get("owned",true) or int(w.residence_view.get("gold",0))!=12000:fail("inspect");return
	var buy:Button=w.residence_body.get_child(0).get_child(1)
	if buy.disabled:fail("buy disabled");return
	buy.pressed.emit()
	if not await wait_property(w) or not w.residence_view.get("owned",false) or int(w.village.inventory.get("gold",0))!=2000:fail("purchase");return
	var enter:Button=w.residence_body.get_child(0).get_child(1)
	enter.pressed.emit()
	if not await wait_property(w) or w.village.map_id!="residence" or not w.village.residence_root.visible or w.village.public_root.visible:fail("entry");return
	var start:Vector2=w.village.player.authority
	w.village.player.test_direction=Vector2(1,0)
	await create_timer(1.2).timeout
	w.village.player.test_direction=Vector2.ZERO
	await create_timer(.6).timeout
	if w.village.player.authority.distance_to(start)<2:fail("plot movement");return
	for i in range(3):
		w.village.set_camera_mode(i)
		await create_timer(.1).timeout
	w.open_residence()
	if not await wait_property(w):fail("inspect inside");return
	var exit:Button=w.residence_body.get_child(0).get_child(1)
	exit.pressed.emit()
	if not await wait_property(w) or w.village.map_id!="bravamar" or w.village.residence_root.visible or not w.village.public_root.visible:fail("exit");return
	if w.village.nearest_npc()!="sela":fail("return");return
	print("CW_P13_RESIDENCE_UI_OK")
	app.close_world_preview()
	await idle(app)
	app.logout()
	await idle(app)
	app.sound.stop();app.ambience.stop();app.click_sound.stop()
	await create_timer(.2).timeout
	app.queue_free()
	await create_timer(.3).timeout
	quit(0)
