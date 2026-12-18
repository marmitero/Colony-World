extends Control
const PROVISION_ITEMS=["fish_broth","wheat_stew","pumpkin_stew","herbal_tea","honey_tonic","travel_bread","honey_infusion"]
const WeatherTools=preload("res://ui/weather_tools.gd")
var weather_tools:PanelContainer
const ContractsPanel=preload("res://ui/contracts_panel.gd")
var contracts_panel:PanelContainer
const GameFonts=preload("res://ui/game_fonts.gd")
const HotbarSlot=preload("res://ui/hotbar_slot.gd")
const HotbarItem=preload("res://ui/hotbar_item.gd")
const OrbHUD=preload("res://ui/orb_hud.gd")
const RPGUI = preload("res://ui/rpg_ui.gd")
const Bravamar=preload("res://world/bravamar.gd")
const WorldAudio=preload("res://world/world_audio.gd")
var world_audio:Node
var recipes:Array=[]
var craft_button:Button
var craft_recipe:Dictionary={}
var craft_buttons:Dictionary={}
var station_catalog:Array=[]
var refine_cancel:Button
var refine_bar:ProgressBar
var last_refine_event:=0
var last_refine_active:=""
var region_banner:Label
var region_banner_until:=0
var previous_region:=""
var activity_panel:PanelContainer
var activity_text:RichTextLabel
var activity_toggle:Button
var activity:Array[String]=[]
var target_hp:ProgressBar
var last_attack:=0
var last_level:=0
var last_dead:=false
var hp_goal:=0.0
var xp_goal:=0.0
var hp_max:=1.0
var xp_max:=1.0
var bars_initialized:=false
var low_health:=false
var damage_pulse:ColorRect
var pulse_strength:=0.0

var village:Node3D
var app:Control
var status:Label
const MapCanvas=preload("res://world/map_canvas.gd")
var public_map_bounds:=Rect2()
var minimap_panel:PanelContainer
var map_panel:PanelContainer
var map_hint:Label
var big_map:Control
var location_hud:PanelContainer
var action_hud:PanelContainer
var context_hud:PanelContainer
var hud_panels:Array[Control]=[]
var feedback_until:=0
var gather_row:HBoxContainer
var gather_label:Label
var gather_button:Button
var single_button:Button
var gather_bar:ProgressBar
var last_gather_event:=0
var last_gather_active:=""
var zone_label:Label
var region_title:Label
var hp_bar:TextureProgressBar
var mana_orb:TextureProgressBar
var mana_text:Label
var energy_text:Label
var energy_bar:ProgressBar
var energy_goal:=0.0
var hotbar_bindings:Array[String]=["skill:basic","skill:cut","item:potion_health","","","","","","",""]
var hotbar_slots:Array[Button]=[]
var hotbar_menu:PopupMenu
var hotbar_edit_index:=0
var hotbar_menu_bindings:Array[String]=[]
var hotbar_signature:=""
var combat_row:HBoxContainer
var xp_bar:ProgressBar
var hp_text:Label
var buff_label:Label
var xp_text:Label
var target_text:Label
var combat_feedback:Label
var stop_button:Button
var respawn_button:Button
var attribute_panel:PanelContainer
var attribute_values:Dictionary={}
var attribute_buttons:Dictionary={}
var attribute_summary:Label
var last_kill:=0
var last_hurt:=0
var last_heal:=0
var inventory_panel:PanelContainer
var inventory_grid:GridContainer
var inventory_details:Label
var inventory_title:Label
var inventory_notice:Label
var dialog_notice:Label
var inventory_equip:Button
var inventory_use:Button
var inventory_equipped:Label
var inventory_selection:=""
var inventory_signature:=""
var naval_panel:PanelContainer
var naval_content:VBoxContainer
var naval_signature:=""
var item_catalog:Dictionary={}
var item_order:Array=[]
var icon_atlas:Texture2D
var camera_choice:OptionButton
var settings_panel:PanelContainer
var control_hint:Label
var command_panel:PanelContainer
var command_input:LineEdit
var market_panel:PanelContainer
var market_catalog:OptionButton
var market_tab:=0
var market_tabs:TabBar
var market_advanced:Button
var market_list_box:VBoxContainer
var market_custody:VBoxContainer
var inventory_detail_box:VBoxContainer
var market_search:LineEdit
var market_form:HBoxContainer
var market_list_title:Label
var market_empty:Label
var market_confirm:ConfirmationDialog
var market_confirm_body:Dictionary={}
var market_catalog_signature:=""
var market_price:SpinBox
var market_qty:SpinBox
var market_orders:ItemList
var market_claims:ItemList
var market_history:Label
var market_status:Label
var market_cost:Label
var market_balance:Label
var market_place:Button
var market_cancel:Button
var market_claim:Button
var market_pending:=false
var market_op:=""
var market_data:Dictionary={}
var market_item_ids:Array[String]=[]
var market_order_ids:Array[int]=[]
var market_claim_ids:Array[String]=[]
var market_selected_order:=0
var market_selected_claim:=""
var farm_panel:PanelContainer
var farm_picker:OptionButton
var farm_info:Label
var farm_notice:Label
var farm_buttons:Dictionary={}
var farm_selected:=0
var farm_pending:=false
var farm_signature:=""
var farm_menu:Button
var farm_clear_dialog:ConfirmationDialog
var farm_clear_id:=0
var build_panel:PanelContainer
var build_selected_id:=0
var build_editing:=false
var build_selection_label:Label
var build_move:Button
var build_new:Button
var build_list_signature:=""
var build_delete_dialog:ConfirmationDialog
var build_delete_id:=0
var build_recipe:OptionButton
var build_existing:OptionButton
var build_x:SpinBox
var build_z:SpinBox
var build_rotation:=0
var build_rotate:Button
var build_info:Label
var build_notice:Label
var build_confirm:Button
var build_remove:Button
var build_pending:=false
var build_ids:Array=[]
var build_signature:=""
var build_button:Button
var residence_panel:PanelContainer
var residence_body:VBoxContainer
var residence_name:LineEdit
var residence_notice:Label
var residence_overview:Label
var residence_op:=""
var residence_pending:=false
var residence_view:Dictionary={}
var quest:Dictionary={}
var quest_http:HTTPRequest
var quest_busy:=false
var request_kind:=""
var active_npc:=""
var quest_label:Label
var prompt_label:Label
var talk_button:Button
var dialog_panel:PanelContainer
var dialog_title:Label
var dialog_bio:Label
var dialog_text:Label
var choices:VBoxContainer
var journal_panel:PanelContainer
var journal_text:Label
func setup(parent:Control,character:Dictionary,state:Dictionary)->void:
	app=parent
	recipes=JSON.parse_string(FileAccess.get_file_as_string("res://world/recipes.json"))
	station_catalog=JSON.parse_string(FileAccess.get_file_as_string("res://world/stations.json"))
	for item in JSON.parse_string(FileAccess.get_file_as_string("res://world/items.json")):
		item_catalog[item["id"]]=item
		item_order.append(item["id"])
	icon_atlas=load("res://world/item_icons/atlas.png")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	village=Bravamar.new()
	village.selected=character
	village.state=state
	village.session_token=app.session_token
	village.camera_mode=app.camera_mode
	village.animate=not app.reduced_motion
	add_child(village)
	# Compact HUD: fixed corner cards, narrow action strip, contextual feedback.
	var style:=StyleBoxFlat.new()
	style.bg_color=Color(.055,.095,.085,.96)
	style.border_color=Color(.58,.47,.29,.8)
	style.set_border_width_all(1)
	style.shadow_color=Color(0,0,0,.28)
	style.shadow_size=5
	style.set_corner_radius_all(8)
	style.content_margin_left=14
	style.content_margin_right=14
	style.content_margin_top=10
	style.content_margin_bottom=10
	var small:=style.duplicate() as StyleBoxFlat
	small.bg_color=Color(.045,.078,.07,.88)
	small.border_color=Color(.58,.47,.29,.53)
	small.shadow_size=3
	small.set_corner_radius_all(6)
	small.content_margin_left=9
	small.content_margin_right=9
	small.content_margin_top=6
	small.content_margin_bottom=6

	location_hud=hud_panel(small,Control.PRESET_TOP_RIGHT)
	location_hud.offset_left=-348
	location_hud.offset_right=-12
	location_hud.offset_top=12
	location_hud.grow_horizontal=Control.GROW_DIRECTION_BEGIN
	var location_box:=VBoxContainer.new()
	location_box.add_theme_constant_override("separation",2)
	location_hud.add_child(location_box)
	var location_row:=HBoxContainer.new()
	location_row.alignment=BoxContainer.ALIGNMENT_CENTER
	location_row.add_theme_constant_override("separation",7)
	location_box.add_child(location_row)
	region_title=app.label("",15,Color("#ead2a3"))
	region_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	region_title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	location_row.add_child(region_title)
	var separator:Label=app.label(" | ",15,Color("#ab966c"))
	separator.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	location_row.add_child(separator)
	zone_label=app.label("Zona segura",15,Color("#a8d89b"))
	zone_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	zone_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	location_row.add_child(zone_label)
	for text in [region_title,separator,zone_label]:
		text.add_theme_color_override("font_outline_color",Color("#0a070b"))
		text.add_theme_constant_override("outline_size",4)
	location_hud.tooltip_text="Esc · Menu de opções"
	build_maps(small)
	location_hud.resized.connect(position_minimap)
	position_minimap()
	status=app.label("",11,Color("#ffad92"))
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	location_box.add_child(status)
	status.hide()

	# One bottom-center combat dock: HP orb | XP above actions | mana orb.
	action_hud=hud_panel(small,Control.PRESET_CENTER_BOTTOM)
	action_hud.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	action_hud.offset_bottom=-12
	action_hud.grow_horizontal=Control.GROW_DIRECTION_BOTH
	action_hud.grow_vertical=Control.GROW_DIRECTION_BEGIN
	var dock:=HBoxContainer.new()
	dock.alignment=BoxContainer.ALIGNMENT_CENTER
	dock.add_theme_constant_override("separation",5)
	action_hud.add_child(dock)
	hp_bar=OrbHUD.create("health")
	dock.add_child(hp_bar)
	hp_text=OrbHUD.caption(hp_bar,"HP",Color("#fff0dd"))
	var center_panel:=PanelContainer.new()
	center_panel.add_theme_stylebox_override("panel",RPGUI.skin("panel",16,12,8))
	center_panel.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	dock.add_child(center_panel)
	var center:=VBoxContainer.new()
	center.custom_minimum_size.x=457
	center.add_theme_constant_override("separation",3)
	center_panel.add_child(center)
	xp_bar=make_meter("green")
	center.add_child(xp_bar)
	xp_text=meter_caption(xp_bar)
	energy_bar=make_meter("purple")
	center.add_child(energy_bar)
	energy_text=meter_caption(energy_bar)
	combat_row=HBoxContainer.new()
	combat_row.alignment=BoxContainer.ALIGNMENT_CENTER
	combat_row.add_theme_constant_override("separation",3)
	center.add_child(combat_row)
	mana_orb=OrbHUD.create("mana")
	dock.add_child(mana_orb)
	mana_text=OrbHUD.caption(mana_orb,"MANA",Color("#e3f5ff"))
	load_hotbar()
	for i in range(10):
		var slot:=HotbarSlot.new()
		combat_row.add_child(slot)
		slot.setup(self,i)
		hotbar_slots.append(slot)
	hotbar_menu=PopupMenu.new()
	hotbar_menu.id_pressed.connect(func(id):assign_hotbar(hotbar_edit_index,hotbar_menu_bindings[id]))
	add_child(hotbar_menu)

	context_hud=hud_panel(small,Control.PRESET_CENTER_BOTTOM)
	context_hud.offset_bottom=-62
	context_hud.grow_horizontal=Control.GROW_DIRECTION_BOTH
	context_hud.grow_vertical=Control.GROW_DIRECTION_BEGIN
	var context_box:=VBoxContainer.new()
	context_box.add_theme_constant_override("separation",3)
	context_hud.add_child(context_box)
	buff_label=app.label("",13,Color("#b6e3a1"))
	buff_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	context_box.add_child(buff_label)
	buff_label.hide()
	stop_button=hud_button("Esc · Parar","Cancelar ataque")
	stop_button.pressed.connect(func():village.player.cancel_auto_attack())
	context_box.add_child(stop_button)
	stop_button.hide()
	respawn_button=hud_button("Renascer","Retornar ao ponto seguro da região")
	respawn_button.pressed.connect(func():village.player.action("/v1/world/respawn",{}))
	context_box.add_child(respawn_button)
	respawn_button.hide()
	target_text=app.label("",12,Color("#f2dfa0"))
	target_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	context_box.add_child(target_text)
	target_text.hide()
	target_hp=ProgressBar.new()
	target_hp.custom_minimum_size=Vector2(190,5)
	target_hp.show_percentage=false
	target_hp.add_theme_stylebox_override("fill",bar_style(Color("#bf6554")))
	target_hp.add_theme_stylebox_override("background",bar_style(Color("#27332b")))
	context_box.add_child(target_hp)
	target_hp.hide()
	talk_button=hud_button("E · Conversar","Interaja com NPC próximo")
	talk_button.pressed.connect(func():interact(village.nearest_npc()))
	context_box.add_child(talk_button)
	talk_button.hide()
	gather_label=app.label("",12,Color("#c3e6a2"))
	gather_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	context_box.add_child(gather_label)
	gather_label.hide()
	gather_row=HBoxContainer.new()
	gather_row.alignment=BoxContainer.ALIGNMENT_CENTER
	context_box.add_child(gather_row)
	gather_button=hud_button("G · Coletar","Coleta contínua; G cancela")
	gather_button.pressed.connect(func():start_gather(true))
	gather_row.add_child(gather_button)
	single_button=hud_button("T · 1 carga","Coleta manual única")
	single_button.pressed.connect(func():start_gather(false))
	gather_row.add_child(single_button)
	gather_row.hide()
	gather_bar=ProgressBar.new()
	gather_bar.custom_minimum_size=Vector2(190,5)
	gather_bar.show_percentage=false
	gather_bar.max_value=6000
	gather_bar.add_theme_stylebox_override("fill",bar_style(Color("#a5ce76")))
	context_box.add_child(gather_bar)
	gather_bar.hide()
	prompt_label=app.label("",11,Color("#ffdb80"))
	context_box.add_child(prompt_label)
	prompt_label.hide()
	combat_feedback=app.label("",12,Color("#ecd4a0"))
	combat_feedback.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	combat_feedback.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	combat_feedback.custom_minimum_size.x=340
	context_box.add_child(combat_feedback)
	combat_feedback.hide()
	context_hud.hide()

	settings_panel=hud_panel(style,Control.PRESET_TOP_RIGHT)
	settings_panel.offset_left=-318
	settings_panel.offset_right=-12
	settings_panel.offset_top=56
	settings_panel.grow_horizontal=Control.GROW_DIRECTION_BEGIN
	settings_panel.hide()
	var settings_box:=VBoxContainer.new()
	settings_box.add_theme_constant_override("separation",7)
	settings_panel.add_child(settings_box)
	settings_box.add_child(RPGUI.title("MENU DE JOGO",15))
	var property_menu:=hud_button("R · Terrenos","Residências privadas")
	property_menu.pressed.connect(open_residence)
	settings_box.add_child(property_menu)
	build_button=hud_button("V · Construção","Construir no terreno próprio")
	build_button.pressed.connect(open_construction)
	settings_box.add_child(build_button)
	farm_menu=hud_button("K · Fazenda","Cultivar e criar animais")
	farm_menu.pressed.connect(open_farm)
	settings_box.add_child(farm_menu)
	farm_menu.hide()
	build_button.hide()
	quest_label=app.label("Carregando missão…",12,Color("#ffdb80"))
	quest_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	settings_box.add_child(quest_label)
	settings_box.add_child(app.label("Visão do jogo (F5)",13))
	camera_choice=OptionButton.new()
	for name_ in ["Visão superior","Terceira pessoa","Primeira pessoa"]:camera_choice.add_item(name_)
	camera_choice.select(village.camera_mode)
	camera_choice.item_selected.connect(func(mode):village.set_camera_mode(mode))
	settings_box.add_child(camera_choice)
	var recenter:=hud_button("Centralizar câmera","Restaurar câmera")
	recenter.pressed.connect(village.recenter_camera)
	settings_box.add_child(recenter)
	var marker:=hud_button("Exibir / ocultar rótulos","Identificação dos elementos do mundo")
	marker.pressed.connect(village.toggle_markers)
	settings_box.add_child(marker)
	control_hint=app.label("",12)
	control_hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	settings_box.add_child(control_hint)
	var effects_choice:=OptionButton.new()
	effects_choice.add_item("Sombras e partículas · padrão")
	effects_choice.add_item("Sombras e partículas · baixo")
	effects_choice.select(1 if bool(app.config.get_value("video","low_effects",false)) else 0)
	village.set_low_effects(effects_choice.selected==1)
	effects_choice.item_selected.connect(func(index:int):
		village.set_low_effects(index==1)
		app.config.set_value("video","low_effects",index==1)
		app.config.save("user://settings.cfg")
	)
	settings_box.add_child(effects_choice)
	settings_box.add_child(app.label("ÁUDIO",13,Color("#ead2a3")))
	for setting in [["master","Volume geral",.45],["music","Música",.55],["effects","Efeitos",.65],["ambient","Ambiente",.45]]:
		var key:String=setting[0]
		var row:=HBoxContainer.new()
		var label:Label=app.label(setting[1],12)
		label.custom_minimum_size.x=90
		row.add_child(label)
		var slider:=HSlider.new()
		slider.min_value=0
		slider.max_value=1
		slider.step=.05
		slider.value=float(app.config.get_value("menu","volume",.45)) if key=="master" else float(app.config.get_value("audio",key,setting[2]))
		slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		slider.custom_minimum_size.x=95
		slider.value_changed.connect(func(value):set_audio_option(key,value))
		row.add_child(slider)
		settings_box.add_child(row)
	var activity_button:=hud_button("F8 · Atividade","Histórico local de eventos")
	activity_button.pressed.connect(toggle_activity)
	settings_box.add_child(activity_button)
	var back:=hud_button("Voltar aos personagens","Retornar ao salão")
	back.pressed.connect(app.close_world_preview)
	settings_box.add_child(back)
	var close_menu:=hud_button("Fechar menu (Esc)","Fechar menu")
	close_menu.pressed.connect(func():settings_panel.hide())
	settings_box.add_child(close_menu)
	village.player.state_changed.connect(update_status)
	village.player.session_lost.connect(app.session_expired)
	village.player.resynchronized.connect(reset_event_baseline)
	village.camera_mode_changed.connect(on_camera_mode)
	on_camera_mode(village.camera_mode)
	build_residence_ui(style)
	build_construction_ui(style)
	build_farm_ui(style)
	build_market_ui(style)
	contracts_panel=ContractsPanel.new()
	add_child(contracts_panel)
	contracts_panel.setup(self,style)
	hud_panels.append(contracts_panel)
	village.player.contract_response.connect(contracts_panel.response)
	village.player.market_response.connect(on_market_response)
	village.player.farm_response.connect(on_farm_response)
	build_command_ui(style)
	village.player.building_response.connect(on_building_response)
	village.player.residence_response.connect(on_residence_response)
	build_quest_ui(style)
	build_attributes(style)
	build_inventory(style)
	village.attack_requested.connect(attack)
	village.target_changed.connect(update_combat)
	village.player.auto_changed.connect(update_combat)
	village.player.action_feedback.connect(show_item_feedback)
	build_naval(small)
	village.player.state_changed.connect(update_naval)
	village.npc_requested.connect(interact)
	village.gather_requested.connect(start_gather)
	quest_http=HTTPRequest.new()
	quest_http.timeout=6
	add_child(quest_http)
	quest_http.request_completed.connect(quest_response)
	send_quest("quest","/v1/world/quests",HTTPClient.METHOD_GET,"")
	build_polish(small)
	world_audio=WorldAudio.new()
	village.player.tool_impact.connect(func(effect:String):world_audio.play_effect(effect))
	add_child(world_audio)
	configure_audio()
	reset_event_baseline(state)
	last_level=int(state.get("combat",{}).get("level",1))
	last_dead=bool(state.get("combat",{}).get("dead",false))
	update_status()


