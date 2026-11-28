extends Control
const Bravamar=preload("res://world/bravamar.gd")
var village:Node3D
var app:Control
var status:Label
var zone_label:Label
var region_title:Label
var character_label:Label
var hp_bar:ProgressBar
var xp_bar:ProgressBar
var hp_text:Label
var xp_text:Label
var target_text:Label
var combat_feedback:Label
var basic_button:Button
var stop_button:Button
var cut_button:Button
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
var potion_button:Button
var item_catalog:Dictionary={}
var item_order:Array=[]
var icon_atlas:Texture2D
var camera_choice:OptionButton
var settings_panel:PanelContainer
var control_hint:Label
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
	var top:=MarginContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.add_theme_constant_override("margin_left",22)
	top.add_theme_constant_override("margin_right",22)
	top.add_theme_constant_override("margin_top",18)
	add_child(top)
	var panel:=PanelContainer.new()
	var style:=StyleBoxFlat.new()
	style.bg_color=Color(0.07,.14,.12,.92)
	style.set_corner_radius_all(8)
	style.content_margin_left=14
	style.content_margin_right=14
	style.content_margin_top=10
	style.content_margin_bottom=10
	panel.add_theme_stylebox_override("panel",style)
	top.add_child(panel)
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",12)
	panel.add_child(row)
	var titlebox:=VBoxContainer.new()
	titlebox.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(titlebox)
	region_title=app.label("",22,Color("#ead2a3"))
	titlebox.add_child(region_title)
	character_label=app.label(String(character.get("name"))+"  •  Nível "+str(character.get("level"))+"  •  "+str(character.get("gold"))+" G",14)
	titlebox.add_child(character_label)
	hp_text=app.label("",14,Color("#f0b0a2"))
	titlebox.add_child(hp_text)
	hp_bar=ProgressBar.new()
	hp_bar.custom_minimum_size=Vector2(220,9)
	hp_bar.show_percentage=false
	hp_bar.add_theme_stylebox_override("fill",bar_style(Color("#b44142")))
	titlebox.add_child(hp_bar)
	xp_text=app.label("",13,Color("#e5ca85"))
	titlebox.add_child(xp_text)
	xp_bar=ProgressBar.new()
	xp_bar.custom_minimum_size=Vector2(220,7)
	xp_bar.show_percentage=false
	xp_bar.add_theme_stylebox_override("fill",bar_style(Color("#c4a353")))
	titlebox.add_child(xp_bar)
	zone_label=app.label("Zona segura",14,Color("#a8d89b"))
	titlebox.add_child(zone_label)
	quest_label=app.label("Carregando missão…",14,Color("#ffdb80"))
	titlebox.add_child(quest_label)
	var back:Button=app.button("Voltar aos personagens")
	back.pressed.connect(app.close_world_preview)
	row.add_child(back)
	var bottom:=MarginContainer.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.add_theme_constant_override("margin_left",22)
	bottom.add_theme_constant_override("margin_right",22)
	bottom.add_theme_constant_override("margin_bottom",18)
	add_child(bottom)
	var tools:=PanelContainer.new()
	tools.add_theme_stylebox_override("panel",style)
	bottom.add_child(tools)
	var box:=VBoxContainer.new()
	tools.add_child(box)
	control_hint=app.label("",14)
	box.add_child(control_hint)
	var buttons:=HBoxContainer.new()
	box.add_child(buttons)
	var recenter:Button=app.button("Centralizar câmera")
	recenter.pressed.connect(village.recenter_camera)
	buttons.add_child(recenter)
	status=app.label("Servidor conectado",14,Color("#a8d89b"))
	buttons.add_child(status)
	talk_button=app.button("Conversar (E)")
	talk_button.disabled=true
	talk_button.pressed.connect(func():interact(village.nearest_npc()))
	buttons.add_child(talk_button)
	var journal:Button=app.button("Diário (J)")
	buttons.add_child(journal)
	journal.pressed.connect(toggle_journal)
	prompt_label=app.label("",14,Color("#ffdb80"))
	box.add_child(prompt_label)
	var combat_row:=HBoxContainer.new()
	box.add_child(combat_row)
	target_text=app.label("Sem alvo",14,Color("#f2dfa0"))
	target_text.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	combat_row.add_child(target_text)
	basic_button=app.button("Ataque (F)")
	basic_button.pressed.connect(func():attack("basic"))
	combat_row.add_child(basic_button)
	stop_button=app.button("Cancelar (Esc)")
	stop_button.pressed.connect(func():village.player.cancel_auto_attack())
	combat_row.add_child(stop_button)
	stop_button.hide()
	cut_button=app.button("Corte (1)")
	cut_button.pressed.connect(func():attack("cut"))
	combat_row.add_child(cut_button)
	var attrs:Button=app.button("Atributos (C)")
	attrs.pressed.connect(toggle_attributes)
	combat_row.add_child(attrs)
	var bag:Button=app.button("Bolsa (B)")
	bag.pressed.connect(toggle_inventory)
	combat_row.add_child(bag)
	potion_button=app.button("Poção (H)")
	potion_button.pressed.connect(use_potion)
	combat_row.add_child(potion_button)
	respawn_button=app.button("Renascer")
	respawn_button.pressed.connect(func():village.player.action("/v1/world/respawn",{}))
	combat_row.add_child(respawn_button)
	respawn_button.hide()
	combat_feedback=app.label("",14,Color("#ecd4a0"))
	box.add_child(combat_feedback)
	village.player.state_changed.connect(update_status)
	village.player.session_lost.connect(app.close_world_preview)
	var marker:Button=app.button("Rótulos")
	marker.pressed.connect(village.toggle_markers)
	buttons.add_child(marker)
	var settings_button:Button=app.button("Configurações")
	buttons.add_child(settings_button)
	settings_panel=PanelContainer.new()
	settings_panel.add_theme_stylebox_override("panel",style)
	settings_panel.visible=false
	var settings_box:=VBoxContainer.new()
	settings_panel.add_child(settings_box)
	settings_box.add_child(app.label("Visão do jogo (F5)",16,Color("#ead2a3")))
	camera_choice=OptionButton.new()
	for name_ in ["Visão superior","Terceira pessoa","Primeira pessoa"]:camera_choice.add_item(name_)
	camera_choice.select(village.camera_mode)
	camera_choice.item_selected.connect(func(mode):village.set_camera_mode(mode))
	settings_box.add_child(camera_choice)
	settings_box.add_child(app.label("Segure o botão direito para olhar. Solte ou aperte Esc para liberar o mouse.",13))
	box.add_child(settings_panel)
	settings_button.pressed.connect(func():village.release_mouse();settings_panel.visible=not settings_panel.visible)
	village.camera_mode_changed.connect(on_camera_mode)
	on_camera_mode(village.camera_mode)
	build_quest_ui(style)
	build_attributes(style)
	build_inventory(style)
	village.attack_requested.connect(attack)
	village.target_changed.connect(update_combat)
	village.player.auto_changed.connect(update_combat)
	village.player.action_feedback.connect(show_item_feedback)
	village.npc_requested.connect(interact)
	quest_http=HTTPRequest.new()
	quest_http.timeout=6
	add_child(quest_http)
	quest_http.request_completed.connect(quest_response)
	send_quest("quest","/v1/world/quests",HTTPClient.METHOD_GET,"")
	update_status()


