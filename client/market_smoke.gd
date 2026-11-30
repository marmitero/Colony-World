extends SceneTree
func _initialize()->void:call_deferred("run")
func fail(msg:String)->void:
	push_error("CW_P17_MARKET_FAIL "+msg)
	quit(1)
func idle(app:Node)->bool:
	for i in range(100):
		if app.pending=="":return true
		await create_timer(.1).timeout
	return false
func wait_market(w:Node)->bool:
	for i in range(100):
		if not w.market_pending:return true
		await create_timer(.1).timeout
	return false
func run()->void:
	var role:=OS.get_environment("CW_MARKET_ROLE")
	var app=load("res://main.tscn").instantiate()
	root.add_child(app)
	if not await idle(app) or not app.online:fail("health");return
	app.email.text="market-"+role+"@example.test"
	app.password.text="fixture-only-password-123"
	app.submit_auth()
	if not await idle(app) or not is_instance_valid(app.character_screen):fail("login");return
	app.open_world_preview(app.character_screen.slots[0])
	if not await idle(app) or not is_instance_valid(app.world_preview):fail("world");return
	var w=app.world_preview
	w.open_market()
	if not await wait_market(w) or not w.market_panel.visible:fail("panel near Oren");return
	await process_frame
	await process_frame
	if not w.inventory_panel.visible or w.market_panel.get_global_rect().intersects(w.inventory_panel.get_global_rect()):fail("side by side "+str(w.market_panel.get_global_rect())+" "+str(w.inventory_panel.get_global_rect()));return
	if role=="seller":
		w.select_inventory_item("pine_log")
		if not w.market_order_ids.is_empty():fail("unexpected demand");return
		if w.market_item_ids.has("pumpkin") or not w.market_item_ids.has("pine_log"):fail("sell inventory only");return
		w.market_catalog.select(w.market_item_ids.find("pine_log"))
		w.render_market_orders()
		w.refresh_market_controls()
		w.market_qty.value=5
		w.market_price.value=10
		w.refresh_market_controls()
		if w.market_place.disabled:fail("sell button");return
		w.market_place.pressed.emit()
		if not w.market_confirm.visible:fail("confirm sell");return
		w.market_confirm.confirmed.emit()
		w.market_confirm.hide()
		if not await wait_market(w) or w.item_quantity("pine_log")!=3 or w.market_data["orders"].size()!=1:fail("listed "+str(w.market_data)+" qty="+str(w.item_quantity("pine_log"))+" status="+w.market_status.text);return
	else:
		if w.market_order_ids.size()!=1:fail("order visible");return
		w.select_market_order(0)
		w.market_qty.value=3
		w.market_price.value=10
		w.refresh_market_controls()
		if w.market_place.disabled:fail("buy button");return
		w.market_place.pressed.emit()
		if not w.market_confirm.visible or not w.market_confirm.dialog_text.contains("30 gold"):fail("confirm exact price");return
		w.market_confirm.canceled.emit()
		w.market_confirm.hide()
		if w.market_pending or w.item_quantity("pine_log")!=0:fail("cancel changed state");return
		w.market_place.pressed.emit()
		w.market_confirm.confirmed.emit()
		w.market_confirm.hide()
		if not await wait_market(w) or int(w.market_data["wallet"]["items"].get("pine_log",0))!=3:fail("match");return
		w.change_market_tab(3)
		w.market_selected_claim="pine_log"
		w.refresh_market_controls()
		w.market_claim.pressed.emit()
		if not await wait_market(w) or w.item_quantity("pine_log")!=3:fail("claim");return
	print("CW_P17_MARKET_UI_OK ",role)
	w.close_market()
	if w.inventory_panel.visible:fail("inventory not closed");return
	app.close_world_preview()
	await idle(app)
	app.logout()
	await idle(app)
	app.sound.stop();app.ambience.stop();app.click_sound.stop()
	await create_timer(.2).timeout
	app.queue_free()
	await create_timer(.3).timeout
	quit(0)