func update_status()->void:
	if is_instance_valid(market_panel) and market_panel.visible:
		rebuild_market_catalog()
		refresh_market_controls()
	if is_instance_valid(farm_menu):farm_menu.visible=village.instance_id==village.selected.get("id")
	if is_instance_valid(farm_panel) and farm_panel.visible:
		if village.instance_id!=village.selected.get("id"):close_farm()
		else:refresh_farm()
	if is_instance_valid(build_button):build_button.visible=village.instance_id==village.selected.get("id")
	if is_instance_valid(build_panel) and build_panel.visible:
		if village.instance_id!=village.selected.get("id"):close_construction()
		else:refresh_construction(false)
	region_title.text="RESIDÊNCIA · TERRENO PRIVADO" if village.map_id=="residence" else "DESFILADEIRO FERRUGEM · 10–15" if village.map_id=="ferrugem" else "PRADO DAS CERCAS · 5–9" if village.map_id=="prado" else "BOSQUE DO ORVALHO · 1–5" if village.map_id=="bosque" else "BRAVAMAR · VILA INICIAL"
	if village.map_id=="alto_mar":region_title.text="ALTO-MAR · NAVEGAÇÃO LIVRE"
	if previous_region!=village.map_id:
		previous_region=village.map_id
		if is_instance_valid(world_audio):world_audio.set_region("bosque" if previous_region=="residence" else previous_region)
		show_region_banner()
	for district in village.region_geometry.get("districts",[]):
		if village.map_id==district["id"]:
			region_title.text=String(district["title"]).to_upper()
			break
	zone_label.text="Área privada · segura" if village.map_id=="residence" else "Não PvP" if village.map_id not in ["bravamar","forjaponte","porto_junco","vigilia_alta","farol_vigilia"] else "Zona segura"
	if village.player.zone=="arena":
		zone_label.text="Arena PvP"
	elif village.player.zone=="pvp":
		zone_label.text="PvP ativo"
	zone_label.add_theme_color_override("font_color",Color("#ffb294") if village.player.zone in ["arena","pvp"] else Color("#a8d89b"))
	update_combat()
	status.text="Reconectando…" if not village.player.online else "Resposta lenta…" if village.player.slow_connection else ""
	status.visible=not status.text.is_empty()
	if talk_button!=null:
		var id:String=village.nearest_npc()
		talk_button.visible=id!="" and not village.dialog_open
		talk_button.disabled=quest_busy
		talk_button.text="E · "+village.npc_catalog[id]["name"] if id!="" else "E · Conversar"
	update_gather_hud()
	refresh_craft()
	refresh_context()

func on_camera_mode(mode:int)->void:
	app.set_camera_preference(mode)
	camera_choice.select(mode)
	control_hint.text="F5: trocar visão  •  WASD / clique: mover  •  Shift: correr  •  Q/E: girar (E perto de NPC: falar)  •  Rodinha: zoom · G coleta / T uma carga · 1–0 atalhos · B bolsa · C atributos · J diário · Esc menu" if mode==0 else "F5: trocar visão  •  WASD: mover  •  Shift: correr  •  Botão direito + mouse: olhar  •  Q/E: girar (E perto de NPC: falar) · G coleta / T uma carga · 1–0 atalhos · B bolsa · C atributos · J diário · Esc menu"

func build_quest_ui(style:StyleBoxFlat)->void:
	dialog_panel=PanelContainer.new()
	dialog_panel.add_theme_stylebox_override("panel",RPGUI.panel(style))
	add_child(dialog_panel)
	dialog_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dialog_panel.offset_left=-300
	dialog_panel.offset_right=300
	dialog_panel.offset_top=-180
	var box:=VBoxContainer.new()
	box.add_theme_constant_override("separation",10)
	dialog_panel.add_child(box)
	dialog_title=app.label("",24,Color("#ead2a3"))
	GameFonts.story(dialog_title,26)
	box.add_child(dialog_title)
	dialog_bio=app.label("",15,Color("#a8d89b"))
	dialog_bio.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	GameFonts.story(dialog_bio,18)
	box.add_child(dialog_bio)
	dialog_text=app.label("",17)
	GameFonts.story(dialog_text,21)
	dialog_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	dialog_text.custom_minimum_size=Vector2(560,100)
	box.add_child(dialog_text)
	dialog_notice=app.label("",14,Color("#e9d3a0"))
	box.add_child(dialog_notice)
	refine_bar=ProgressBar.new()
	refine_bar.custom_minimum_size=Vector2(300,6)
	refine_bar.show_percentage=false
	refine_bar.add_theme_stylebox_override("fill",bar_style(Color("#c4a353")))
	refine_bar.add_theme_stylebox_override("background",bar_style(Color("#27332b")))
	box.add_child(refine_bar)
	refine_bar.hide()
	var choices_scroll:=ScrollContainer.new()
	choices_scroll.custom_minimum_size=Vector2(560,185)
	choices_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	choices_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	box.add_child(choices_scroll)
	choices=VBoxContainer.new()
	choices.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	choices_scroll.add_child(choices)
	var close:Button=app.button("Encerrar conversa (Esc)")
	close.pressed.connect(close_dialog)
	box.add_child(close)
	dialog_panel.hide()
	journal_panel=PanelContainer.new()
	journal_panel.add_theme_stylebox_override("panel",RPGUI.panel(style))
	add_child(journal_panel)
	journal_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	journal_panel.offset_left=-280
	journal_panel.offset_right=280
	journal_panel.offset_top=-160
	var jbox:=VBoxContainer.new()
	journal_panel.add_child(jbox)
	jbox.add_child(RPGUI.title("DIÁRIO DE AVENTURA",18))
	journal_text=app.label("",17)
	GameFonts.story(journal_text,21)
	journal_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	journal_text.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var journal_scroll:=ScrollContainer.new()
	journal_scroll.custom_minimum_size=Vector2(510,260)
	journal_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	jbox.add_child(journal_scroll)
	journal_scroll.add_child(journal_text)
	var done:Button=app.button("Fechar diário (J)")
	done.pressed.connect(toggle_journal)
	jbox.add_child(done)
	journal_panel.hide()

func build_maps(style:StyleBoxFlat)->void:
	minimap_panel=hud_panel(style,Control.PRESET_TOP_RIGHT)
	minimap_panel.offset_left=-198
	minimap_panel.offset_right=-12
	minimap_panel.tooltip_text="M · Abrir mapa"
	minimap_panel.clip_contents=true
	var mini:=MapCanvas.new()
	mini.custom_minimum_size=Vector2(166,126)
	minimap_panel.add_child(mini)
	mini.setup(village,true)
	mini.destination_chosen.connect(choose_map_destination)
	public_map_bounds=mini.bounds

	map_panel=hud_panel(style,Control.PRESET_FULL_RECT)
	map_panel.anchor_left=.08
	map_panel.anchor_right=.92
	map_panel.anchor_top=.10
	map_panel.anchor_bottom=.90
	var body:=VBoxContainer.new()
	body.add_theme_constant_override("separation",8)
	map_panel.add_child(body)
	var top:=HBoxContainer.new()
	body.add_child(top)
	var title:=RPGUI.title("MAPA · COLONY WORLD",20)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var center_button:=hud_button("Centralizar","Restaurar enquadramento")
	center_button.pressed.connect(func():reset_map_view())
	top.add_child(center_button)
	var close:=hud_button("Fechar (M)","Fechar mapa")
	close.pressed.connect(close_map)
	top.add_child(close)
	var clip:=PanelContainer.new()
	clip.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	clip.clip_contents=true
	clip.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_child(clip)
	big_map=MapCanvas.new()
	clip.add_child(big_map)
	big_map.setup(village,false)
	big_map.destination_chosen.connect(choose_map_destination)
	map_hint=app.label("",13,Color("#d2cba2"))
	body.add_child(map_hint)
	map_panel.hide()

func position_minimap()->void:
	if is_instance_valid(minimap_panel):
		minimap_panel.offset_top=location_hud.offset_top+location_hud.size.y+8
		minimap_panel.offset_bottom=minimap_panel.offset_top+minimap_panel.get_combined_minimum_size().y

func reset_map_view()->void:
	map_hint.text="Navegue com WASD · Linha dourada indica o limite da carta · Roda para zoom" if big_map.charting() else "Clique para ir · Roda para zoom · Arraste com o botão direito"
	big_map.recenter()
	if village.instance_id!="":big_map.center=Vector2.ZERO

func close_map()->void:
	map_panel.hide()
	village.map_open=false

func choose_map_destination(point:Vector2)->void:
	if big_map.charting():return
	if village.dialog_open or village.build_mode or village.player.interaction_locked or village.player.dead:return
	close_map()
	village.player.walk_to(point)

func _input(event:InputEvent)->void:
	if is_instance_valid(weather_tools) and weather_tools.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
			close_weather_tools()
			get_viewport().set_input_as_handled()
		return
	if is_instance_valid(naval_panel) and naval_panel.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_H,KEY_ESCAPE]:
			close_naval()
			get_viewport().set_input_as_handled()
		return
	if is_instance_valid(map_panel) and map_panel.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_M,KEY_ESCAPE]:
			close_map()
			get_viewport().set_input_as_handled()
		return
	if is_instance_valid(contracts_panel) and contracts_panel.visible:
		if contracts_panel.confirm.visible:return
		if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
			contracts_panel.close()
			get_viewport().set_input_as_handled()
		return
	if is_instance_valid(hotbar_menu) and hotbar_menu.visible:return
	if is_instance_valid(market_panel) and market_panel.visible:
		if is_instance_valid(market_confirm) and market_confirm.visible:return
		if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
			close_market()
			get_viewport().set_input_as_handled()
		return
	if is_instance_valid(farm_clear_dialog) and farm_clear_dialog.visible:return
	if is_instance_valid(farm_panel) and farm_panel.visible:
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and not is_hud_point(event.position):
			var id:int=village.building_at_screen(event.position)
			if not farm_kind(village.building_by_id(id)).is_empty():select_farm(id)
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode in [KEY_ESCAPE,KEY_K]:
				close_farm()
				get_viewport().set_input_as_handled()
			elif event.keycode==KEY_F5:
				village.set_camera_mode((village.camera_mode+1)%3)
				get_viewport().set_input_as_handled()
			elif event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SLASH]:
				close_farm()
				open_command(event.keycode==KEY_SLASH)
				get_viewport().set_input_as_handled()
			return
	if is_instance_valid(build_delete_dialog) and build_delete_dialog.visible:return
	if is_instance_valid(build_panel) and build_panel.visible and event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and not is_hud_point(event.position):
		if build_pending:
			get_viewport().set_input_as_handled()
			return
		if not build_editing:
			var picked:int=village.building_at_screen(event.position)
			if picked>0:
				select_building(picked)
				get_viewport().set_input_as_handled()
				return
			if build_selected_id>0:
				clear_build_selection()
		var ray:Vector3=village.camera.project_ray_origin(event.position)
		var direction:Vector3=village.camera.project_ray_normal(event.position)
		if absf(direction.y)>.001:
			var t:float=-ray.y/direction.y
			if t>0:
				var p:Vector3=ray+direction*t
				var snapped:Vector2=village.snap_build_position(current_building(),Vector2(p.x-1000.0,p.z))
				build_x.value=snapped.x
				build_z.value=snapped.y
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if is_instance_valid(build_panel) and build_panel.visible:
			if event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SLASH]:
				close_construction()
				open_command(event.keycode==KEY_SLASH)
				get_viewport().set_input_as_handled()
			elif event.keycode==KEY_ESCAPE:
				if build_editing or build_selected_id>0:clear_build_selection()
				else:close_construction()
				get_viewport().set_input_as_handled()
			elif event.keycode==KEY_F5:
				village.set_camera_mode((village.camera_mode+1)%3)
				get_viewport().set_input_as_handled()
			elif event.keycode==KEY_M and build_selected_id>0:
				begin_build_edit()
				get_viewport().set_input_as_handled()
			elif event.keycode==KEY_DELETE and build_selected_id>0:
				dismantle_construction()
				get_viewport().set_input_as_handled()
			elif event.keycode==KEY_R:
				rotate_construction()
				get_viewport().set_input_as_handled()
			return
		if is_instance_valid(command_panel) and command_panel.visible:
			if event.keycode==KEY_ESCAPE:
				close_command()
				get_viewport().set_input_as_handled()
			return
		if event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SLASH] and not village.dialog_open and not inventory_panel.visible and not journal_panel.visible and not attribute_panel.visible and not settings_panel.visible:
			open_command(event.keycode==KEY_SLASH)
			get_viewport().set_input_as_handled()
		elif event.keycode==KEY_H and not village.dialog_open and not inventory_panel.visible and not journal_panel.visible and not attribute_panel.visible and not settings_panel.visible and not residence_panel.visible:
			open_naval()
			get_viewport().set_input_as_handled()
		elif event.keycode==KEY_K and not village.dialog_open and not inventory_panel.visible and not journal_panel.visible and not attribute_panel.visible:
			open_farm()
			get_viewport().set_input_as_handled()
		elif event.keycode==KEY_M and not village.dialog_open and not inventory_panel.visible and not journal_panel.visible and not attribute_panel.visible and not settings_panel.visible and not residence_panel.visible and not village.build_mode:
			village.release_mouse()
			village.map_open=true
			reset_map_view()
			map_panel.show()
			move_child(map_panel,-1)
			get_viewport().set_input_as_handled()
		elif event.keycode==KEY_V and not village.dialog_open and not inventory_panel.visible and not journal_panel.visible and not attribute_panel.visible:
			open_construction()
			get_viewport().set_input_as_handled()
		elif event.keycode==KEY_R and not village.dialog_open and not inventory_panel.visible and not journal_panel.visible and not attribute_panel.visible:
			open_residence()
			get_viewport().set_input_as_handled()
		elif event.keycode==KEY_ESCAPE and is_instance_valid(residence_panel) and residence_panel.visible:
			close_residence()
			get_viewport().set_input_as_handled()
		elif event.keycode==KEY_F8:
			toggle_activity()
			get_viewport().set_input_as_handled()
		elif event.keycode==KEY_ESCAPE and is_instance_valid(activity_panel) and activity_panel.visible:
			activity_panel.hide()
			get_viewport().set_input_as_handled()
		elif event.keycode==KEY_ESCAPE and settings_panel.visible:
			settings_panel.hide()
			get_viewport().set_input_as_handled()
		elif event.keycode==KEY_B and not village.dialog_open:
			toggle_inventory()
			get_viewport().set_input_as_handled()
		elif event.keycode in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_0] and not hotbar_menu.visible and not village.dialog_open and not inventory_panel.visible and not journal_panel.visible and not attribute_panel.visible and not settings_panel.visible:
			activate_hotbar(9 if event.keycode==KEY_0 else int(event.keycode)-int(KEY_1))
			get_viewport().set_input_as_handled()
		elif event.keycode==KEY_ESCAPE and inventory_panel.visible:
			toggle_inventory()
			get_viewport().set_input_as_handled()
		elif event.keycode==KEY_ESCAPE and village.dialog_open:
			if not quest_busy:close_dialog()
			get_viewport().set_input_as_handled()
		elif event.keycode==KEY_ESCAPE and attribute_panel.visible:
			toggle_attributes()
			get_viewport().set_input_as_handled()
		elif event.keycode==KEY_ESCAPE and journal_panel.visible:
			toggle_journal()
			get_viewport().set_input_as_handled()
		elif event.keycode==KEY_ESCAPE:
			village.release_mouse()
			if village.player.auto_target!="" or village.player.gathering_requested or (village.gathering.get("active","")!="" and not village.player.gather_cancel_pending):
				village.player.cancel_auto_attack()
				village.player.cancel_gather()
			else:
				settings_panel.show()
			get_viewport().set_input_as_handled()
		elif event.keycode==KEY_C and not village.dialog_open:
			toggle_attributes()
			get_viewport().set_input_as_handled()
		elif event.keycode==KEY_J and not village.dialog_open and not attribute_panel.visible:
			toggle_journal()
			get_viewport().set_input_as_handled()