func update_status()->void:
	region_title.text="BOSQUE DO ORVALHO  /  NÍVEL 1–5" if village.map_id=="bosque" else "BRAVAMAR  /  VILA INICIAL"
	zone_label.text="Bosque • Não PvP" if village.map_id=="bosque" else "Arena • PvP aguardando implementação" if village.player.zone=="arena_future" else "Zona segura"
	update_combat()
	status.text="Servidor conectado" if village.player.online else "Conexão interrompida • volte ao salão"
	if talk_button!=null:
		var id:String=village.nearest_npc()
		talk_button.disabled=id=="" or quest_busy or village.dialog_open
		prompt_label.text="E · conversar com "+village.npc_catalog[id]["name"] if id!="" else ("Explore o bosque; Bravamar fica a leste." if village.map_id=="bosque" else "Siga a estrada oeste para o Bosque do Orvalho.")

func on_camera_mode(mode:int)->void:
	app.set_camera_preference(mode)
	camera_choice.select(mode)
	control_hint.text="F5: trocar visão  •  WASD / clique: mover  •  Shift: correr  •  Q/E: girar (E perto de NPC: falar)  •  Rodinha: zoom" if mode==0 else "F5: trocar visão  •  WASD: mover  •  Shift: correr  •  Botão direito + mouse: olhar  •  Q/E: girar (E perto de NPC: falar)"

