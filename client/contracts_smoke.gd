extends SceneTree
func _initialize()->void:call_deferred("run")
func fail(msg:String)->void:
	push_error("CW_P18_CONTRACT_FAIL "+msg)
	quit(1)
func idle(app:Node)->bool:
	for i in range(100):
		if app.pending=="":return true
		await create_timer(.1).timeout
	return false
func wait_contract(p:Node)->bool:
	for i in range(100):
		if not p.pending:return true
		await create_timer(.1).timeout
	return false
func run()->void:
	var role:=OS.get_environment("CW_CONTRACT_ROLE")
	var app=load("res://main.tscn").instantiate()
	root.add_child(app)
	if not await idle(app) or not app.online:fail("health");return
	app.email.text="contract-"+role+"@example.test"
	app.password.text="fixture-only-password-123"
	app.submit_auth()
	if not await idle(app) or not is_instance_valid(app.character_screen):fail("login");return
	app.open_world_preview(app.character_screen.slots[0])
	if not await idle(app) or not is_instance_valid(app.world_preview):fail("world");return
	var w=app.world_preview
	var p=w.contracts_panel
	p.open()
	if not await wait_contract(p) or not p.visible:fail("panel near Oren");return
	await process_frame
	await process_frame
	if not Rect2(Vector2.ZERO,w.size).encloses(p.get_global_rect()):fail("panel outside viewport "+str(p.get_global_rect()));return
	if role=="owner":
		p.tabs.current_tab=3
		p.render()
		if not p.items.has("pine_log") or p.items.has("weapon_wood_sword"):fail("catalogue");return
		p.catalog.select(p.items.find("pine_log"))
		p.qty.value=5;p.reward.value=50;p.hours.value=1
		p.review_create()
		if not p.confirm.visible or not p.confirm.dialog_text.contains("51 G"):fail("review escrow");return
		p.confirm.canceled.emit();p.confirm.hide()
		if p.pending or int(w.village.inventory["gold"])!=100:fail("cancel confirmation");return
		p.review_create();p.confirm.confirmed.emit();p.confirm.hide()
		if not await wait_contract(p) or int(w.village.inventory["gold"])!=49:fail("escrow "+p.notice.text);return
		p.tabs.current_tab=1;p.render()
		if p.ids.size()!=1:fail("owner list");return
	else:
		if p.ids.size()!=1:fail("available contracts");return
		p.selected=p.ids[0];p.update_actions()
		p.primary.pressed.emit()
		if not p.confirm.visible:fail("accept review");return
		p.confirm.confirmed.emit();p.confirm.hide()
		if not await wait_contract(p):fail("accept");return
		p.tabs.current_tab=2;p.render()
		if p.ids.size()!=1:fail("work list");return
		p.selected=p.ids[0];p.update_actions()
		p.primary.pressed.emit();p.confirm.confirmed.emit();p.confirm.hide()
		if not await wait_contract(p) or w.item_quantity("pine_log")!=3 or int(p.data["wallet"]["gold"])!=50:fail("delivery "+str(p.data));return
	print("CW_P18_CONTRACT_UI_OK ",role)
	p.close()
	if p.visible or w.village.dialog_open:fail("close");return
	app.close_world_preview()
	await idle(app)
	app.logout()
	await idle(app)
	app.sound.stop();app.ambience.stop();app.click_sound.stop()
	await create_timer(.2).timeout
	app.queue_free()
	await create_timer(.3).timeout
	quit(0)
