extends SceneTree
func _initialize()->void:call_deferred("run")
func fail(msg:String)->void:
	push_error("CW_RESIDENCE_DEV_FAIL "+msg)
	quit(1)
func idle(app:Node)->bool:
	for i in range(100):
		if app.pending=="":return true
		await create_timer(.1).timeout
	return false
func run()->void:
	var app=load("res://main.tscn").instantiate()
	root.add_child(app)
	if not await idle(app) or not app.online:fail("health");return
	app.email.text="residence-command@example.test"
	app.password.text="fixture-only-password-123"
	app.submit_auth()
	if not await idle(app) or not is_instance_valid(app.character_screen):fail("login");return
	app.open_world_preview(app.character_screen.slots[0])
	if not await idle(app) or not is_instance_valid(app.world_preview):fail("world");return
	var w=app.world_preview
	if int(w.village.inventory.get("gold",0))!=0:fail("initial gold");return
	w.open_command()
	if not w.command_panel.visible:fail("command panel");return
	w.command_input.text="/residence"
	w.command_input.text_submitted.emit(w.command_input.text)
	for i in range(100):
		if w.village.nearest_npc()=="sela" and int(w.village.inventory.get("gold",0))==10000:break
		await create_timer(.1).timeout
	if w.village.nearest_npc()!="sela" or int(w.village.inventory.get("gold",0))!=10000:fail("command action");return
	w.open_residence()
	for i in range(100):
		if not w.residence_pending:break
		await create_timer(.1).timeout
	if not w.residence_view.get("eligible",false):fail("eligibility");return
	var buy:Button=w.residence_body.get_child(0).get_child(1)
	if buy.disabled:fail("buy disabled");return
	buy.pressed.emit()
	for i in range(100):
		if not w.residence_pending:break
		await create_timer(.1).timeout
	if not w.residence_view.get("owned",false) or int(w.village.inventory.get("gold",0))!=0:fail("purchase");return
	print("CW_RESIDENCE_DEV_UI_OK")
	app.close_world_preview()
	await idle(app)
	app.logout()
	await idle(app)
	app.sound.stop();app.ambience.stop();app.click_sound.stop()
	await create_timer(.2).timeout
	app.queue_free()
	await create_timer(.3).timeout
	quit(0)