func build_quest_ui(style:StyleBoxFlat)->void:
	dialog_panel=PanelContainer.new()
	dialog_panel.add_theme_stylebox_override("panel",style)
	add_child(dialog_panel)
	dialog_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dialog_panel.offset_left=-300
	dialog_panel.offset_right=300
	dialog_panel.offset_top=-180
	var box:=VBoxContainer.new()
	box.add_theme_constant_override("separation",10)
	dialog_panel.add_child(box)
	dialog_title=app.label("",24,Color("#ead2a3"))
	box.add_child(dialog_title)
	dialog_bio=app.label("",15,Color("#a8d89b"))
	box.add_child(dialog_bio)
	dialog_text=app.label("",17)
	dialog_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	dialog_text.custom_minimum_size=Vector2(560,100)
	box.add_child(dialog_text)
	dialog_notice=app.label("",14,Color("#e9d3a0"))
	box.add_child(dialog_notice)
	choices=VBoxContainer.new()
	box.add_child(choices)
	var close:Button=app.button("Encerrar conversa (Esc)")
	close.pressed.connect(close_dialog)
	box.add_child(close)
	dialog_panel.hide()
	journal_panel=PanelContainer.new()
	journal_panel.add_theme_stylebox_override("panel",style)
	add_child(journal_panel)
	journal_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	journal_panel.offset_left=-280
	journal_panel.offset_right=280
	journal_panel.offset_top=-160
	var jbox:=VBoxContainer.new()
	journal_panel.add_child(jbox)
	jbox.add_child(app.label("DIÁRIO DE AVENTURA",22,Color("#ead2a3")))
	journal_text=app.label("",17)
	journal_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	journal_text.custom_minimum_size=Vector2(510,150)
	jbox.add_child(journal_text)
	var done:Button=app.button("Fechar diário (J)")
	done.pressed.connect(toggle_journal)
	jbox.add_child(done)
	journal_panel.hide()

func _input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_B and not village.dialog_open:
			toggle_inventory()
			get_viewport().set_input_as_handled()
		elif event.keycode==KEY_H and not village.dialog_open and not journal_panel.visible and not attribute_panel.visible:
			use_potion()
			get_viewport().set_input_as_handled()
		elif event.keycode==KEY_ESCAPE and inventory_panel.visible:
			toggle_inventory()
			get_viewport().set_input_as_handled()
		elif event.keycode==KEY_ESCAPE and village.dialog_open and not quest_busy:
			close_dialog()
			get_viewport().set_input_as_handled()
		elif event.keycode==KEY_C and not village.dialog_open:
			toggle_attributes()
			get_viewport().set_input_as_handled()
		elif event.keycode==KEY_J and not village.dialog_open and not attribute_panel.visible:
			toggle_journal()
			get_viewport().set_input_as_handled()

func toggle_journal()->void:
	if village.dialog_open or attribute_panel.visible or inventory_panel.visible:return
	village.player.cancel_auto_attack()
	village.release_mouse()
	journal_panel.visible=not journal_panel.visible
	village.player.interaction_locked=journal_panel.visible
	# Prevent click-to-move behind the journal.
	village.enabled=not journal_panel.visible

func interact(id:String,action:String="talk")->void:
	if quest_busy or id=="" or journal_panel.visible or attribute_panel.visible or inventory_panel.visible or village.player.dead:return
	active_npc=id
	village.player.cancel_auto_attack()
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
			if item["vendor"]!=active_npc:continue
			var offer:Button=app.button("Comprar "+item["name"]+" · "+str(int(item["price"]))+" G")
			offer.icon=item_icon(id)
			offer.expand_icon=true
			offer.pressed.connect(func():village.player.action("/v1/world/buy",{"npc":active_npc,"item":id}))
			choices.add_child(offer)
		dialog_panel.show()
	update_status()