func build_naval(style:StyleBoxFlat)->void:
	naval_panel=hud_panel(style,Control.PRESET_CENTER_RIGHT)
	naval_panel.offset_left=-328
	naval_panel.offset_right=-18
	naval_panel.offset_top=-175
	naval_panel.grow_vertical=Control.GROW_DIRECTION_BOTH
	naval_content=VBoxContainer.new()
	naval_content.add_theme_constant_override("separation",7)
	naval_panel.add_child(naval_content)
	naval_panel.hide()

func open_naval()->void:
	if village.player.dead:return
	if village.player.boat_id=="" and not village.naval.get("near_quay",false):
		notify_hud("Aproxime-se da ponta de um cais para navegar.")
		return
	village.release_mouse()
	village.player.cancel_destination()
	village.player.cancel_auto_attack()
	village.player.cancel_gather()
	village.player.interaction_locked=true
	village.enabled=false
	naval_signature=""
	naval_panel.show()
	update_naval()

func close_naval()->void:
	naval_panel.hide()
	village.player.interaction_locked=false
	village.enabled=true

func naval_action(op:String,item:String="",amount:int=0)->void:
	if op in ["board","depart","disembark","moor","recover"]:close_naval()
	village.player.action("/v1/world/naval",{"op":op,"item":item,"quantity":amount})

func naval_button(text:String,op:String,enabled:bool=true)->void:
	var button:=hud_button(text,"")
	button.disabled=not enabled
	button.pressed.connect(func():naval_action(op))
	naval_content.add_child(button)

func update_naval()->void:
	if not is_instance_valid(naval_panel) or not naval_panel.visible:return
	var boat:Dictionary=village.naval.get("boat",{})
	var boat_id:=String(village.player.boat_id)
	var cargo:Array=village.naval.get("cargo",[]) if village.naval.get("cargo") is Array else []
	var bag:Array=village.inventory.get("items",[])
	var condition:=floori(float(boat.get("condition",100)))
	var near_berth:bool=village.naval.get("can_moor",false)
	var licensed:bool=village.naval.get("licensed",false)
	var at_island:bool=village.naval.get("quay","")=="vigilia"
	var expedition:bool=boat.get("expedition",false)
	var signature:=str(boat.get("owner",""),boat.get("moored",true),boat.get("open",false),boat.get("seats",[]),boat_id,condition,near_berth,licensed,at_island,expedition,village.naval.get("available",false),cargo,bag)
	if signature==naval_signature:return
	naval_signature=signature
	for child in naval_content.get_children():
		naval_content.remove_child(child)
		child.queue_free()
	var title:=Label.new()
	title.text="CARTA DE ALTO-MAR" if expedition else "ESTALEIRO  ·  NAVEGAÇÃO"
	title.add_theme_color_override("font_color",Color("#ead7a3"))
	naval_content.add_child(title)
	var status:=Label.new()
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size.x=260
	naval_content.add_child(status)
	var owner:bool=boat.get("owner","")==village.player.character.get("id","")
	var moored:bool=boat.get("moored",false)
	if boat.is_empty():
		status.text="Bote do estaleiro disponível para uma saída costeira."
		naval_button("Reservar embarcação","commission",village.naval.get("available",false) and (not at_island or licensed))
	else:
		var occupied:=0
		for sailor in boat.get("seats",[]):
			if sailor!="":occupied+=1
		status.text="%s   ·   %d/3 lugares   ·   Casco %d%%"%["Atracado" if moored else "Em águas costeiras",occupied,condition]
		if boat_id!="":
			if moored:
				naval_button("Desembarcar","disembark")
				if owner:naval_button("Soltar amarras","depart",condition>=15)
			elif owner:
				status.text+="
WASD para navegar. Aproxime-se da ponta do cais para atracar."
				naval_button("Atracar","moor",near_berth)
				naval_button("Pedir reboque ao cais","recover")
			else:
				status.text+="
O piloto conduz a embarcação."
		elif moored:
			var seats:Array=boat.get("seats",["","",""])
			naval_button("Embarcar","board",(not expedition or licensed) and (owner or (boat.get("open",false) and (seats[1]=="" or seats[2]==""))))
			if not owner and village.naval.get("available",false):naval_button("Reservar bote liberado","commission")
			if owner:
				if not expedition and not at_island:naval_button("Aparelhar para alto-mar","outfit",licensed and occupied==0)
				naval_button("Fechar embarque a visitantes" if boat.get("open",false) else "Permitir até dois passageiros","permissions")
				if condition<100:naval_button("Fazer manutenção do casco","repair")
				var total:=0
				for stack in cargo:total+=int(stack["quantity"])
				var hold:=Label.new()
				hold.text="Porão de materiais   ·   %d/30"%total
				naval_content.add_child(hold)
				naval_cargo_row("Carregar","load",bag)
				naval_cargo_row("Retirar","unload",cargo)
				naval_button("Devolver bote ao estaleiro","stow",occupied==0)
		else:
			status.text+="
Aguarde o retorno ao cais."
	var close:=hud_button("Fechar  ·  H","")
	close.pressed.connect(close_naval)
	naval_content.add_child(close)

func naval_cargo_row(label:String,op:String,stacks:Array)->void:
	var row:=HBoxContainer.new()
	var picker:=OptionButton.new()
	picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	for stack:Dictionary in stacks:
		var id:=String(stack["item_id"])
		var item:Dictionary=item_catalog.get(id,{})
		if item.get("kind","")!="material" or item.get("bound",false):continue
		picker.add_item("%s ×%d"%[item.get("name",id),int(stack["quantity"])])
		picker.set_item_metadata(picker.item_count-1,id)
	if picker.item_count==0:return
	row.add_child(picker)
	var amount:=SpinBox.new()
	amount.min_value=1
	amount.max_value=30
	amount.value=1
	row.add_child(amount)
	var button:=hud_button(label,"")
	button.pressed.connect(func():naval_action(op,str(picker.get_selected_metadata()),int(amount.value)))
	row.add_child(button)
	naval_content.add_child(row)

func toggle_journal()->void:
	if village.dialog_open or attribute_panel.visible or inventory_panel.visible:return
	village.player.cancel_auto_attack()
	village.player.cancel_gather()
	village.release_mouse()
	journal_panel.visible=not journal_panel.visible
	village.player.interaction_locked=journal_panel.visible
	# Prevent click-to-move behind the journal.
	village.enabled=not journal_panel.visible

func interact(id:String,action:String="talk")->void:
	if quest_busy or id=="" or journal_panel.visible or attribute_panel.visible or inventory_panel.visible or village.player.dead:return
	active_npc=id
	village.player.cancel_auto_attack()
	village.player.cancel_gather()
	village.release_mouse()
	village.dialog_open=true
	village.player.interaction_locked=true
	send_quest("interact","/v1/world/interact",HTTPClient.METHOD_POST,JSON.stringify({"npc_id":id,"action":action}))

func send_quest(kind:String,path:String,method:HTTPClient.Method,body:String)->void:
	quest_busy=true
	request_kind=kind
	var error:=quest_http.request("http://127.0.0.1:3000"+path,PackedStringArray(["Authorization: Bearer "+app.session_token,"Content-Type: application/json"]),method,body)
	if error!=OK:
		quest_busy=false
		close_dialog()
		quest_label.text="Não foi possível consultar o servidor."

