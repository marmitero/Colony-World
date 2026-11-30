extends SceneTree
func _initialize()->void:call_deferred("run")
func fail(msg:String)->void:
	push_error("CW_P15_FARM_FAIL "+msg)
	quit(1)
func idle(app:Node)->bool:
	for i in range(100):
		if app.pending=="":return true
		await create_timer(.1).timeout
	return false
func wait_farm(w:Node)->bool:
	for i in range(100):
		if not w.farm_pending:return true
		await create_timer(.1).timeout
	return false
func run()->void:
	var app=load("res://main.tscn").instantiate()
	root.add_child(app)
	if not await idle(app) or not app.online:fail("health");return
	app.email.text="farm-owner@example.test"
	app.password.text="fixture-only-password-123"
	app.submit_auth()
	if not await idle(app) or not is_instance_valid(app.character_screen):fail("login");return
	app.open_world_preview(app.character_screen.slots[0])
	if not await idle(app) or not is_instance_valid(app.world_preview):fail("world");return
	var w=app.world_preview
	w.open_residence()
	for i in range(100):
		if not w.residence_pending:break
		await create_timer(.1).timeout
	var enter:Button=w.residence_body.get_child(0).get_child(1)
	enter.pressed.emit()
	for i in range(100):
		if not w.residence_pending:break
		await create_timer(.1).timeout
	if w.village.map_id!="residence":fail("enter");return
	w.open_command()
	w.submit_command("/creative")
	for i in range(50):
		if w.village.player.creative:break
		await create_timer(.1).timeout
	if not w.village.player.creative:fail("creative");return
	w.open_farm()
	if not w.farm_panel.visible:fail("panel");return
	w.select_farm(1)
	w.farm_buttons["pumpkin"].pressed.emit()
	if not await wait_farm(w) or w.village.farm_slot(1).get("status","")!="planted":fail("plant");return
	w.farm_buttons["water"].pressed.emit()
	if not await wait_farm(w) or w.village.farm_slot(1).get("status","")!="growing":fail("water");return
	w.select_farm(2)
	w.farm_buttons["adopt"].pressed.emit()
	if not await wait_farm(w) or w.village.farm_slot(2).get("status","")!="hungry":fail("adopt");return
	w.farm_buttons["feed"].pressed.emit()
	if not await wait_farm(w) or w.village.farm_slot(2).get("status","")!="fed":fail("feed");return
	for i in range(80):
		if w.village.farm_slot(1).get("stage",0)==3 and w.village.farm_slot(2).get("stage",0)==3:break
		await create_timer(.1).timeout
	if w.village.farm_root.get_child_count()!=2 or w.village.farm_slot(1).get("stage",0)!=3:fail("visible ready");return
	w.farm_buttons["collect"].pressed.emit()
	if not await wait_farm(w) or w.village.farm_slot(2).get("status","")!="hungry":fail("collect");return
	w.select_farm(1)
	w.farm_buttons["harvest"].pressed.emit()
	if not await wait_farm(w) or not w.village.farm_slot(1).is_empty() or w.item_quantity("pumpkin")!=0 or int(w.village.careers["farmer"]["xp"])!=0:fail("harvest creative");return
	print("CW_P15_FARM_UI_OK")
	w.close_farm()
	app.close_world_preview()
	await idle(app)
	app.logout()
	await idle(app)
	app.sound.stop();app.ambience.stop();app.click_sound.stop()
	await create_timer(.2).timeout
	app.queue_free()
	await create_timer(.3).timeout
	quit(0)
