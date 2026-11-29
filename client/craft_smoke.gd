extends SceneTree
func _initialize()->void:call_deferred("run")
func fail(msg:String)->void:
	push_error("CW_P1_1_CRAFT_FAIL "+msg)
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
	app.email.text="craft-fixture@example.test"
	app.password.text="fixture-only-password-123"
	app.submit_auth()
	if not await idle(app) or not is_instance_valid(app.character_screen):fail("login");return
	app.open_world_preview(app.character_screen.slots[0])
	if not await idle(app) or not is_instance_valid(app.world_preview):fail("world");return
	var world=app.world_preview
	if world.village.careers.size()!=6:fail("career snapshot");return
	for i in range(50):
		if not world.quest_busy:break
		await create_timer(.1).timeout
	world.interact("nilo")
	for i in range(50):
		if not world.quest_busy:break
		await create_timer(.1).timeout
	if not world.dialog_panel.visible or not is_instance_valid(world.craft_button) or world.craft_button.disabled:fail("recipe dialogue");return
	await process_frame
	print("CW_P1_1_CRAFT_DIALOG_RECT ",world.dialog_panel.get_global_rect())
	world.craft_button.pressed.emit()
	for i in range(50):
		if int(world.village.careers["preparer"]["xp"])==20:break
		await create_timer(.1).timeout
	if world.item_quantity("potion_health")!=4 or world.item_quantity("dew_herb")!=0 or world.item_quantity("water")!=0 or world.item_quantity("empty_vial")!=0 or world.item_quantity("slime_essence")!=0:fail("material conservation");return
	if int(world.village.careers["preparer"]["xp"])!=20 or int(world.village.careers["hunter"]["level"])!=1 or not world.craft_button.disabled:fail("xp and cooldown");return
	world.close_dialog()
	world.toggle_attributes()
	if not world.attribute_summary.text.contains("Preparador Nv. 1 · 20 XP"):fail("career UI");return
	print("CW_P1_1_CRAFT_UI_OK")
	app.close_world_preview()
	await idle(app)
	app.logout()
	await idle(app)
	app.sound.stop();app.ambience.stop();app.click_sound.stop()
	await create_timer(.4).timeout
	app.queue_free()
	await create_timer(.3).timeout
	quit(0)