func refresh_quest()->void:
	quest_label.text=str(quest["completed"])+"/3  ·  "+quest["title"]
	village.set_quest_targets(quest["targets"])
	var lines:=PackedStringArray()
	for id in quest["targets"]:
		lines.append(village.npc_catalog[id]["name"])
	journal_text.text=quest["title"]+"  ("+str(quest["completed"])+"/3)

"+quest["objective"]
	if not lines.is_empty():journal_text.text+="

Procure: "+", ".join(lines)
	if quest["progress"]["land_deed_unlocked"]:journal_text.text+="

Escritura: elegibilidade liberada (residência futura)."

func close_dialog()->void:
	if quest_busy:return
	dialog_panel.hide()
	active_npc=""
	village.dialog_open=false
	village.player.interaction_locked=false
	update_status()

func bar_style(c:Color)->StyleBoxFlat:
	var box:=StyleBoxFlat.new()
	box.bg_color=c
	box.set_corner_radius_all(3)
	return box

func build_attributes(style:StyleBoxFlat)->void:
	attribute_panel=PanelContainer.new()
	attribute_panel.add_theme_stylebox_override("panel",style)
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
	village.release_mouse()
	attribute_panel.visible=not attribute_panel.visible
	village.enabled=not attribute_panel.visible
	village.player.interaction_locked=attribute_panel.visible
	update_combat()

func attack(kind:String)->void:
	if village.dialog_open or journal_panel.visible or attribute_panel.visible or inventory_panel.visible or village.player.dead:return
	if village.selected_mob=="":village.select_nearest()
	if village.selected_mob=="":
		combat_feedback.text="Selecione uma criatura com Tab ou clique."
		return
	village.player.start_auto_attack(village.selected_mob,kind)

func update_combat()->void:
	if target_text==null or attribute_panel==null or village.combat.is_empty():return
	var data:Dictionary=village.combat
	village.selected["level"]=data["level"]
	village.selected["gold"]=village.inventory.get("gold",0)
	village.selected["inventory"]=village.inventory.get("items",[])
	village.selected["equipment"]=village.inventory.get("equipment",{})
	village.selected["progression"]={"xp":data["xp"],"points":data["points"],"attributes":data["attributes"]}
	character_label.text=String(village.selected.get("name"))+"  •  Nível "+str(int(data["level"]))+"  •  "+str(int(village.inventory.get("gold",village.selected.get("gold",0))))+" G"
	hp_text.text="Vida %d/%d   •   Energia %d   •   Mana %d" % [data["hp"],data["max_hp"],data["energy"],data["mana"]]
	hp_bar.max_value=data["max_hp"]
	hp_bar.value=data["hp"]
	xp_text.text="XP %d/%d  •  Pontos livres: %d" % [data["xp"],data["xp_next"],data["points"]]
	xp_bar.max_value=maxi(1,int(data["xp_next"]))
	xp_bar.value=data["xp"]
	var id:String=village.selected_mob
	if village.mob_states.has(id):
		var m:Dictionary=village.mob_states[id]
		var d:float=village.player.authority.distance_to(Vector2(m["x"],m["z"]))
		target_text.text="%s · %d/%d HP · %.1fm" % [m["name"],m["hp"],m["max_hp"],d]
	else:target_text.text="Tab / clique: selecionar criatura"
	basic_button.disabled=village.map_id!="bosque" or data["dead"] or village.inventory.get("equipment",{}).get("weapon","")=="" or not village.mob_states.has(id)
	stop_button.visible=village.player.auto_target!=""
	if stop_button.visible:target_text.text+=" • "+village.player.auto_status
	cut_button.disabled=basic_button.disabled or int(data["energy"])<12 or int(data.get("cut_cd_ms",0))>0
	cut_button.text="Corte %.1fs" % (float(data.get("cut_cd_ms",0))/1000.0) if int(data.get("cut_cd_ms",0))>0 else "Corte (1)"
	respawn_button.visible=data["dead"]
	respawn_button.disabled=int(data.get("respawn_ms",0))>0
	respawn_button.text="Renascer %.1fs" % (float(data.get("respawn_ms",0))/1000.0) if respawn_button.disabled else "Renascer"
	if data["dead"]:combat_feedback.text="Você foi derrotado. Aguarde 3 segundos e renasça em Bravamar."
	elif int(data["kill_event"])!=last_kill:
		var rewards:=PackedStringArray()
		for drop in data.get("loot",[]):
			rewards.append("%d× %s" %[drop["quantity"],item_catalog.get(drop["item_id"],{}).get("name",drop["item_id"])])
		if int(data.get("loot_gold",0))>0:rewards.append("+%d G"%data["loot_gold"])
		combat_feedback.text="+%d XP · %s" %[data["reward"],", ".join(rewards)]
		if int(data.get("loot_lost",0))>0:combat_feedback.text+=" · bolsa cheia"
	elif int(data.get("heal_event",0))!=last_heal:
		combat_feedback.text="+%d HP · Poção consumida"%data["heal"]
	elif int(data["hurt_event"])!=last_hurt:
		combat_feedback.text="Você recebeu %d de dano." % data["damage"]
	last_kill=data["kill_event"]
	last_hurt=data["hurt_event"]
	last_heal=data.get("heal_event",0)
	refresh_inventory()
	attribute_summary.text="Nível %d  •  %d pontos livres  •  ATQ %d  •  DEF %d\nCrítico %.1f%%  •  Vida máxima %d" % [data["level"],data["points"],data["attack"],data["armor"],100*float(data["crit"]),data["max_hp"]]
	for key in attribute_values:
		attribute_values[key].text=str(int(data["attributes"][key]))
		attribute_buttons[key].disabled=int(data["points"])<=0 or int(data["attributes"][key])>=120 or data["dead"]

