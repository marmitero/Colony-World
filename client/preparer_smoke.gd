extends SceneTree
func _initialize()->void:call_deferred("run")
func fail(msg:String)->void:
	push_error("CW_P16_PREP_FAIL "+msg)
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
	var w=app.world_preview
	for i in range(50):
		if not w.quest_busy:break
		await create_timer(.1).timeout
	w.interact("nilo")
	for i in range(50):
		if not w.quest_busy:break
		await create_timer(.1).timeout
	if w.craft_buttons.size()!=6:fail("recipe count");return
	for id in ["wheat_stew","herbal_tea","pumpkin_stew","honey_tonic","potion_health_t2"]:
		for i in range(65):
			if not w.craft_buttons[id].disabled:break
			await create_timer(.1).timeout
		if w.craft_buttons[id].disabled:fail("recipe "+id);return
		w.craft_buttons[id].pressed.emit()
		for i in range(50):
			if w.item_quantity(id)==2:break
			await create_timer(.1).timeout
		if w.item_quantity(id)!=2:fail("craft "+id);return
	w.close_dialog()
	w.toggle_inventory()
	for id in ["wheat_stew","herbal_tea","pumpkin_stew","honey_tonic","potion_health_t2"]:
		w.inventory_selection=id
		w.refresh_inventory()
		if not w.inventory_use.visible or w.inventory_use.disabled:fail("consume button "+id);return
		w.inventory_use.pressed.emit()
		for i in range(50):
			if w.item_quantity(id)==1:break
			await create_timer(.1).timeout
		if w.item_quantity(id)!=1:fail("consume "+id);return
	if w.village.combat.get("buffs",[]).size()!=2 or not w.buff_label.visible or not w.buff_label.text.contains("ATQ +18%") or not w.buff_label.text.contains("EN +50%"):fail("buff HUD");return
	if int(w.village.inventory["potion_cd_ms"])<=0:fail("cooldown");return
	print("CW_P16_PREPARER_UI_OK")
	w.toggle_inventory()
	app.close_world_preview()
	await idle(app)
	app.logout()
	await idle(app)
	app.sound.stop();app.ambience.stop();app.click_sound.stop()
	await create_timer(.2).timeout
	app.queue_free()
	await create_timer(.3).timeout
	quit(0)