func quest_response(result:int,code:int,_headers:PackedStringArray,body:PackedByteArray)->void:
	quest_busy=false
	var data:Variant=JSON.parse_string(body.get_string_from_utf8())
	if result!=HTTPRequest.RESULT_SUCCESS or code!=200 or not data is Dictionary:
		close_dialog()
		quest_label.text="Aproxime-se do NPC e tente novamente." if data is Dictionary and data.get("error")=="npc_too_far" else "Não foi possível concluir a interação. Tente novamente."
		return
	quest=data if request_kind=="quest" else data["quest"]
	refresh_quest()
	if request_kind=="interact":
		var npc:Dictionary=data["npc"]
		dialog_notice.text=""
		dialog_title.text=npc["name"]+" · "+npc["role"]
		dialog_bio.text=npc["bio"]
		dialog_text.text=npc["dialog"]+("

"+data["text"] if data["text"]!="" else "")
		for child in choices.get_children():
			choices.remove_child(child)
			child.queue_free()
		for choice in data["choices"]:
			var action:String=choice["action"]
			var button:Button=app.button(choice["label"],action!="pause")
			button.pressed.connect(func():interact(active_npc,action))
			choices.add_child(button)
		for id in item_order:
			var item:Dictionary=item_catalog[id]
			if item["vendor"]!=active_npc and not (active_npc=="porto_boticaria" and item["vendor"]=="nilo"):continue
			var offer:Button=app.button("Comprar "+item["name"]+" · "+str(int(item["price"]))+" G")
			offer.icon=item_icon(id)
			offer.expand_icon=true
			offer.pressed.connect(func():village.player.action("/v1/world/buy",{"npc":active_npc,"item":id}))
			choices.add_child(offer)
		if active_npc=="nilo":
			choices.add_child(app.label("PREPARO · receitas T1 e T2",14,Color("#ead2a3")))
		if active_npc in ["oren","forja_corretor","porto_corretor","vigilia_corretor"]:
			var market_button:Button=app.button("Mercado · ordens e retiradas")
			market_button.pressed.connect(func():close_dialog();open_market())
			choices.add_child(market_button)
			if active_npc=="oren":
				var contract_button:Button=app.button("Contratos · encomendas e serviços")
				contract_button.pressed.connect(func():close_dialog();contracts_panel.open())
				choices.add_child(contract_button)
		if active_npc=="sela":
			var property_button:Button=app.button("Residências · escritura e acesso")
			property_button.pressed.connect(func():close_dialog();open_residence())
			choices.add_child(property_button)
		craft_button=null
		craft_recipe={}
		craft_buttons={}
		refine_cancel=null
		for station in station_catalog:
			if station["npc"]==active_npc:
				var title:Label=app.label("%s · T%d"%[station["name"],station["tier"]],14,Color("#f2dfa0"))
				choices.add_child(title)
		for recipe in recipes:
			if recipe["npc"]!=active_npc and not (active_npc=="forja_mestra" and recipe["npc"]=="tovan"):continue
			var button:Button=app.button(recipe["name"],true)
			button.custom_minimum_size.y=52 if active_npc=="nilo" else 42
			button.add_theme_font_size_override("font_size",12)
			button.pressed.connect(func():village.player.action("/v1/world/craft",{"recipe":recipe["id"]}))
			choices.add_child(button)
			craft_buttons[recipe["id"]]=button
			if craft_button==null:
				craft_button=button
				craft_recipe=recipe
		if active_npc in ["dara","tovan","forja_mestra","vigilia_lapidaria"]:
			refine_cancel=app.button("Cancelar lote")
			refine_cancel.pressed.connect(func():village.player.action("/v1/world/refine_stop",{}))
			choices.add_child(refine_cancel)
			choices.move_child(refine_cancel,0)
			refine_cancel.hide()

	dialog_panel.show()
	update_status()

func refresh_quest()->void:
	quest_label.text=str(int(quest["completed"]))+"/3 · "+quest["title"]
	village.set_quest_targets(quest["targets"])
	var lines:=PackedStringArray()
	for id in quest["targets"]:
		lines.append(village.npc_catalog[id]["name"])
	journal_text.text=quest["title"]+"  ("+str(quest["completed"])+"/3)

"+quest["objective"]
	if not lines.is_empty():journal_text.text+="

Procure: "+", ".join(lines)
	if quest["progress"]["land_deed_unlocked"]:journal_text.text+="

Escritura: elegibilidade liberada. Procure Sela e reúna 10.000 gold. Abra R · Terrenos para consultar o registro."

	var forge_objective:=String(quest.get("forge_objective",""))
	if not forge_objective.is_empty():
		journal_text.text+="\n\nEstrada da Ferraria\n"+forge_objective
	var recanto_objective:=String(quest.get("recanto_objective",""))
	if not recanto_objective.is_empty():
		journal_text.text+="\n\nAmostras do Recanto\n"+recanto_objective
	var ash_objective:=String(quest.get("ash_objective",""))
	if not ash_objective.is_empty():
		journal_text.text+="\n\nRonda das Brasas\n"+ash_objective
	var coast_objective:=String(quest.get("coast_objective",""))
	if not coast_objective.is_empty():
		journal_text.text+="\n\nProvisões do Junco\n"+coast_objective
	var voyage_objective:=String(quest.get("voyage_objective",""))
	if not voyage_objective.is_empty():journal_text.text+="\n\n"+voyage_objective
	var cape_objective:=String(quest.get("cape_objective",""))
	if not cape_objective.is_empty():
		journal_text.text+="\n\nA Última Lanterna\n"+cape_objective
	var abyss_objective:=String(quest.get("abyss_objective",""))
	if not abyss_objective.is_empty():
		journal_text.text+="\n\nRota das Sondas\n"+abyss_objective
	var storm_objective:=String(quest.get("storm_objective",""))
	if not storm_objective.is_empty():
		journal_text.text+="\n\nInspeção dos Arcos\n"+storm_objective
	var coral_objective:=String(quest.get("coral_objective",""))
	if not coral_objective.is_empty():
		journal_text.text+="\n\nCaderno da Maré\n"+coral_objective
	var watch_objective:=String(quest.get("watch_objective",""))
	if not watch_objective.is_empty():
		journal_text.text+="\n\nMemória da Vigia\n"+watch_objective
	var crown_objective:=String(quest.get("crown_objective",""))
	if not crown_objective.is_empty():
		journal_text.text+="\n\nO Registro do Cume\n"+crown_objective
	var ridge_objective:=String(quest.get("ridge_objective",""))
	if not ridge_objective.is_empty():
		journal_text.text+="\n\nTrilha das Rajadas\n"+ridge_objective
	var cliff_objective:=String(quest.get("cliff_objective",""))
	if not cliff_objective.is_empty():
		journal_text.text+="\n\nSal das Falésias\n"+cliff_objective
	var salvage_objective:=String(quest.get("salvage_objective",""))
	if not salvage_objective.is_empty():
		journal_text.text+="\n\nResgate nas Balsas\n"+salvage_objective
	var cedar_objective:=String(quest.get("cedar_objective",""))
	if not cedar_objective.is_empty():
		journal_text.text+="\n\nMarcos da Vigília\n"+cedar_objective
	var economy_objective:=String(quest.get("economy_objective",""))
	if not economy_objective.is_empty():
		journal_text.text+="\n\nOfícios da Estrada\n"+economy_objective
		var focus:=String(quest.get("economy_focus",""))
		if not focus.is_empty():journal_text.text+="\nEspecialização: "+focus

func close_dialog()->void:
	if quest_busy:return
	if active_npc in ["dara","tovan","forja_mestra","vigilia_lapidaria"] and (village.refining.get("active","")!="" or village.player.request_action=="/v1/world/craft" or village.player.queued_path=="/v1/world/craft"):
		village.player.action("/v1/world/refine_stop",{})
	dialog_panel.hide()
	active_npc=""
	village.dialog_open=false
	village.player.interaction_locked=false
	update_status()

func bar_style(c:Color)->StyleBoxTexture:
	return RPGUI.bar(c)

func build_attributes(style:StyleBoxFlat)->void:
	attribute_panel=PanelContainer.new()
	attribute_panel.add_theme_stylebox_override("panel",RPGUI.panel(style))
	add_child(attribute_panel)
	attribute_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	attribute_panel.offset_left=-270
	attribute_panel.offset_right=270
	attribute_panel.offset_top=-175
	var box:=VBoxContainer.new()
	box.add_theme_constant_override("separation",7)
	attribute_panel.add_child(box)
	box.add_child(app.label("ATRIBUTOS  /  CAÇADOR",22,Color("#ead2a3")))
	attribute_summary=app.label("",15)
	attribute_summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	box.add_child(attribute_summary)
	var names:Dictionary={"strength":"FOR · Força / dano físico","agility":"AGI · Agilidade / crítico","intelligence":"INT · Inteligência / magia futura","vitality":"VIT · Vitalidade / vida e defesa","spirit":"ESP · Espírito / mana e resistência"}
	for key in names:
		var row:=HBoxContainer.new()
		box.add_child(row)
		var title:Label=app.label(names[key],14)
		title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(title)
		var val:Label=app.label("10",15,Color("#a8d89b"))
		row.add_child(val)
		attribute_values[key]=val
		var plus:Button=app.button("+")
		plus.pressed.connect(func():village.player.action("/v1/world/attributes",{"attribute":key}))
		row.add_child(plus)
		attribute_buttons[key]=plus
	var close:Button=app.button("Fechar (C)")
	close.pressed.connect(toggle_attributes)
	box.add_child(close)
	attribute_panel.hide()

func toggle_attributes()->void:
	if village.dialog_open or journal_panel.visible or inventory_panel.visible:return
	village.player.cancel_auto_attack()
	village.player.cancel_gather()
	village.release_mouse()
	attribute_panel.visible=not attribute_panel.visible
	village.enabled=not attribute_panel.visible
	village.player.interaction_locked=attribute_panel.visible
	update_combat()

func attack(kind:String)->void:
	if village.dialog_open or journal_panel.visible or attribute_panel.visible or inventory_panel.visible or village.player.dead:return
	if village.selected_mob=="":village.select_nearest()
	if village.selected_mob=="":
		notify_hud("Selecione um adversário com Tab ou clique." if village.player.zone=="arena" else "Selecione uma criatura ou adversário com Tab ou clique." if village.player.zone=="pvp" else "Selecione uma criatura com Tab ou clique.")
		return
	village.player.start_auto_attack(village.selected_mob,kind)

func update_combat()->void:
	if target_text==null or attribute_panel==null or village.combat.is_empty():return
	var data:Dictionary=village.combat
	refresh_buffs(data)
	village.selected["level"]=data["level"]
	village.selected["gold"]=village.inventory.get("gold",0)
	village.selected["inventory"]=village.inventory.get("items",[])
	village.selected["equipment"]=village.inventory.get("equipment",{})
	village.selected["progression"]={"xp":data["xp"],"points":data["points"],"attributes":data["attributes"]}
	if is_instance_valid(village.player_marker):village.player_marker.text="%s · Nv. %d"%[village.selected.get("name","Viajante"),int(data["level"])]
	hp_text.text="HP\n%d/%d" % [data["hp"],data["max_hp"]]
	hp_bar.tooltip_text="Vida: %d de %d" % [data["hp"],data["max_hp"]]
	var mana_value:=int(data["mana"])
	var mana_max:=maxi(1,int(data.get("max_mana",mana_value)))
	mana_orb.max_value=mana_max
	mana_orb.value=mana_value
	mana_text.text="MANA\n%d/%d"%[mana_value,mana_max]
	mana_orb.tooltip_text="Mana: %d de %d. O combate atual utiliza energia; mana ainda não é consumida."%[mana_value,mana_max]
	energy_goal=float(data["energy"])
	energy_bar.max_value=maxf(1,float(data.get("max_energy",100)))
	energy_text.text="ENERGIA %d/%d"%[int(energy_goal),int(energy_bar.max_value)]
	hp_max=maxf(1,float(data["max_hp"]))
	hp_goal=float(data["hp"])
	hp_bar.max_value=hp_max
	var danger:=hp_goal/hp_max<.25
	if danger!=low_health:
		low_health=danger
		hp_bar.tint_progress=Color("#ffb7a7") if danger else Color.WHITE
	xp_text.text="XP %d/%d" % [data["xp"],data["xp_next"]]
	xp_max=maxf(1,float(data["xp_next"]))
	xp_goal=float(data["xp"])
	xp_bar.max_value=xp_max
	if not bars_initialized:
		hp_bar.value=hp_goal
		xp_bar.value=xp_goal
		energy_bar.value=energy_goal
		bars_initialized=true
	var id:String=village.selected_mob
	var targets:Dictionary=village.combat_targets()
	if targets.has(id):
		var m:Dictionary=targets[id]
		var d:float=village.player.authority.distance_to(Vector2(m["x"],m["z"]))
		target_text.text="%s · %d/%d HP · %.1fm" % [m["name"],m["hp"],m["max_hp"],d]
	else:target_text.text=""
	target_text.visible=targets.has(id)
	target_hp.visible=target_text.visible
	if target_hp.visible:
		target_hp.max_value=maxf(1,float(targets[id]["max_hp"]))
		target_hp.value=targets[id]["hp"]
	stop_button.visible=village.player.auto_target!=""
	if stop_button.visible:target_text.text+=" • "+village.player.auto_status
	refresh_hotbar()
	respawn_button.visible=data["dead"]
	respawn_button.disabled=int(data.get("respawn_ms",0))>0
	respawn_button.text="Renascer %.1fs" % (float(data.get("respawn_ms",0))/1000.0) if respawn_button.disabled else "Renascer"
	if int(data.get("attack_event",0))!=last_attack:
		world_audio.play_effect("cut" if int(data.get("cut_cd_ms",0))>4500 else "swing")
	last_attack=int(data.get("attack_event",0))
	if data["dead"] and not last_dead:
		notify_hud("Derrotado · Renasça em Bravamar.",4000)
		world_audio.play_effect("defeat")
	elif data["dead"]:pass
	elif int(data["kill_event"])!=last_kill:
		world_audio.play_effect("loot")
		var rewards:=PackedStringArray()
		for drop in data.get("loot",[]):
			rewards.append("%d× %s" %[drop["quantity"],item_catalog.get(drop["item_id"],{}).get("name",drop["item_id"])])
		if int(data.get("loot_gold",0))>0:rewards.append("+%d G"%data["loot_gold"])
		notify_hud("+%d XP · %s%s" %[data["reward"],", ".join(rewards)," · bolsa cheia" if int(data.get("loot_lost",0))>0 else ""],3800)
	elif int(data.get("heal_event",0))!=last_heal:
		world_audio.play_effect("heal")
		notify_hud("+%d HP · Poção consumida"%data["heal"])
	elif int(data["hurt_event"])!=last_hurt:
		world_audio.play_effect("hit")
		if not app.reduced_motion:pulse_strength=.36
		notify_hud("−%d HP" % data["damage"],1500)
	if last_level>0 and int(data["level"])>last_level:
		world_audio.play_effect("level")
		var message:="Nível %d alcançado!"%int(data["level"])
		record_activity(message)
		if is_instance_valid(region_banner):
			region_banner.text=message
			region_banner_until=Time.get_ticks_msec()+2200
			region_banner.show()
	last_level=int(data["level"])
	last_dead=bool(data["dead"])
	last_kill=data["kill_event"]
	last_hurt=data["hurt_event"]
	last_heal=data.get("heal_event",0)
	refresh_inventory()
	attribute_summary.text="%s · Nível %d · %d G\n%d pontos livres · ATQ %d · DEF %d\nCrítico %.1f%% · Vida máxima %d" % [village.selected.get("name","Viajante"),int(data["level"]),village.inventory.get("gold",0),data["points"],data["attack"],data["armor"],100*float(data["crit"]),data["max_hp"]]
	attribute_summary.text+="\nColetor Nv. %d • XP %d/%d"%[village.gathering.get("level",1),village.gathering.get("xp",0),village.gathering.get("xp_next",70)]
	for entry in [["preparer","Preparador"],["builder","Construtor"],["merchant","Mercador"],["farmer","Fazendeiro"]]:
		var pr:Dictionary=village.careers.get(entry[0],{"level":1,"xp":0})
		attribute_summary.text+="\n%s Nv. %d · %d XP%s"%[entry[1],pr["level"],pr["xp"],"" if entry[0]=="preparer" else " (futuro)"]
	for key in attribute_values:
		attribute_values[key].text=str(int(data["attributes"][key]))
		attribute_buttons[key].disabled=int(data["points"])<=0 or int(data["attributes"][key])>=120 or data["dead"]

func item_icon(id:String)->Texture2D:
	var atlas_id:=String(item_catalog.get(id,{}).get("icon",id))
	var custom_path:="res://world/item_icons/farm/"+atlas_id+".svg"
	if ResourceLoader.exists(custom_path):return load(custom_path) as Texture2D
	var i:=item_order.find(atlas_id)
	if i<0 or icon_atlas==null:return null
	var tex:=AtlasTexture.new()
	tex.atlas=icon_atlas
	tex.region=Rect2((i%5)*128,(i / 5)*128,128,128)
	return tex

func build_inventory(style:StyleBoxFlat)->void:
	inventory_panel=PanelContainer.new()
	inventory_panel.add_theme_stylebox_override("panel",RPGUI.panel(style))
	add_child(inventory_panel)
	inventory_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	inventory_panel.offset_left=-420
	inventory_panel.offset_right=420
	inventory_panel.offset_top=-248
	var box:=VBoxContainer.new()
	box.add_theme_constant_override("separation",8)
	inventory_panel.add_child(box)
	inventory_title=app.label("INVENTÁRIO",21,Color("#ead2a3"))
	box.add_child(inventory_title)
	inventory_equipped=app.label("",14,Color("#a8d89b"))
	inventory_equipped.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	box.add_child(inventory_equipped)
	inventory_notice=app.label("",14,Color("#e9d3a0"))
	box.add_child(inventory_notice)
	var body:=HBoxContainer.new()
	body.add_theme_constant_override("separation",14)
	box.add_child(body)
	inventory_grid=GridContainer.new()
	inventory_grid.columns=8
	inventory_grid.add_theme_constant_override("h_separation",4)
	inventory_grid.add_theme_constant_override("v_separation",4)
	body.add_child(inventory_grid)
	var detail:=VBoxContainer.new()
	inventory_detail_box=detail
	detail.custom_minimum_size.x=280
	detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.add_child(detail)
	inventory_details=app.label("Selecione um item.",15)
	inventory_details.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	inventory_details.custom_minimum_size.x=270
	detail.add_child(inventory_details)
	inventory_equip=app.button("Equipar")
	inventory_equip.pressed.connect(equip_selected)
	detail.add_child(inventory_equip)
	inventory_use=app.button("Consumir poção")
	inventory_use.pressed.connect(consume_selected)
	detail.add_child(inventory_use)
	var close:Button=app.button("Fechar bolsa (B / Esc)")
	close.pressed.connect(toggle_inventory)
	box.add_child(close)
	inventory_panel.hide()

func toggle_inventory()->void:
	if is_instance_valid(market_panel) and market_panel.visible:close_market();return
	if village.dialog_open or journal_panel.visible or attribute_panel.visible:return
	village.player.cancel_auto_attack()
	village.player.cancel_gather()
	village.release_mouse()
	inventory_panel.visible=not inventory_panel.visible
	village.enabled=not inventory_panel.visible
	village.player.interaction_locked=inventory_panel.visible
	refresh_inventory()

func item_quantity(id:String)->int:
	var n:=0
	for stack in village.inventory.get("items",[]):
		if stack["item_id"]==id:n+=int(stack["quantity"])
	return n

func use_potion()->void:
	if village.player.dead:return
	var id:="potion_health" if item_quantity("potion_health")>0 else "potion_health_t2"
	if item_quantity(id)<=0:return
	village.player.action("/v1/world/potion",{"item":id})

func consume_selected()->void:
	if village.player.dead or item_quantity(inventory_selection)<=0:return
	if inventory_selection in ["potion_health","potion_health_t2"]:
		village.player.action("/v1/world/potion",{"item":inventory_selection})
	elif inventory_selection in PROVISION_ITEMS:
		village.player.action("/v1/world/consume",{"item":inventory_selection})

func equip_selected()->void:
	if not item_catalog.has(inventory_selection):return
	var item:Dictionary=item_catalog[inventory_selection]
	var slot:String=item["slot"]
	if slot=="":return
	var equipped:String=village.inventory.get("equipment",{}).get(slot,"")
	village.player.action("/v1/world/equipment",{"slot":slot,"item":"" if equipped==inventory_selection else inventory_selection})

func select_inventory_item(id:String)->void:
	inventory_selection=id
	if market_panel.visible:
		market_search.clear()
		market_tabs.current_tab=1
		change_market_tab(1)
		var index:=market_item_ids.find(id)
		if index>=0:
			market_catalog.select(index)
			market_selected_order=0
			render_market_orders()
			refresh_market_controls()
		else:market_status.text="Este item está equipado ou vinculado e não pode ser anunciado."
	refresh_inventory()

func market_inventory_layout(active:bool)->void:
	inventory_grid.columns=5 if active else 8
	inventory_detail_box.custom_minimum_size.x=190 if active else 280
	inventory_details.custom_minimum_size.x=180 if active else 270
	inventory_signature=""
	if active:
		inventory_panel.set_anchor(SIDE_LEFT,.5)
		inventory_panel.set_anchor(SIDE_RIGHT,1)
		inventory_panel.set_anchor(SIDE_TOP,.5)
		inventory_panel.set_anchor(SIDE_BOTTOM,.5)
		inventory_panel.offset_left=6
		inventory_panel.offset_right=-12
		inventory_panel.offset_top=-265
		inventory_panel.offset_bottom=265
	else:
		inventory_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		inventory_panel.offset_left=-420
		inventory_panel.offset_right=420
		inventory_panel.offset_top=-248
	inventory_title.add_theme_font_size_override("font_size",14 if active else 21)

func refresh_inventory()->void:
	if inventory_panel==null or village.inventory.is_empty():return
	var data:Dictionary=village.inventory
	refresh_hotbar()
	if not inventory_panel.visible:return
	inventory_title.text="BOLSA  •  %d/40 slots  •  %.2f/80 kg  •  %d G"%[data["slots"],float(data["weight_g"])/1000,data["gold"]]
	var equipment:Dictionary=data["equipment"]
	var equip_names:=PackedStringArray()
	for slot in ["weapon","chest","pickaxe","axe"]:
		var equipped:String=equipment.get(slot,"")
		equip_names.append(item_catalog.get(equipped,{}).get("name","Vazio"))
	inventory_equipped.text="Equipado: "+ " | ".join(equip_names)
	var signature:=JSON.stringify(data["items"])+JSON.stringify(equipment)+inventory_selection
	if inventory_panel.visible and signature!=inventory_signature:
		inventory_signature=signature
		for node in inventory_grid.get_children():
			inventory_grid.remove_child(node)
			node.queue_free()
		var stacks:Array=data["items"]
		for i in range(40):
			var b:=HotbarItem.new()
			b.world=self
			b.custom_minimum_size=Vector2(42,40) if market_panel.visible else Vector2(60,58)
			b.add_theme_stylebox_override("normal",RPGUI.skin("slot",4,2,2))
			b.add_theme_stylebox_override("disabled",RPGUI.skin("slot",4,2,2))
			b.expand_icon=true
			if i<stacks.size():
				var stack:Dictionary=stacks[i]
				var id:String=stack["item_id"]
				b.binding="item:"+id
				b.icon=item_icon(id)
				b.text=str(int(stack["quantity"])) if int(stack["quantity"])>1 else ""
				b.tooltip_text=item_catalog[id]["name"]+" · "+str(int(stack["quantity"]))+" · "+("Incomum" if item_catalog[id]["rarity"]=="uncommon" else "Comum")
				if item_catalog[id]["rarity"]=="uncommon":
					var border:=StyleBoxFlat.new()
					border.bg_color=Color("#244036")
					border.set_corner_radius_all(5)
					border.set_border_width_all(2)
					border.border_color=Color("#9bd47b")
					b.add_theme_stylebox_override("normal",border)
				if equipment.values().has(id):b.modulate=Color("#c2e9b4")
				if inventory_selection==id:b.modulate=Color("#ffcf72")
				b.pressed.connect(func():select_inventory_item(id))
			else:b.disabled=true
			inventory_grid.add_child(b)
	if not item_catalog.has(inventory_selection) or item_quantity(inventory_selection)<=0:
		inventory_details.text="Selecione um item para consultar seus atributos."
		inventory_equip.hide()
		inventory_use.hide()
		return
	var item:Dictionary=item_catalog[inventory_selection]
	var quality:="Incomum" if item["rarity"]=="uncommon" else "Comum"
	var desc:="%s\n%s · T%d · %d un.\n%s\nPeso: %.2f kg/un."%[item["name"],quality,item["tier"],item_quantity(inventory_selection),item["description"],float(item["weight_g"])/1000]
	if item["bound"]:desc+="\nVinculado · isento de peso inicial"
	var meets:=true
	var req:=PackedStringArray()
	var names:Dictionary={"strength":"FOR","agility":"AGI","intelligence":"INT","vitality":"VIT","spirit":"ESP"}
	for key in item["requirements"]:
		req.append("%s %d"%[names[key],item["requirements"][key]])
		if int(village.combat["attributes"][key])<int(item["requirements"][key]):meets=false
	if not req.is_empty():desc+="\nRequisitos: "+", ".join(req)
	if not meets:desc+=" (insuficiente)"
	if float(item["power"])>0:desc+="\nDano base: %.1f"%item["power"]
	if float(item["armor"])>0:desc+="\nArmadura: %.1f · Resistência: %.1f"%[item["armor"],item["resistance"]]
	inventory_details.text=desc
	inventory_equip.visible=item["slot"]!="" and not market_panel.visible
	inventory_equip.disabled=not meets or village.player.dead
	inventory_equip.text="Desequipar" if equipment.get(item["slot"],"")==inventory_selection else "Equipar"
	var is_potion:=inventory_selection in ["potion_health","potion_health_t2"]
	inventory_use.visible=not market_panel.visible and (is_potion or inventory_selection in PROVISION_ITEMS)
	inventory_use.text="Consumir "+str(item["name"])
	inventory_use.disabled=village.player.dead or (is_potion and (int(village.inventory.get("potion_cd_ms",0))>0 or village.combat.get("hp",0)>=village.combat.get("max_hp",0)))


func show_item_feedback(message:String)->void:
	if not quest_busy and (message.begins_with("Teste de residência preparado") or (int(quest.get("progress",{}).get("economy_step",0)) in [1,2] and (message.begins_with("Preparo concluído") or message.begins_with("Consumível usado")))):
		send_quest("quest","/v1/world/quests",HTTPClient.METHOD_GET,"")
	notify_hud(message)
	if inventory_panel!=null and inventory_panel.visible:inventory_notice.text=message
	if dialog_panel!=null and dialog_panel.visible:dialog_notice.text=message

func hud_panel(style:StyleBoxFlat,preset:Control.LayoutPreset)->PanelContainer:
	var panel:=PanelContainer.new()
	panel.add_theme_stylebox_override("panel",RPGUI.panel(style))
	add_child(panel)
	panel.set_anchors_and_offsets_preset(preset)
	hud_panels.append(panel)
	return panel

func hud_button(text:String,tip:String)->Button:
	var b:=Button.new()
	b.text=text
	b.tooltip_text=tip
	b.focus_mode=Control.FOCUS_NONE
	b.custom_minimum_size.y=26
	b.add_theme_font_size_override("font_size",12)
	RPGUI.button(b)
	b.pressed.connect(func():app.click_sound.play())
	return b

func notify_hud(message:String,duration:int=2600)->void:
	if combat_feedback==null:return
	if combat_feedback.text!=message or Time.get_ticks_msec()>=feedback_until:record_activity(message)
	combat_feedback.text=message
	feedback_until=Time.get_ticks_msec()+duration
	refresh_context()

func refresh_context()->void:
	if context_hud==null:return
	combat_feedback.visible=not combat_feedback.text.is_empty() and Time.get_ticks_msec()<feedback_until
	context_hud.visible=target_text.visible or talk_button.visible or combat_feedback.visible or gather_label.visible or stop_button.visible or respawn_button.visible or buff_label.visible

func _process(delta:float)->void:
	if is_instance_valid(contracts_panel):contracts_panel.tick()
	if market_pending and not village.player.online:
		market_pending=false
		if is_instance_valid(market_status):market_status.text="Conexão interrompida. Atualize o mercado após reconectar."
	if farm_pending and not village.player.online:
		farm_pending=false
		farm_notice.text="Conexão interrompida; confira o estado após reconectar."
	if build_pending and not village.player.online:
		build_pending=false
		if is_instance_valid(build_notice):build_notice.text="Conexão interrompida; confira o terreno após reconectar."
	if residence_pending and not village.player.online:
		residence_pending=false
		if is_instance_valid(residence_notice):residence_notice.text="Conexão interrompida. Atualize após reconectar."
	if context_hud!=null:
		refresh_context()
		fit_bottom(action_hud,12.0)
		if context_hud.visible:fit_bottom(context_hud,action_hud.size.y+20.0)
		if bars_initialized:
			var k:=1.0 if app.reduced_motion else minf(1,delta*12)
			hp_bar.value=lerpf(hp_bar.value,hp_goal,k)
			xp_bar.value=lerpf(xp_bar.value,xp_goal,k)
			energy_bar.value=lerpf(energy_bar.value,energy_goal,k)
		if is_instance_valid(region_banner):
			region_banner.visible=Time.get_ticks_msec()<region_banner_until
		if is_instance_valid(damage_pulse):
			damage_pulse.visible=pulse_strength>0.0
			pulse_strength=move_toward(pulse_strength,0.0,delta*1.4)
			damage_pulse.material.set_shader_parameter("strength",pulse_strength)

func fit_bottom(panel:PanelContainer,bottom:float)->void:
	# Reset to actual minimum after context/actions disappear, without full-width containers.
	var extent:=panel.get_combined_minimum_size()
	if not panel.size.is_equal_approx(extent) or not is_equal_approx(panel.offset_left,-extent.x*.5) or not is_equal_approx(panel.offset_bottom,-bottom):
		panel.offset_left=-extent.x*.5
		panel.offset_right=extent.x*.5
		panel.offset_top=-bottom-extent.y
		panel.offset_bottom=-bottom

func is_hud_point(point:Vector2)->bool:
	if is_instance_valid(activity_toggle) and activity_toggle.get_global_rect().has_point(point):return true
	for panel in hud_panels:
		if panel.is_visible_in_tree() and panel.get_global_rect().has_point(point):return true
	for panel in [dialog_panel,journal_panel,attribute_panel,inventory_panel,residence_panel]:
		if is_instance_valid(panel) and panel.is_visible_in_tree() and panel.get_global_rect().has_point(point):return true
	return false


func start_gather(continuous:bool)->void:
	if village.dialog_open or journal_panel.visible or attribute_panel.visible or inventory_panel.visible or village.player.dead:return
	if village.gathering.get("active","")!="" or village.player.gathering_requested:
		village.player.cancel_gather()
		return
	var id:String=village.nearest_resource()
	if id=="":
		notify_hud("Aproxime-se de um ponto de coleta.")
		return
	var r:Dictionary=village.resource_states[id]
	if int(r["charges"])<=0 or r.get("reserved",false):
		notify_hud("Recurso esgotado ou ocupado.")
		return
	village.player.start_gather(id,continuous)

func update_gather_hud()->void:
	if gather_label==null:return
	var data:Dictionary=village.gathering
	if data.is_empty():return
	var active:String=data.get("active","")
	var id:String=active if active!="" else village.nearest_resource()
	var show:bool=id!="" and not village.dialog_open and village.map_id!="bravamar" and not village.player.dead
	gather_label.visible=show
	gather_row.visible=show
	gather_bar.visible=show and active!=""
	if show and village.resource_states.has(id):
		var r:Dictionary=village.resource_states[id]
		gather_label.text="%s · %d/%d • Coletor Nv. %d (%d/%d XP)" %[r["name"],r["charges"],r["capacity"],data["level"],data["xp"],data["xp_next"]]
		if active!="":
			gather_label.text+=" · %.1fs"%(float(data["remaining_ms"])/1000.0)
			var duration:float=float(r["interval_ms"])/(1.1 if village.inventory.get("equipment",{}).get("pickaxe","")=="tool_iron_pickaxe" and r["tool"]=="pickaxe" else 1.0)
			gather_bar.max_value=duration
			gather_bar.value=duration-float(data["remaining_ms"])
		elif int(r["charges"])==0:gather_label.text+=" · volta em %ds"%ceili(float(r["remaining_ms"])/1000)
		elif r.get("reserved",false):gather_label.text+=" · ocupado"
		elif int(r["tier"])>=2:gather_label.text+=" · T2 (Coletor 10)"
		gather_button.text="G · Parar" if active!="" else "G · Coletar"
		gather_button.disabled=active=="" and (int(r["charges"])==0 or r.get("reserved",false))
		single_button.visible=active==""
		single_button.disabled=gather_button.disabled
	if int(data.get("event",0))!=last_gather_event:
		var gathered:String=data.get("item","")
		if village.player.work_event!=int(data.get("event",0)):
			world_audio.play_effect("wood" if gathered=="pine_log" else "herb" if gathered in ["dew_herb","wild_mushroom"] else "stone")
		var item:Dictionary=item_catalog.get(data["item"],{})
		notify_hud("+%d %s · +%d XP Coletor"%[data["quantity"],item.get("name",data["item"]),data["reward_xp"]],3000)
	elif last_gather_active!="" and active=="" and data.get("notice","")!="":
		notify_hud(data["notice"])
	last_gather_event=data.get("event",0)
	last_gather_active=active


func reset_event_baseline(data:Dictionary)->void:
	var cv:Dictionary=data.get("combat",{})
	last_kill=int(cv.get("kill_event",0))
	last_hurt=int(cv.get("hurt_event",0))
	last_heal=int(cv.get("heal_event",0))
	last_gather_event=int(data.get("gather",{}).get("event",0))
	last_refine_event=int(data.get("refine",{}).get("event",0))
	last_refine_active=""
	last_attack=int(cv.get("attack_event",0))
	last_level=int(cv.get("level",1))
	last_dead=bool(cv.get("dead",false))
	bars_initialized=false
	pulse_strength=0.0


func build_polish(style:StyleBoxFlat)->void:
	damage_pulse=ColorRect.new()
	damage_pulse.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://world/damage_edge.gdshader")
	mat.set_shader_parameter("strength",0.0)
	damage_pulse.material=mat
	add_child(damage_pulse)
	move_child(damage_pulse,1)
	damage_pulse.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	region_banner=app.label("",22,Color("#f4d9a0"))
	region_banner.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	region_banner.add_theme_color_override("font_outline_color",Color("#1a241e"))
	region_banner.add_theme_constant_override("outline_size",5)
	add_child(region_banner)
	region_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	region_banner.offset_left=-240
	region_banner.offset_right=240
	region_banner.offset_top=16
	region_banner.mouse_filter=Control.MOUSE_FILTER_IGNORE
	region_banner.hide()
	activity_panel=hud_panel(style,Control.PRESET_BOTTOM_LEFT)
	activity_panel.offset_left=12
	activity_panel.offset_bottom=-48
	activity_panel.grow_vertical=Control.GROW_DIRECTION_BEGIN
	var box:=VBoxContainer.new()
	activity_panel.add_child(box)
	box.add_child(app.label("ATIVIDADE LOCAL · F8",12,Color("#ead2a3")))
	activity_text=RichTextLabel.new()
	activity_text.custom_minimum_size=Vector2(275,112)
	activity_text.scroll_following=true
	activity_text.add_theme_font_size_override("normal_font_size",11)
	activity_text.bbcode_enabled=false
	box.add_child(activity_text)
	activity_panel.hide()
	activity_toggle=hud_button("F8 · Atividade","Histórico local (não é chat multiplayer)")
	add_child(activity_toggle)
	activity_toggle.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	activity_toggle.offset_left=12
	activity_toggle.offset_top=-38
	activity_toggle.offset_bottom=-12
	activity_toggle.pressed.connect(toggle_activity)

func toggle_activity()->void:
	if is_instance_valid(activity_panel):activity_panel.visible=not activity_panel.visible

func record_activity(message:String)->void:
	if message.is_empty():return
	activity.append(message)
	if activity.size()>16:activity.pop_front()
	if is_instance_valid(activity_text):activity_text.text="
".join(activity)

func show_region_banner()->void:
	if not is_instance_valid(region_banner):return
	region_banner.text={"bravamar":"Bravamar","bosque":"Bosque do Orvalho","ferrugem":"Desfiladeiro Ferrugem","recanto":"Recanto do Cobre","prado":"Prado das Cercas"}.get(village.map_id,region_title.text.split(" · ")[0])
	region_banner_until=Time.get_ticks_msec()+2400
	region_banner.show()
	record_activity("Chegou a "+region_banner.text+".")

func configure_audio()->void:
	if not is_instance_valid(world_audio):return
	world_audio.configure(float(app.config.get_value("menu","volume",.45)),float(app.config.get_value("audio","music",.55)),float(app.config.get_value("audio","effects",.65)),float(app.config.get_value("audio","ambient",.45)))
	if is_instance_valid(village.surf):
		village.surf.volume=world_audio.master_gain*world_audio.ambient_gain

func set_audio_option(key:String,value:float)->void:
	if key=="master":app.set_volume(value)
	else:
		app.config.set_value("audio",key,value)
		app.config.save("user://settings.cfg")
	configure_audio()


func refresh_craft()->void:
	var ref:Dictionary=village.refining
	var active:String=ref.get("active","")
	var event:int=int(ref.get("event",0))
	if event!=last_refine_event:
		var name_:String=item_catalog.get(ref.get("item",""),{}).get("name",ref.get("item",""))
		var msg:="+%d %s · +%d XP Coletor"%[ref.get("quantity",0),name_,ref.get("xp",0)]
		show_item_feedback(msg)
		world_audio.play_effect("wood" if ref.get("item","") in ["pine_plank","charcoal"] else "stone")
	elif last_refine_active!="" and active=="" and ref.get("notice","")!="":
		show_item_feedback(ref["notice"])
	last_refine_event=event
	last_refine_active=active
	if not dialog_panel.visible:return
	refine_bar.visible=active!=""
	for recipe in recipes:
		var id:String=recipe["id"]
		if not craft_buttons.has(id):continue
		var button:Button=craft_buttons[id]
		if not is_instance_valid(button):continue
		var profession:String=recipe["profession"]
		var pr:Dictionary=village.careers.get(profession,{"level":1,"xp":0})
		var ok:bool=int(pr["level"])>=int(recipe["level"]) and village.craft_cd_ms<=0 and active==""
		var parts:=PackedStringArray()
		for ingredient in recipe["inputs"]:
			var item:String=ingredient["item_id"]
			var qty:int=item_quantity(item)
			var required:int=int(ingredient["quantity"])
			parts.append("%s %d/%d"%[item_catalog[item]["name"],qty,required])
			ok=ok and qty>=required
		var label:="Preparador" if profession=="preparer" else "Coletor"
		var xp:int=int(recipe["xp"])
		if profession=="collector":xp=roundi(xp*maxf(.1,1-.22*maxi(0,1+int(pr["level"])/10-int(recipe["tier"]))))
		var focus:=String(quest.get("progress",{}).get("economy_focus",""))
		if (focus=="bread" and id=="travel_bread") or (focus=="infusion" and id=="honey_infusion"):
			xp+=int(float(xp)*0.1)
		if int(pr["level"])>=50:xp=0
		var output_name:String=item_catalog[recipe["output"]["item_id"]]["name"]
		button.text="%d× %s · +%d XP %s"%[recipe["output"]["quantity"],output_name,xp,label]
		if active==id:
			button.text+=" · %.1fs restantes"%(float(ref.get("remaining_ms",0))/1000.0)
			refine_bar.max_value=maxi(1,int(recipe["duration_ms"]))
			refine_bar.value=maxf(0,refine_bar.max_value-float(ref.get("remaining_ms",0)))
		elif int(recipe.get("duration_ms",0))>0:button.text+=" · %ds"%int(recipe["duration_ms"]/1000)
		elif village.craft_cd_ms>0:button.text+=" · %.1fs"% (village.craft_cd_ms/1000.0)
		button.text+="\n"+", ".join(parts)+" · Nv. "+str(recipe["level"])
		button.tooltip_text="%s Nv. %d · %d XP · %s"%[label,int(pr["level"]),int(pr["xp"]),item_catalog[recipe["output"]["item_id"]]["description"]]
		button.disabled=not ok
	if is_instance_valid(refine_cancel):refine_cancel.visible=active!=""
	if active!="":
		dialog_notice.text="Refinando… %.1fs · permaneça na estação."%(float(ref.get("remaining_ms",0))/1000.0)


func build_residence_ui(style:StyleBoxFlat)->void:
	residence_panel=hud_panel(style,Control.PRESET_CENTER)
	residence_panel.custom_minimum_size=Vector2(510,430)
	residence_panel.offset_left=-255
	residence_panel.offset_right=255
	residence_panel.offset_top=-215
	residence_panel.offset_bottom=215
	residence_panel.hide()
	var box:=VBoxContainer.new()
	box.add_theme_constant_override("separation",8)
	residence_panel.add_child(box)
	box.add_child(app.label("REGISTRO DE TERRAS · BRAVAMAR",19,Color("#ead2a3")))
	residence_overview=app.label("Carregando…",13)
	residence_overview.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	box.add_child(residence_overview)
	residence_notice=app.label("",12,Color("#f2dfa0"))
	residence_notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	box.add_child(residence_notice)
	var scroll:=ScrollContainer.new()
	scroll.custom_minimum_size.y=220
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	residence_body=VBoxContainer.new()
	residence_body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(residence_body)
	residence_name=LineEdit.new()
	residence_name.placeholder_text="Nome exato do personagem"
	residence_name.max_length=20
	box.add_child(residence_name)
	var row:=HBoxContainer.new()
	box.add_child(row)
	var request:=hud_button("Solicitar visita","Solicitar autorização ao dono")
	request.pressed.connect(func():residence_action("request",residence_name.text.strip_edges()))
	row.add_child(request)
	var invite:=hud_button("Convidar","Autorizar visitante no seu terreno")
	invite.pressed.connect(func():residence_action("invite",residence_name.text.strip_edges()))
	row.add_child(invite)
	var refresh:=hud_button("Atualizar","Consultar solicitações e permissões")
	refresh.pressed.connect(func():residence_action("inspect"))
	row.add_child(refresh)
	var close:=hud_button("Fechar · Esc","Voltar ao jogo")
	close.pressed.connect(close_residence)
	row.add_child(close)

func open_residence()->void:
	if residence_panel==null or residence_panel.visible or village.player.dead or not village.player.online:return
	if village.dialog_open or inventory_panel.visible or journal_panel.visible or attribute_panel.visible:return
	village.release_mouse()
	settings_panel.hide()
	village.player.cancel_auto_attack()
	village.player.cancel_gather()
	village.dialog_open=true
	village.player.interaction_locked=true
	residence_panel.show()
	residence_notice.text="Consultando registro…"
	residence_action("inspect")

func close_residence()->void:
	if residence_panel==null or not residence_panel.visible:return
	residence_panel.hide()
	village.dialog_open=false
	village.player.interaction_locked=false
	residence_name.release_focus()

func residence_action(op:String,who:String="")->void:
	if residence_pending or not village.player.online:return
	if op in ["request","invite","approve","deny","revoke"] and who.is_empty():
		residence_notice.text="Informe o nome do personagem."
		return
	residence_pending=true
	residence_op=op
	residence_notice.text="Aguardando servidor…"
	village.player.action("/v1/world/residence",{"op":op,"name":who})

func add_residence_row(label:String,op:String,who:String="",other:String="")->void:
	var row:=HBoxContainer.new()
	residence_body.add_child(row)
	var name_label:Label=app.label(label,13)
	name_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	var titles:Dictionary={"buy":"Comprar · 10.000 G","enter":"Entrar","exit":"Sair para Bravamar","approve":"Autorizar","deny":"Recusar","revoke":"Revogar"}
	var button:=hud_button(titles.get(op,op),label)
	button.pressed.connect(func():residence_action(op,who))
	row.add_child(button)
	if other!="":
		var second:=hud_button(titles.get(other,other),label)
		second.pressed.connect(func():residence_action(other,who))
		row.add_child(second)

func render_residence()->void:
	for child in residence_body.get_children():
		residence_body.remove_child(child)
		child.queue_free()
	var owned:bool=residence_view.get("owned",false)
	var eligible:bool=residence_view.get("eligible",false)
	var gold:=int(residence_view.get("gold",0))
	residence_overview.text="Escritura única · 10.000 gold  |  Bolsa: %d G
%s"%[gold,"Seu terreno de 32 × 32 m está registrado." if owned else "Complete a chegada com Maia e procure Sela." if not eligible else "Elegível. A aquisição é feita com Sela, na vila."]
	if village.instance_id!="":
		add_residence_row("Terreno privado atual","exit")
	elif not owned:
		add_residence_row("Terreno vazio · propriedade permanente","buy")
		var buy_button:Button=residence_body.get_child(0).get_child(1)
		buy_button.disabled=not eligible or gold<10000 or village.nearest_npc()!="sela"
	for owner in residence_view.get("access",[]):
		if village.instance_id!="":continue
		add_residence_row("Terreno de "+str(owner["name"]),"enter",owner["name"])
		var entry:Button=residence_body.get_child(-1).get_child(1)
		entry.disabled=village.nearest_npc()!="sela"
	if owned:
		residence_body.add_child(app.label("Solicitações de visita",14,Color("#ead2a3")))
		if residence_view.get("requests",[]).is_empty():residence_body.add_child(app.label("Nenhuma solicitação pendente.",12))
		for guest in residence_view.get("requests",[]):add_residence_row(guest["name"],"approve",guest["name"],"deny")
		residence_body.add_child(app.label("Visitantes autorizados",14,Color("#ead2a3")))
		if residence_view.get("guests",[]).is_empty():residence_body.add_child(app.label("Nenhum convidado autorizado.",12))
		for guest in residence_view.get("guests",[]):add_residence_row(guest["name"],"revoke",guest["name"])

func on_residence_response(data:Dictionary,success:bool)->void:
	residence_pending=false
	residence_view=data.get("residence",residence_view)
	if not residence_panel.visible:return
	render_residence()
	if not success:
		var messages:Dictionary={"residence_sela":"Procure Sela em Bravamar.","residence_purchase":"Escritura indisponível: confira missão, saldo e propriedade.","residence_access":"Visita não autorizada.","residence_permission":"Permissão indisponível: confira nome, escritura e solicitações."}
		residence_notice.text=messages.get(data.get("error",""),"Não foi possível concluir.")
		return
	if residence_op in ["enter","exit"]:
		close_residence()
		notify_hud("Bem-vindo ao terreno privado." if residence_op=="enter" else "De volta a Bravamar.")
	else:
		residence_notice.text="Registro atualizado." if residence_op=="inspect" else "Escritura registrada com sucesso!" if residence_op=="buy" else "Permissões atualizadas."



func build_construction_ui(style:StyleBoxFlat)->void:
	build_panel=hud_panel(style,Control.PRESET_CENTER_LEFT)
	build_panel.offset_left=12
	build_panel.offset_right=330
	build_panel.offset_top=-200
	build_panel.offset_bottom=200
	var box:=VBoxContainer.new()
	build_panel.add_child(box)
	box.add_child(app.label("CONSTRUTOR · TERRENO",17,Color("#ead2a3")))
	build_recipe=OptionButton.new()
	for id in village.building_catalog:
		var r:Dictionary=village.building_catalog[id]
		build_ids.append(id)
		build_recipe.add_item("%s · T%d / Nv.%d"%[r["name"],r["tier"],r["level"]])
	box.add_child(build_recipe)
	build_recipe.item_selected.connect(func(_i):clear_build_selection();refresh_construction(true))
	build_info=app.label("",12)
	build_info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	box.add_child(build_info)
	box.add_child(app.label("Clique no chão para colocar · clique na peça para editar.",11))
	var coords:=HBoxContainer.new()
	box.add_child(coords)
	for axis in ["X","Z"]:
		coords.add_child(app.label(axis,12))
		var spin:=SpinBox.new()
		spin.min_value=-15
		spin.max_value=15
		spin.step=1
		spin.value=-5 if axis=="X" else 6
		coords.add_child(spin)
		spin.value_changed.connect(func(_v):refresh_construction(true))
		if axis=="X":build_x=spin
		else:build_z=spin
	build_rotate=hud_button("R · Girar 0°","Rotação de 90 graus")
	build_rotate.pressed.connect(rotate_construction)
	box.add_child(build_rotate)
	build_confirm=hud_button("Confirmar construção","Consumir materiais e colocar")
	build_confirm.pressed.connect(place_construction)
	box.add_child(build_confirm)
	build_notice=app.label("",12,Color("#f2dfa0"))
	build_notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	box.add_child(build_notice)
	box.add_child(app.label("Desmontar: metade dos insumos (criativo: zero)",11))
	build_existing=OptionButton.new()
	box.add_child(build_existing)
	build_existing.item_selected.connect(func(i):select_building(build_existing.get_item_id(i)))
	build_selection_label=app.label("Nenhuma estrutura selecionada",12,Color("#ead2a3"))
	build_selection_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	box.add_child(build_selection_label)
	var edit_row:=HBoxContainer.new()
	box.add_child(edit_row)
	build_move=hud_button("M · Mover / girar","Editar a estrutura selecionada sem custo")
	build_move.pressed.connect(begin_build_edit)
	edit_row.add_child(build_move)
	build_new=hud_button("Nova peça","Cancelar seleção e retornar à colocação")
	build_new.pressed.connect(clear_build_selection)
	edit_row.add_child(build_new)
	build_remove=hud_button("Del · Desmontar selecionada","Recuperar metade dos insumos, sem XP")
	build_remove.pressed.connect(dismantle_construction)
	build_delete_dialog=ConfirmationDialog.new()
	build_delete_dialog.title="Desmontar estrutura"
	build_delete_dialog.ok_button_text="Desmontar"
	build_delete_dialog.cancel_button_text="Cancelar"
	build_delete_dialog.confirmed.connect(confirm_dismantle)
	add_child(build_delete_dialog)
	box.add_child(build_remove)
	var close:=hud_button("Fechar · Esc","Voltar ao jogo")
	close.pressed.connect(close_construction)
	box.add_child(close)
	build_panel.hide()

func open_construction()->void:
	if village.instance_id=="" or village.instance_id!=village.selected.get("id") or village.player.dead or not village.player.online:
		notify_hud("Construção disponível apenas no seu terreno.")
		return
	if village.dialog_open or inventory_panel.visible or journal_panel.visible or attribute_panel.visible:return
	settings_panel.hide()
	village.release_mouse()
	village.player.cancel_auto_attack()
	village.player.cancel_gather()
	village.dialog_open=true
	village.build_mode=true
	village.player.interaction_locked=false
	build_panel.show()
	build_notice.text="WASD: mover · botão direito: câmera · clique: posição. Verde: livre; vermelho: inválido."
	build_signature=""
	build_list_signature=""
	clear_build_selection()
	refresh_construction(true)

func close_construction()->void:
	if not is_instance_valid(build_panel) or not build_panel.visible:return
	build_panel.hide()
	build_selected_id=0
	build_editing=false
	village.show_building_selection(0)
	village.build_mode=false
	village.clear_build_preview()
	village.dialog_open=false
	village.player.interaction_locked=false

func current_building()->Dictionary:
	return {"recipe":build_ids[build_recipe.selected],"x":int(build_x.value),"z":int(build_z.value),"rotation":build_rotation,"id":build_selected_id if build_editing else 0}

func rotate_construction()->void:
	if build_pending:return
	if build_selected_id>0 and not build_editing:begin_build_edit()
	build_rotation=(build_rotation+90)%360
	build_rotate.text="R · Girar %d°"%build_rotation
	refresh_construction(true)

func refresh_construction(force:bool)->void:
	if not is_instance_valid(build_panel) or not build_panel.visible or build_ids.is_empty() or build_x==null or build_z==null:return
	var b:=current_building()
	var r:Dictionary=village.building_catalog[b["recipe"]]
	var career:Dictionary=village.careers.get("builder",{"level":1,"xp":0})
	var valid:bool=village.valid_build_preview(b) and (build_editing or village.buildings.size()<64)
	var enough:=int(career["level"])>=int(r["level"])
	var ingredients:=PackedStringArray()
	for ingredient in r["inputs"]:
		var id:String=ingredient["item_id"]
		var have:=item_quantity(id)
		var cost:=int(ingredient["quantity"])
		enough=enough and have>=cost
		ingredients.append("%s %d/%d"%[item_catalog[id]["name"],have,cost])
	build_info.text="Construtor Nv.%d · XP %d · +%d XP
%d×%d m · %d/64 estruturas
%s"%[career["level"],career["xp"],r["xp"],r["width"],r["depth"],village.buildings.size(),", ".join(ingredients)]
	if village.player.creative:
		build_info.text="CRIATIVO · sem materiais, nível ou XP\n"+build_info.text
		enough=true
	if build_editing:
		build_info.text="EDITANDO · sem custo ou XP\n"+str(r["name"])
		enough=true
	build_confirm.text="Aplicar alteração" if build_editing else "Confirmar construção"
	build_confirm.disabled=not enough or not valid or build_pending or not village.player.online or (build_selected_id>0 and not build_editing)
	build_rotate.disabled=build_pending
	build_move.disabled=build_selected_id==0 or build_pending or build_editing
	build_new.disabled=build_pending
	build_recipe.disabled=build_editing or build_pending
	build_selection_label.text="Selecionada: "+str(village.building_catalog[village.building_by_id(build_selected_id)["recipe"]]["name"])+" #"+str(build_selected_id) if build_selected_id>0 and not village.building_by_id(build_selected_id).is_empty() else "Clique numa estrutura para selecionar."

	var signature:=JSON.stringify([b,village.buildings,valid,build_selected_id,build_editing])
	if force or signature!=build_signature:
		build_signature=signature
		if build_selected_id>0 and not build_editing:village.clear_build_preview()
		else:village.show_build_preview(b)
	var list_signature:=JSON.stringify(village.buildings)
	if list_signature!=build_list_signature:
		build_list_signature=list_signature
		build_existing.clear()
		build_existing.add_item("Selecionar estrutura…",0)
		for existing in village.buildings:
			var name_:String=village.building_catalog[existing["recipe"]]["name"]
			if existing.get("creative",false):name_+=" · criativo"
			build_existing.add_item("%s · (%d,%d)"%[name_,existing["x"],existing["z"]],int(existing["id"]))
		sync_build_selection()

	build_remove.disabled=build_selected_id==0 or build_pending or not village.player.online

func place_construction()->void:
	if build_pending or build_confirm.disabled:return
	build_pending=true
	build_notice.text="Construindo…"
	village.player.action("/v1/world/building",{"op":"edit" if build_editing else "place","building":current_building()})
	refresh_construction(false)

func sync_build_selection()->void:
	if build_existing.item_count==0:return
	for i in range(build_existing.item_count):
		if build_existing.get_item_id(i)==build_selected_id:
			build_existing.select(i)
			return
	build_existing.select(0)

func select_building(id:int)->void:
	if build_pending:return
	if id<=0 or village.building_by_id(id).is_empty():
		clear_build_selection()
		return
	build_selected_id=id
	build_editing=false
	village.show_building_selection(id)
	sync_build_selection()
	build_notice.text="Estrutura selecionada. Escolha Mover / girar ou Desmontar."
	refresh_construction(true)

func clear_build_selection()->void:
	if build_pending:return
	build_selected_id=0
	build_editing=false
	village.show_building_selection(0)
	sync_build_selection()
	refresh_construction(true)

func begin_build_edit()->void:
	if build_pending or build_selected_id==0:return
	var old:Dictionary=village.building_by_id(build_selected_id)
	if old.is_empty():return
	build_editing=true
	build_recipe.select(build_ids.find(old["recipe"]))
	build_rotation=int(old["rotation"])
	build_rotate.text="R · Girar %d°"%build_rotation
	build_x.set_value_no_signal(float(old["x"]))
	build_z.set_value_no_signal(float(old["z"]))
	build_notice.text="Clique no novo local e gire se desejar. Aplicar confirma; Esc cancela."
	refresh_construction(true)

func dismantle_construction()->void:
	if build_pending or build_selected_id==0:return
	var old:Dictionary=village.building_by_id(build_selected_id)
	if old.is_empty():return
	if not village.farm_slot(build_selected_id).is_empty():
		build_notice.text="Instalação ocupada; limpe pelo painel Fazenda (K) antes de desmontar."
		return
	build_delete_id=build_selected_id
	build_delete_dialog.dialog_text="Desmontar "+str(village.building_catalog[old["recipe"]]["name"])+" #"+str(build_delete_id)+"?"
	build_delete_dialog.popup_centered()

func confirm_dismantle()->void:
	if build_pending or build_delete_id==0 or village.building_by_id(build_delete_id).is_empty():return
	build_pending=true
	build_notice.text="Desmontando…"
	village.player.action("/v1/world/building",{"op":"dismantle","building":{"id":build_delete_id}})
	build_delete_id=0
	refresh_construction(false)

func on_building_response(success:bool)->void:
	build_pending=false
	if not build_panel.visible:return
	if success and build_selected_id>0:
		if village.building_by_id(build_selected_id).is_empty():clear_build_selection()
		else:select_building(build_selected_id)
	build_notice.text="Terreno atualizado." if success else "Não foi possível: confira os requisitos ou escolha outro local."
	refresh_construction(true)


# TEMP: local residential development commands. Remove with dev route after residential testing.
func build_command_ui(style:StyleBoxFlat)->void:
	command_panel=hud_panel(style,Control.PRESET_CENTER_BOTTOM)
	command_panel.offset_left=-230
	command_panel.offset_right=230
	command_panel.offset_bottom=-65
	command_panel.grow_vertical=Control.GROW_DIRECTION_BEGIN
	var box:=VBoxContainer.new()
	command_panel.add_child(box)
	box.add_child(app.label("CHAT LOCAL · COMANDOS DE TESTE",13,Color("#ead2a3")))
	command_input=LineEdit.new()
	command_input.placeholder_text="/residence, /creative ou /barco"
	command_input.custom_minimum_size.x=440
	box.add_child(command_input)
	command_input.text_submitted.connect(submit_command)
	command_panel.hide()
	if OS.get_environment("CW_E04_TOOLS")=="1":
		command_input.placeholder_text="/tools · /residence · /creative · /barco"
		weather_tools=WeatherTools.new()
		add_child(weather_tools)
		weather_tools.setup(village.day_cycle,village.outdoor_wind,RPGUI.panel(style))
		weather_tools.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
		weather_tools.offset_right=-18
		weather_tools.offset_left=-350
		weather_tools.offset_top=-135
		weather_tools.grow_vertical=Control.GROW_DIRECTION_END
		weather_tools.close_requested.connect(close_weather_tools)

func close_weather_tools()->void:
	weather_tools.hide()
	village.dialog_open=false
	village.player.interaction_locked=false

func open_command(with_slash:bool=false)->void:
	if not village.player.online or village.player.dead:return
	village.release_mouse()
	village.player.cancel_auto_attack()
	village.player.cancel_gather()
	village.dialog_open=true
	village.player.interaction_locked=true
	command_panel.show()
	command_input.text="/" if with_slash else ""
	command_input.grab_focus()
	command_input.caret_column=command_input.text.length()

func close_command()->void:
	command_input.release_focus()
	command_panel.hide()
	village.dialog_open=false
	village.player.interaction_locked=false

func submit_command(value:String)->void:
	close_command()
	match value.strip_edges().to_lower():
		"/tools":
			if not is_instance_valid(weather_tools):
				notify_hud("Ferramentas disponíveis na prévia local da E04.")
				return
			village.dialog_open=true
			village.player.interaction_locked=true
			weather_tools.refresh_status()
			weather_tools.show()
		"/residence":
			village.player.action("/v1/world/dev/residence",{})
		"/creative":
			village.player.action("/v1/world/dev/creative",{})
		"/barco":
			village.player.action(village.player.DEV_BOAT_PATH,{})
		_:
			notify_hud("Comando desconhecido. Use /residence, /creative ou /barco.")


func farm_kind(b:Dictionary)->String:
	if b.get("recipe","")=="crop_bed":return "crop"
	if b.get("recipe","") in ["pig_pen","animal_shelter"]:return "animal"
	return ""

func build_farm_ui(style:StyleBoxFlat)->void:
	farm_panel=hud_panel(style,Control.PRESET_CENTER_LEFT)
	farm_panel.offset_left=12
	farm_panel.offset_right=330
	farm_panel.offset_top=-200
	farm_panel.offset_bottom=200
	var box:=VBoxContainer.new()
	farm_panel.add_child(box)
	box.add_child(app.label("FAZENDEIRO · MANEJO",17,Color("#ead2a3")))
	box.add_child(app.label("Escolha o canteiro ou curral no terreno.",12))
	farm_picker=OptionButton.new()
	box.add_child(farm_picker)
	farm_picker.item_selected.connect(func(i):select_farm(farm_picker.get_item_id(i)))
	farm_info=app.label("",13)
	farm_info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	box.add_child(farm_info)
	for op in ["wheat","pumpkin","water","fertilize","harvest","adopt","feed","collect","clear"]:
		var titles:Dictionary={"wheat":"Plantar trigo · 1 semente","pumpkin":"Plantar abóbora · Nv.10","water":"Irrigar · 1 água","fertilize":"Adubar · 1 adubo","harvest":"Colher","adopt":"Adotar leitão · 1 leitão","feed":"Alimentar · 2 trigo","collect":"Recolher produção","clear":"Limpar canteiro / liberar animal"}
		var button:=hud_button(titles[op],titles[op])
		box.add_child(button)
		farm_buttons[op]=button
		button.pressed.connect(func():farm_action(op))
	farm_clear_dialog=ConfirmationDialog.new()
	farm_clear_dialog.title="Limpar instalação"
	farm_clear_dialog.dialog_text="Remover a cultura ou liberar o animal? Não há reembolso."
	farm_clear_dialog.ok_button_text="Confirmar"
	farm_clear_dialog.cancel_button_text="Cancelar"
	farm_clear_dialog.confirmed.connect(confirm_farm_clear)
	add_child(farm_clear_dialog)
	farm_notice=app.label("",12,Color("#f2dfa0"))
	farm_notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	box.add_child(farm_notice)
	var close:=hud_button("Fechar · Esc","Voltar ao jogo")
	close.pressed.connect(close_farm)
	box.add_child(close)
	farm_panel.hide()

func open_farm()->void:
	if village.instance_id=="" or village.instance_id!=village.selected.get("id") or not village.player.online or village.player.dead:
		notify_hud("Manejo disponível no próprio terreno.")
		return
	if village.dialog_open or inventory_panel.visible or journal_panel.visible or attribute_panel.visible:return
	settings_panel.hide()
	village.release_mouse()
	village.player.cancel_auto_attack()
	village.player.cancel_gather()
	village.dialog_open=true
	village.build_mode=true
	village.player.interaction_locked=false
	farm_panel.show()
	farm_signature=""
	farm_notice.text="Sementes e leitões: Nara · água: Nilo."
	refresh_farm()

func close_farm()->void:
	if not is_instance_valid(farm_panel) or not farm_panel.visible:return
	farm_panel.hide()
	village.show_building_selection(0)
	village.build_mode=false
	village.dialog_open=false

func select_farm(id:int)->void:
	if farm_pending:return
	farm_selected=id
	village.show_building_selection(id)
	for i in range(farm_picker.item_count):
		if farm_picker.get_item_id(i)==id:farm_picker.select(i);break
	refresh_farm()

func refresh_farm()->void:
	if not is_instance_valid(farm_panel) or not farm_panel.visible:return
	var signature:=JSON.stringify(village.buildings)
	if signature!=farm_signature:
		farm_signature=signature
		farm_picker.clear()
		farm_picker.add_item("Escolher instalação…",0)
		for b in village.buildings:
			if farm_kind(b)!="":
				farm_picker.add_item("%s · #%d"%[village.building_catalog[b["recipe"]]["name"],b["id"]],int(b["id"]))
		if farm_kind(village.building_by_id(farm_selected))=="":farm_selected=0
		for i in range(farm_picker.item_count):
			if farm_picker.get_item_id(i)==farm_selected:farm_picker.select(i);break
	var b:Dictionary=village.building_by_id(farm_selected)
	var kind:=farm_kind(b)
	var slot:Dictionary=village.farm_slot(farm_selected)
	var status_:String=slot.get("status","")
	var remaining:=int(ceil(float(slot.get("remaining_ms",0))/1000))
	var career:Dictionary=village.careers.get("farmer",{"level":1,"xp":0})
	var free:bool=village.player.creative
	var test_piece:bool=b.get("creative",false) or slot.get("creative",false)
	var ready:bool=not farm_pending and village.player.online and (free or not test_piece)
	farm_info.text="Fazendeiro Nv.%d · XP %d\n%s"%[career["level"],career["xp"],"CRIATIVO · ciclos 5s, sem produção real" if free else "Modo normal"]
	if kind=="":farm_info.text+="\nConstrua um canteiro ou curral (V)."
	elif slot.is_empty():farm_info.text+="\nInstalação vazia."
	else:
		var names:Dictionary={"wheat":"Trigo","pumpkin":"Abóbora","pig":"Porco"}
		var stages:Dictionary={"planted":"Aguardando água","growing":"Em crescimento","hungry":"Aguardando alimento","fed":"Produzindo"}
		farm_info.text+="\n%s · %s"%[names.get(slot["product"],slot["product"]),"Pronto" if int(slot.get("stage",0))==3 else stages.get(status_,status_)]
		if status_ in ["growing","fed"]:farm_info.text+=" · %ds"%remaining
	if test_piece and not free:farm_info.text+="\nInstalação de teste: ative /creative."
	for key in farm_buttons:farm_buttons[key].hide()
	var available:Dictionary={}
	if kind=="crop":
		if slot.is_empty():
			available["wheat"]=free or item_quantity("wheat_seed")>=1
			available["pumpkin"]=free or (int(career["level"])>=10 and item_quantity("pumpkin_seed")>=1)
		elif status_=="planted":available["water"]=free or item_quantity("water")>=1
		elif status_=="growing":
			available["harvest"]=remaining==0
			if not slot.get("fertilized",false) and remaining>0:available["fertilize"]=free or item_quantity("manure")>=1
	elif kind=="animal":
		if slot.is_empty():available["adopt"]=free or item_quantity("piglet")>=1
		elif status_=="hungry":available["feed"]=free or item_quantity("wheat")>=2
		elif status_=="fed":available["collect"]=remaining==0
	for key in available:
		farm_buttons[key].show()
		farm_buttons[key].disabled=not ready or not available[key]
	if not slot.is_empty():
		farm_buttons["clear"].show()
		farm_buttons["clear"].disabled=farm_pending

func farm_action(op:String)->void:
	if farm_pending or farm_selected<=0:return
	if farm_buttons.has(op) and farm_buttons[op].disabled:return
	if op=="clear":
		farm_clear_id=farm_selected
		farm_clear_dialog.popup_centered()
		return
	var product:=""
	if op in ["wheat","pumpkin"]:
		product=op
		op="plant"
	elif op=="adopt":product="pig"
	farm_pending=true
	farm_notice.text="Atualizando…"
	village.player.action("/v1/world/farm",{"op":op,"product":product,"building_id":farm_selected})
	refresh_farm()

func on_farm_response(success:bool)->void:
	farm_pending=false
	if not farm_panel.visible:return
	farm_notice.text="Manejo atualizado." if success else "Ação indisponível: confira insumos, ciclo e instalação."
	refresh_farm()


func confirm_farm_clear()->void:
	if farm_pending or farm_clear_id<=0 or village.farm_slot(farm_clear_id).is_empty():return
	farm_pending=true
	village.player.action("/v1/world/farm",{"op":"clear","product":"","building_id":farm_clear_id})
	farm_clear_id=0
	refresh_farm()


func refresh_buffs(data:Dictionary)->void:
	if not is_instance_valid(buff_label):return
	var texts:=PackedStringArray()
	var tips:=PackedStringArray()
	for buff in data.get("buffs",[]):
		var id:String=buff["item"]
		var seconds:=ceili(float(buff["remaining_ms"])/1000.0)
		var tag:Dictionary={"fish_broth":"ATQ +7%","wheat_stew":"ATQ +10%","pumpkin_stew":"ATQ +18%","herbal_tea":"EN +25%","honey_tonic":"EN +50%","travel_bread":"ATQ +7%","honey_infusion":"EN +35%"}
		texts.append("%s %ds"%[tag.get(id,id),seconds])
		tips.append(str(item_catalog.get(id,{}).get("name",id))+" · "+str(seconds)+"s")
	buff_label.text=" · ".join(texts)
	buff_label.tooltip_text="\n".join(tips)
	buff_label.visible=not texts.is_empty()


func build_market_ui(style:StyleBoxFlat)->void:
	market_panel=hud_panel(style,Control.PRESET_CENTER)
	market_panel.set_anchor(SIDE_LEFT,0)
	market_panel.set_anchor(SIDE_RIGHT,.5)
	market_panel.offset_left=12
	market_panel.offset_right=-6
	market_panel.offset_top=-270
	market_panel.offset_bottom=270
	var box:=VBoxContainer.new()
	market_panel.add_child(box)
	box.add_child(RPGUI.title("MERCADO DE BRAVAMAR · OREN",16))
	market_balance=app.label("",13)
	box.add_child(market_balance)
	market_tabs=TabBar.new()
	for title in ["COMPRAR","VENDER","MINHAS ORDENS","CUSTÓDIA"]:market_tabs.add_tab(title)
	box.add_child(market_tabs)
	market_tabs.tab_changed.connect(change_market_tab)
	var filters:=HBoxContainer.new()
	box.add_child(filters)
	market_search=LineEdit.new()
	market_search.placeholder_text="Buscar item…"
	market_search.custom_minimum_size.x=105
	market_search.text_changed.connect(func(_v):rebuild_market_catalog();render_market_orders();refresh_market_controls())
	filters.add_child(market_search)
	market_catalog=OptionButton.new()
	market_catalog.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	market_catalog.get_popup().add_theme_constant_override("icon_max_width",24)
	market_catalog.add_theme_constant_override("icon_max_width",24)
	filters.add_child(market_catalog)
	market_catalog.item_selected.connect(func(_i):market_selected_order=0;render_market_orders();refresh_market_controls())
	var refresh:=hud_button("Atualizar","Consultar ordens")
	refresh.pressed.connect(func():market_action("inspect"))
	filters.add_child(refresh)
	var columns:=VBoxContainer.new()
	columns.add_theme_constant_override("separation",6)
	box.add_child(columns)
	var left:=VBoxContainer.new()
	market_list_box=left
	left.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	columns.add_child(left)
	market_list_title=app.label("",12,Color("#ead2a3"))
	left.add_child(market_list_title)
	market_orders=ItemList.new()
	market_orders.custom_minimum_size=Vector2(0,140)
	market_orders.fixed_icon_size=Vector2i(24,24)
	left.add_child(market_orders)
	market_orders.item_selected.connect(select_market_order)
	market_empty=app.label("",12,Color("#a8b8ad"))
	left.add_child(market_empty)
	market_advanced=app.button("+ CRIAR ORDEM DE COMPRA",true)
	market_advanced.toggle_mode=true
	market_advanced.custom_minimum_size.y=36
	market_advanced.toggled.connect(func(_v):market_selected_order=0;market_catalog_signature="";rebuild_market_catalog();render_market_orders();refresh_market_controls())
	left.add_child(market_advanced)
	market_form=HBoxContainer.new()
	left.add_child(market_form)
	for field in ["Qtd.","Gold/un."]:
		market_form.add_child(app.label(field,12))
		var spin:=SpinBox.new()
		spin.min_value=1
		spin.max_value=100 if field=="Qtd." else 100000
		spin.step=1
		spin.value=1
		market_form.add_child(spin)
		spin.value_changed.connect(func(_v):refresh_market_controls())
		if field=="Qtd.":market_qty=spin
		else:market_price=spin
	market_cost=app.label("",12)
	market_cost.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	left.add_child(market_cost)
	var actions:=HBoxContainer.new()
	left.add_child(actions)
	market_place=app.button("Comprar",true)
	market_place.custom_minimum_size.y=36
	market_place.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	market_place.pressed.connect(open_market_confirmation)
	actions.add_child(market_place)
	market_cancel=hud_button("Cancelar minha ordem","Devolver saldo não negociado à custódia")
	market_cancel.pressed.connect(func():market_action("cancel"))
	actions.add_child(market_cancel)
	var right:=VBoxContainer.new()
	market_custody=right
	right.custom_minimum_size.x=0
	columns.add_child(right)
	right.add_child(app.label("CUSTÓDIA · retire os recursos",13,Color("#ead2a3")))
	market_claims=ItemList.new()
	market_claims.custom_minimum_size=Vector2(290,105)
	market_claims.fixed_icon_size=Vector2i(24,24)
	right.add_child(market_claims)
	market_claims.item_selected.connect(func(i):market_selected_claim=market_claim_ids[i];refresh_market_controls())
	market_claim=hud_button("Retirar selecionado","Itens transferidos até a capacidade da bolsa")
	market_claim.pressed.connect(func():market_action("claim"))
	right.add_child(market_claim)
	right.add_child(app.label("NEGÓCIOS RECENTES",13,Color("#ead2a3")))
	market_history=app.label("Nenhuma transação.",11)
	market_history.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	market_history.custom_minimum_size=Vector2(285,84)
	right.add_child(market_history)
	market_status=app.label("",12,Color("#f2dfa0"))
	market_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	box.add_child(market_status)
	var close:=hud_button("Fechar · Esc","Voltar à vila")
	close.pressed.connect(close_market)
	box.add_child(close)
	market_confirm=ConfirmationDialog.new()
	market_confirm.title="Confirmar negociação"
	market_confirm.ok_button_text="Confirmar"
	market_confirm.cancel_button_text="Cancelar"
	market_confirm.confirmed.connect(confirm_market_trade)
	market_confirm.canceled.connect(func():market_confirm_body={})
	add_child(market_confirm)
	market_panel.hide()

func open_market()->void:
	if village.nearest_npc() not in ["oren","forja_corretor","porto_corretor","vigilia_corretor"] or village.player.dead or not village.player.online:return
	if village.dialog_open:return
	village.release_mouse()
	village.player.cancel_auto_attack()
	village.player.cancel_gather()
	village.dialog_open=true
	village.player.interaction_locked=true
	market_panel.show()
	market_inventory_layout(true)
	inventory_panel.show()
	refresh_inventory()
	market_data={}
	market_selected_order=0
	market_selected_claim=""
	market_search.clear()
	market_tabs.current_tab=0
	change_market_tab(0)
	render_market()
	market_action("inspect")

func close_market()->void:
	if not is_instance_valid(market_panel) or not market_panel.visible:return
	market_confirm.hide()
	market_confirm_body={}
	market_panel.hide()
	inventory_panel.hide()
	market_inventory_layout(false)
	village.dialog_open=false
	village.player.interaction_locked=false

func market_item()->String:
	if market_catalog.selected<0 or market_catalog.selected>=market_item_ids.size():return ""
	return market_item_ids[market_catalog.selected]

func market_order(id:int)->Dictionary:
	for order in market_data.get("orders",[]):
		if int(order["id"])==id:return order
	return {}

func change_market_tab(tab:int)->void:
	market_tab=tab
	market_list_box.visible=tab!=3
	market_custody.visible=tab==3
	market_selected_order=0
	market_advanced.set_pressed_no_signal(false)
	market_catalog_signature=""
	rebuild_market_catalog()
	render_market_orders()
	refresh_market_controls()

func rebuild_market_catalog()->void:
	if not is_instance_valid(market_catalog):return
	var old:=market_item()
	var query:=market_search.text.strip_edges().to_lower()
	var ids:Array[String]=[]
	if market_tab==0 and not market_advanced.button_pressed:ids.append("")
	var eq:Dictionary=village.inventory.get("equipment",{})
	for id in item_order:
		if item_catalog[id]["bound"]:continue
		if market_tab==1 and (item_quantity(id)<=0 or eq.values().has(id)):continue
		if query!="" and not str(item_catalog[id]["name"]).to_lower().contains(query):continue
		ids.append(id)
	var signature:=JSON.stringify([market_tab,ids, village.inventory.get("items",[]) if market_tab==1 else []])
	if signature==market_catalog_signature:return
	market_catalog_signature=signature
	market_catalog.clear()
	market_item_ids=ids
	for id in ids:
		if id=="":
			market_catalog.add_item("Todos os itens")
			continue
		var name_:String=item_catalog[id]["name"]
		if market_tab==1:name_+=" ×"+str(item_quantity(id))
		market_catalog.add_icon_item(item_icon(id),name_)
	if not ids.is_empty():market_catalog.select(maxi(0,ids.find(old)))
	else:market_selected_order=0

func render_market_orders()->void:
	if not is_instance_valid(market_orders):return
	market_orders.clear()
	market_order_ids.clear()
	var orders:Array=market_data.get("orders",[]).duplicate()
	orders.sort_custom(func(a,b):
		if a["side"]!=b["side"]:return a["side"]=="sell"
		if int(a["price"])==int(b["price"]):return int(a["id"])<int(b["id"])
		return int(a["price"])<int(b["price"]) if a["side"]=="sell" else int(a["price"])>int(b["price"]))
	var selected:=-1
	var query:=market_search.text.strip_edges().to_lower()
	for o in orders:
		if market_tab==2:
			if not o["mine"]:continue
			if query!="" and not str(item_catalog[o["item"]]["name"]).to_lower().contains(query):continue
		else:
			if market_item()!="" and o["item"]!=market_item():continue
			if query!="" and not str(item_catalog[o["item"]]["name"]).to_lower().contains(query):continue
			if market_tab==0 and (o["side"]!="sell" or o["mine"]):continue
			if market_tab==1 and (o["side"]!="buy" or o["mine"]):continue
		var name_:String=item_catalog.get(o["item"],{}).get("name",o["item"])
		market_orders.add_item("%s · %d un. · %d G/un. · T%d"%[name_,o["remaining"],o["price"],item_catalog[o["item"]]["tier"]]+(" · "+("COMPRA" if o["side"]=="buy" else "VENDA") if market_tab==2 else ""),item_icon(o["item"]))
		market_order_ids.append(int(o["id"]))
		if int(o["id"])==market_selected_order:selected=market_orders.item_count-1
	if selected>=0:market_orders.select(selected)
	else:market_selected_order=0
	market_empty.text="Nenhuma oferta disponível para este item." if market_tab==0 else "Sem demanda ativa. Você pode anunciar normalmente." if market_tab==1 else "Nenhuma ordem sua."
	market_empty.visible=market_order_ids.is_empty()

func select_market_order(index:int)->void:
	if index<0 or index>=market_order_ids.size():return
	market_selected_order=market_order_ids[index]
	var o:=market_order(market_selected_order)
	if not o.is_empty() and market_tab==0 and not market_advanced.button_pressed:
		market_price.value=float(o["price"])
		market_qty.value=1
	refresh_market_controls()

func render_market()->void:
	rebuild_market_catalog()
	render_market_orders()
	market_claims.clear()
	market_claim_ids.clear()
	var wallet:Dictionary=market_data.get("wallet",{})
	var gold:=int(wallet.get("gold",0))
	if gold>0:
		market_claims.add_item("%d gold"%gold,RPGUI.tex("coin_gold"))
		market_claim_ids.append("gold")
	var items:Dictionary=wallet.get("items",{})
	for id in items:
		market_claims.add_item("%s ×%d"%[item_catalog.get(id,{}).get("name",id),items[id]],item_icon(id))
		market_claim_ids.append(id)
	var idx:=market_claim_ids.find(market_selected_claim)
	if idx>=0:market_claims.select(idx)
	else:market_selected_claim=""
	var lines:=PackedStringArray()
	for receipt in wallet.get("history",[]).slice(0,4):
		lines.append("%s %d× %s · %d G/un."%["Compra" if receipt["side"]=="buy" else "Venda",receipt["quantity"],item_catalog.get(receipt["item"],{}).get("name",receipt["item"]),receipt["price"]])
	market_history.text="\n".join(lines) if not lines.is_empty() else "Nenhuma transação."
	refresh_market_controls()

func refresh_market_controls()->void:
	if not is_instance_valid(market_cost) or not is_instance_valid(market_place) or not is_instance_valid(market_claim):return
	var direct:=market_tab==0 and not market_advanced.button_pressed
	var o:=market_order(market_selected_order)
	var item:String=o.get("item",market_item()) if direct else market_item()
	var available:=item_quantity(item)
	var limit:=100
	if direct and not o.is_empty():limit=int(o["remaining"])
	if market_tab==1:limit=maxi(1,mini(100,available))
	market_qty.set_block_signals(true)
	market_qty.max_value=limit
	market_qty.set_block_signals(false)
	market_price.editable=not direct
	if direct and not o.is_empty():market_price.set_value_no_signal(float(o["price"]))
	var q:=int(market_qty.value)
	var p:=int(market_price.value)
	var total:=q*p
	var fee:=0 if direct else maxi(1,ceili(total*.02))
	var gold:=int(village.inventory.get("gold",0))
	var career:Dictionary=village.careers.get("merchant",{"level":1,"xp":0})
	market_balance.text="Mercador Nv.%d · XP %d | Bolsa: %d G | Taxas 2%% / 5%%"%[career["level"],career["xp"],gold]
	market_catalog.visible=market_tab<2
	market_advanced.visible=market_tab==0
	market_advanced.text="← VOLTAR ÀS OFERTAS" if market_advanced.button_pressed else "+ CRIAR ORDEM DE COMPRA"
	market_form.visible=market_tab<2
	market_place.visible=market_tab<2
	market_cancel.visible=market_tab==2
	market_list_title.text=["OFERTAS À VENDA · menor preço primeiro","DEMANDA EXISTENTE (opcional)","ORDENS DO PERSONAGEM","CUSTÓDIA"][market_tab]
	market_place.text="Comprar" if direct else "Criar ordem de compra" if market_tab==0 else "Anunciar venda"
	if market_tab==2:market_cost.text="Selecione uma ordem para cancelar o saldo restante."
	elif direct:market_cost.text="Selecione uma oferta." if o.is_empty() else "Total a pagar: %d G · sem taxa de anúncio"%total
	elif market_tab==0:market_cost.text="Reserva: %d G + %d G taxa = %d G"%[total,fee,total+fee]
	else:
		var tax:=mini(total-1,ceili(total*.05))
		market_cost.text="Em bolsa: %d · anúncio %d G · venda integral líquida estimada %d G"%[available,fee,total-tax]
	var own_equipped:bool=village.inventory.get("equipment",{}).values().has(item)
	var invalid:bool=item=="" or (direct and (o.is_empty() or o.get("side")!="sell" or o.get("mine",false) or q>int(o.get("remaining",0)))) or (market_tab==1 and (available<q or own_equipped))
	var cost:=total+fee if market_tab==0 else fee
	market_place.disabled=market_pending or not village.player.online or invalid or gold<cost
	if market_tab==1:
		if item=="":market_cost.text="Clique em um item negociável na bolsa."
		elif own_equipped:market_cost.text="Retire o equipamento antes de anunciar."
		elif available<q:market_cost.text="Quantidade insuficiente."
		elif gold<cost:market_cost.text+=" · Faltam %d G para a taxa."%(cost-gold)
		else:market_cost.text+=" · Não exige ordem de compra."

	market_cancel.disabled=market_pending or not o.get("mine",false)
	market_claim.disabled=market_pending or market_selected_claim==""

func open_market_confirmation()->void:
	if market_pending or market_place.disabled:return
	var direct:=market_tab==0 and not market_advanced.button_pressed
	var item:String=market_order(market_selected_order).get("item",market_item()) if direct else market_item()
	var qty:=int(market_qty.value)
	var price:=int(market_price.value)
	var total:=qty*price
	var fee:=0 if direct else maxi(1,ceili(total*.02))
	market_confirm_body={"op":"take" if direct else "place","side":"buy" if market_tab==0 else "sell","item":item,"price":price,"quantity":qty}
	if direct:market_confirm_body["order_id"]=market_selected_order
	market_confirm.title="Confirmar compra" if direct else "Confirmar ordem de compra" if market_tab==0 else "Confirmar anúncio de venda"
	var cost:="Total a pagar: %d gold (sem taxa de anúncio)"%total if direct else "Total reservado: %d gold (inclui %d G de taxa)"%[total+fee,fee] if market_tab==0 else "Taxa de anúncio: %d gold · valor bruto: %d G"%[fee,total]
	market_confirm.dialog_text="%s × %d\nPreço unitário: %d gold\n\n%s"%[item_catalog[item]["name"],qty,price,cost]
	market_confirm.popup_centered()

func confirm_market_trade()->void:
	if market_pending or market_confirm_body.is_empty() or not village.player.online:return
	var body:=market_confirm_body.duplicate()
	market_confirm_body={}
	send_market(body)

func market_action(op:String)->void:
	if market_pending or not village.player.online:return
	var body:Dictionary={"op":op}
	if op=="cancel":body["order_id"]=market_selected_order
	elif op=="claim":body["item"]=market_selected_claim
	send_market(body)

func send_market(body:Dictionary)->void:
	market_pending=true
	market_op=body["op"]
	market_status.text="Consultando mercado…"
	village.player.action("/v1/world/market",body)
	refresh_market_controls()

func on_market_response(data:Dictionary,success:bool)->void:
	market_pending=false
	if not market_panel.visible:return
	if data.has("market"):market_data=data["market"]
	render_market()
	market_status.text=("Mercado atualizado." if market_op=="inspect" else "Operação concluída. Confira ordens e custódia.") if success else "Operação recusada: confira saldo, itens, limites e preços atualizados."


func make_meter(tint:String)->ProgressBar:
	var bar:=ProgressBar.new()
	bar.custom_minimum_size.y=22
	bar.show_percentage=false
	bar.add_theme_stylebox_override("fill",RPGUI.skin(tint,3,0,0))
	bar.add_theme_stylebox_override("background",RPGUI.skin("bar_frame",3,0,0))
	return bar

func meter_caption(bar:ProgressBar)->Label:
	var text:=Label.new()
	text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	text.add_theme_font_size_override("font_size",15)
	text.add_theme_color_override("font_color",Color.WHITE)
	text.add_theme_color_override("font_outline_color",Color("#0a070b"))
	text.add_theme_constant_override("outline_size",4)
	text.mouse_filter=Control.MOUSE_FILTER_IGNORE
	bar.add_child(text)
	text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return text

func hotbar_section()->String:
	return "hotbar_"+str(village.selected.get("id",""))

func load_hotbar()->void:
	var saved:Variant=app.config.get_value(hotbar_section(),"bindings",[])
	if saved is Array and saved.size()==10:
		for i in range(1,10):
			var binding:=str(saved[i])
			if binding=="" or can_assign_hotbar(binding):hotbar_bindings[i]=binding
	hotbar_bindings[0]="skill:basic"

func can_assign_hotbar(binding:String)->bool:
	if binding=="skill:cut":return true
	if not binding.begins_with("item:"):return false
	var id:=binding.substr(5)
	return item_catalog.has(id) and (id in ["potion_health","potion_health_t2"] or id in PROVISION_ITEMS or str(item_catalog[id].get("slot",""))!="")

func assign_hotbar(i:int,binding:String)->void:
	if i<1 or i>=10 or (binding!="" and not can_assign_hotbar(binding)):return
	hotbar_bindings[i]=binding
	app.config.set_value(hotbar_section(),"bindings",hotbar_bindings.duplicate())
	app.config.save("user://settings.cfg")
	refresh_hotbar()

func drop_hotbar(i:int,binding:String,source:int)->void:
	if i<1 or i>=10 or not can_assign_hotbar(binding):return
	if source>0 and source<10 and source!=i:
		assign_hotbar(source,hotbar_bindings[i])
	assign_hotbar(i,binding)

func configure_hotbar(i:int)->void:
	if i==0:
		notify_hud("Slot 1 reservado ao autoataque.")
		return
	if market_panel.visible or village.dialog_open:return
	village.release_mouse()
	hotbar_edit_index=i
	hotbar_menu.clear()
	hotbar_menu_bindings=["","skill:cut"]
	hotbar_menu.add_item("Limpar slot",0)
	hotbar_menu.add_item("Habilidade: Corte",1)
	for id in item_order:
		var binding:String="item:"+str(id)
		if can_assign_hotbar(binding) and item_quantity(id)>0:
			hotbar_menu.add_item(str(item_catalog[id]["name"])+" × "+str(item_quantity(id)),hotbar_menu_bindings.size())
			hotbar_menu_bindings.append(binding)
	hotbar_menu.position=Vector2i(get_viewport().get_mouse_position())
	hotbar_menu.popup()

func activate_hotbar(i:int)->void:
	if i<0 or i>=10 or village.dialog_open or inventory_panel.visible or attribute_panel.visible or journal_panel.visible or settings_panel.visible or village.player.dead:return
	var binding:=hotbar_bindings[i]
	if binding=="":return
	if binding.begins_with("skill:"):
		attack(binding.substr(6))
	elif binding.begins_with("item:"):
		var id:=binding.substr(5)
		if item_quantity(id)<=0:notify_hud("Item indisponível na bolsa.");return
		if id in ["potion_health","potion_health_t2"]:
			village.player.action("/v1/world/potion",{"item":id})
		elif id in PROVISION_ITEMS:
			village.player.action("/v1/world/consume",{"item":id})
		elif item_catalog.has(id):
			var slot:String=item_catalog[id].get("slot","")
			if slot!="":village.player.action("/v1/world/equipment",{"slot":slot,"item":id})

func refresh_hotbar()->void:
	if hotbar_slots.size()!=10:return
	var data:Dictionary=village.combat
	var signature:=JSON.stringify([hotbar_bindings,village.inventory.get("items",[]),village.inventory.get("equipment",{}),ceili(float(data.get("cut_cd_ms",0))/1000.0),ceili(float(village.inventory.get("potion_cd_ms",0))/1000.0),village.map_id])
	if signature==hotbar_signature:return
	hotbar_signature=signature
	for i in range(10):
		var b=hotbar_slots[i]
		var binding:=hotbar_bindings[i]
		var name_:String="Vazio · clique direito para configurar"
		var count:=""
		var icon_id:=""
		var active:=true
		if binding=="skill:basic":
			name_="Autoataque (1)"
			icon_id=str(village.inventory.get("equipment",{}).get("weapon","weapon_wood_sword"))
		elif binding=="skill:cut":
			name_="Corte · 12 energia"
			icon_id="weapon_wood_sword"
			var cd:=ceili(float(data.get("cut_cd_ms",0))/1000.0)
			if cd>0:count=str(cd)+"s"
		elif binding.begins_with("item:"):
			icon_id=binding.substr(5)
			name_=str(item_catalog.get(icon_id,{}).get("name",icon_id))
			var qty:=item_quantity(icon_id)
			count=str(qty)
			active=qty>0
			if icon_id.begins_with("potion_health"):
				var cd:=ceili(float(village.inventory.get("potion_cd_ms",0))/1000.0)
				if cd>0:count=str(cd)+"s"
		b.icon=item_icon(icon_id) if icon_id!="" else null
		b.count_label.text=count
		b.tooltip_text=name_ if i==0 else name_+" · botão direito configura"
		b.modulate=Color.WHITE if active else Color(.6,.6,.6)