func item_icon(id:String)->Texture2D:
	var i:=item_order.find(id)
	if i<0 or icon_atlas==null:return null
	var tex:=AtlasTexture.new()
	tex.atlas=icon_atlas
	tex.region=Rect2((i%5)*128,(i / 5)*128,128,128)
	return tex

func build_inventory(style:StyleBoxFlat)->void:
	inventory_panel=PanelContainer.new()
	inventory_panel.add_theme_stylebox_override("panel",style)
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
	inventory_use.pressed.connect(use_potion)
	detail.add_child(inventory_use)
	var close:Button=app.button("Fechar bolsa (B / Esc)")
	close.pressed.connect(toggle_inventory)
	box.add_child(close)
	inventory_panel.hide()

func toggle_inventory()->void:
	if village.dialog_open or journal_panel.visible or attribute_panel.visible:return
	village.player.cancel_auto_attack()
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
	if village.player.dead or item_quantity("potion_health")<=0:return
	village.player.action("/v1/world/potion",{})

func equip_selected()->void:
	if not item_catalog.has(inventory_selection):return
	var item:Dictionary=item_catalog[inventory_selection]
	var slot:String=item["slot"]
	if slot=="":return
	var equipped:String=village.inventory.get("equipment",{}).get(slot,"")
	village.player.action("/v1/world/equipment",{"slot":slot,"item":"" if equipped==inventory_selection else inventory_selection})

func refresh_inventory()->void:
	if inventory_panel==null or village.inventory.is_empty():return
	var data:Dictionary=village.inventory
	var cd:int=data.get("potion_cd_ms",0)
	var count:=item_quantity("potion_health")
	potion_button.text="Poção %ds ×%d"%[ceili(cd/1000.0),count] if cd>0 else "Poção (H) ×%d"%count
	potion_button.disabled=count<=0 or cd>0 or village.player.dead or village.combat.get("hp",0)>=village.combat.get("max_hp",0)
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
			var b:=Button.new()
			b.custom_minimum_size=Vector2(60,58)
			b.expand_icon=true
			if i<stacks.size():
				var stack:Dictionary=stacks[i]
				var id:String=stack["item_id"]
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
				b.pressed.connect(func():inventory_selection=id;refresh_inventory())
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
	inventory_equip.visible=item["slot"]!=""
	inventory_equip.disabled=not meets or village.player.dead
	inventory_equip.text="Desequipar" if equipment.get(item["slot"],"")==inventory_selection else "Equipar"
	inventory_use.visible=inventory_selection=="potion_health"
	inventory_use.disabled=potion_button.disabled


func show_item_feedback(message:String)->void:
	combat_feedback.text=message
	if inventory_panel!=null and inventory_panel.visible:inventory_notice.text=message
	if dialog_panel!=null and dialog_panel.visible:dialog_notice.text=message
