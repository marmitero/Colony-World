extends PanelContainer
const RPGUI=preload("res://ui/rpg_ui.gd")
var world:Control
var data:Dictionary={}
var pending:=false
var last_op:=""
var last_create:Dictionary={}
var tabs:TabBar
var list:ItemList
var catalog:OptionButton
var qty:SpinBox
var reward:SpinBox
var hours:SpinBox
var cost:Label
var detail:Label
var notice:Label
var balance:Label
var list_box:VBoxContainer
var create_box:VBoxContainer
var primary:Button
var secondary:Button
var confirm:ConfirmationDialog
var confirm_body:Dictionary={}
var ids:Array[int]=[]
var items:Array[String]=[]
var selected:=0
var received_ms:=0
var last_second:=-1
var statuses={"open":"ABERTO","accepted":"EM EXECUÇÃO","completed":"CONCLUÍDO","cancelled":"CANCELADO","expired":"EXPIRADO"}
var categories={"hunt":"Caça","gather":"Coleta","refine":"Refino","farm":"Fazenda","prepare":"Preparo","supply":"Fornecimento"}

func setup(w:Control,style:StyleBoxFlat)->void:
	world=w
	add_theme_stylebox_override("panel",RPGUI.panel(style))
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	offset_left=-390;offset_right=390;offset_top=-260;offset_bottom=260
	var box:=VBoxContainer.new()
	box.add_theme_constant_override("separation",7)
	add_child(box)
	box.add_child(RPGUI.title("CONTRATOS DE SERVIÇO · OREN",19))
	balance=world.app.label("",15,Color("#e9d7a2"))
	box.add_child(balance)
	tabs=TabBar.new()
	for name_ in ["DISPONÍVEIS","MEUS CONTRATOS","MEU TRABALHO","NOVA ENCOMENDA"]:tabs.add_tab(name_)
	tabs.tab_changed.connect(func(_i):selected=0;render())
	box.add_child(tabs)
	list_box=VBoxContainer.new()
	box.add_child(list_box)
	list=ItemList.new()
	list.custom_minimum_size=Vector2(650,190)
	list.fixed_icon_size=Vector2i(26,26)
	list.item_selected.connect(func(i):selected=ids[i];update_actions())
	list_box.add_child(list)
	detail=world.app.label("Selecione um contrato.",14)
	detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	detail.custom_minimum_size.y=56
	list_box.add_child(detail)
	var actions:=HBoxContainer.new()
	list_box.add_child(actions)
	primary=world.app.button("Aceitar",true)
	primary.pressed.connect(func():review_action("accept" if tabs.current_tab==0 else "deliver"))
	actions.add_child(primary)
	secondary=world.app.button("Cancelar")
	secondary.pressed.connect(func():review_action("cancel" if tabs.current_tab==1 else "abandon"))
	actions.add_child(secondary)
	create_box=VBoxContainer.new()
	box.add_child(create_box)
	create_box.add_child(world.app.label("Solicite itens reais de outro jogador. O pagamento ficará reservado até a entrega.",16))
	catalog=OptionButton.new()
	catalog.add_theme_constant_override("icon_max_width",24)
	catalog.get_popup().add_theme_constant_override("icon_max_width",24)
	create_box.add_child(catalog)
	for field in ["Quantidade","Recompensa total (G)","Prazo (horas)"]:
		var row:=HBoxContainer.new()
		row.add_child(world.app.label(field,15))
		var spin:=SpinBox.new()
		spin.min_value=1
		spin.max_value=100 if field=="Quantidade" else 100000 if field=="Recompensa total (G)" else 72
		spin.value=1 if field=="Quantidade" else 50 if field=="Recompensa total (G)" else 24
		spin.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		spin.value_changed.connect(func(_v):refresh_cost())
		row.add_child(spin)
		create_box.add_child(row)
		if field=="Quantidade":qty=spin
		elif field=="Recompensa total (G)":reward=spin
		else:hours=spin
	cost=world.app.label("",15,Color("#e9d7a2"))
	create_box.add_child(cost)
	var create:Button=world.app.button("Publicar contrato",true)
	create.pressed.connect(review_create)
	create_box.add_child(create)
	var footer:=HBoxContainer.new()
	box.add_child(footer)
	var refresh:Button=world.app.button("Atualizar")
	refresh.pressed.connect(func():send({"op":"inspect"}))
	footer.add_child(refresh)
	var custody:Button=world.app.button("Mercado / Custódia")
	custody.pressed.connect(func():
		if pending:return
		close()
		world.open_market()
		world.market_tabs.current_tab=3
		world.change_market_tab(3))
	footer.add_child(custody)
	var close_button:Button=world.app.button("Fechar (Esc)")
	close_button.pressed.connect(close)
	footer.add_child(close_button)
	notice=world.app.label("",14,Color("#f2dfa0"))
	notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	box.add_child(notice)
	confirm=ConfirmationDialog.new()
	confirm.title="Confirmar contrato"
	confirm.ok_button_text="Confirmar"
	confirm.cancel_button_text="Voltar"
	confirm.confirmed.connect(func():send(confirm_body.duplicate());confirm_body={})
	confirm.canceled.connect(func():confirm_body={})
	add_child(confirm)
	hide()

func open()->void:
	if world.village.dialog_open or world.village.player.dead or not world.village.player.online or world.village.nearest_npc()!="oren":return
	world.village.release_mouse()
	world.village.player.cancel_auto_attack()
	world.village.player.cancel_gather()
	world.village.dialog_open=true
	world.village.player.interaction_locked=true
	selected=0
	data={}
	tabs.current_tab=0
	show()
	render()
	send({"op":"inspect"})

func close()->void:
	if not visible:return
	if pending and world.village.player.online:notice.text="Aguarde a resposta do servidor.";return
	confirm.hide()
	hide()
	world.village.dialog_open=false
	world.village.player.interaction_locked=false

func tick()->void:
	if visible:
		var seconds:=int(Time.get_ticks_msec()/1000)
		if seconds!=last_second:
			last_second=seconds
			update_actions()
	if pending and not world.village.player.online:
		pending=false
		notice.text="Conexão interrompida. Atualize antes de repetir."
		update_actions()

func send(body:Dictionary)->void:
	if pending or not world.village.player.online or body.is_empty():return
	pending=true
	last_op=body["op"]
	notice.text="Consultando servidor..."
	world.village.player.action("/v1/world/contracts",body)
	update_actions()

func response(payload:Dictionary,success:bool)->void:
	pending=false
	if not visible:return
	if payload.has("contracts"):
		data=payload["contracts"]
		received_ms=Time.get_ticks_msec()
	if last_op=="create":last_create={}
	render()
	notice.text="Quadro atualizado." if success and last_op=="inspect" else "Operação concluída. Confira a custódia." if success else "Operação recusada: confira prazo, saldo, quantidade e condições."

func render()->void:
	if tabs==null:return
	list_box.visible=tabs.current_tab!=3
	create_box.visible=tabs.current_tab==3
	var chosen:String=items[catalog.selected] if catalog.selected>=0 and catalog.selected<items.size() else ""
	catalog.clear();items.clear()
	for entry in data.get("catalog",[]):
		var id:String=entry["item"]
		if not world.item_catalog.has(id):continue
		items.append(id)
		catalog.add_icon_item(world.item_icon(id),str(categories.get(entry["category"],"Serviço"))+" · "+str(world.item_catalog[id]["name"]))
	if not items.is_empty():catalog.select(maxi(0,items.find(chosen)))
	list.clear();ids.clear()
	for c in data.get("entries",[]):
		if tabs.current_tab==0 and (c["status"]!="open" or not c["can_accept"]):continue
		if tabs.current_tab==1 and not c["mine"]:continue
		if tabs.current_tab==2 and not c["working"]:continue
		var name_:String=world.item_catalog.get(c["item"],{}).get("name",c["item"])
		list.add_item("#%d · %s ×%d · %d G · %s · %s"%[c["id"],name_,c["quantity"],c["reward"],statuses.get(c["status"],c["status"]),c["owner_name"]],world.item_icon(c["item"]))
		ids.append(int(c["id"]))
		if int(c["id"])==selected:list.select(list.item_count-1)
	if not ids.has(selected):selected=0
	balance.text="Bolsa: %d G  ·  Custódia (mercado): %d G"%[world.village.inventory.get("gold",0),data.get("wallet",{}).get("gold",0)]
	refresh_cost()
	update_actions()

func entry()->Dictionary:
	for c in data.get("entries",[]):
		if int(c["id"])==selected:return c
	return {}

func update_actions()->void:
	if primary==null:return
	var c:=entry()
	var remaining:=maxi(0,int(c.get("deadline",0))-int(data.get("now",0))-maxi(0,int((Time.get_ticks_msec()-received_ms)/1000)))
	var active:bool=not c.is_empty() and c["status"]=="accepted" and c["working"] and remaining>0
	primary.visible=tabs.current_tab in [0,2]
	primary.text="Aceitar contrato" if tabs.current_tab==0 else "Entregar itens"
	primary.disabled=pending or c.is_empty() or remaining<=0 or (not c.get("can_accept",false) if tabs.current_tab==0 else not active)
	secondary.visible=tabs.current_tab in [1,2]
	secondary.text="Cancelar encomenda" if tabs.current_tab==1 else "Abandonar trabalho"
	secondary.disabled=pending or c.is_empty() or remaining<=0 or (not (c.get("mine",false) and c.get("status")=="open") if tabs.current_tab==1 else not active)
	if c.is_empty():detail.text="Nenhum contrato nesta aba." if ids.is_empty() else "Selecione um contrato.";return
	detail.text="Contratante: %s · Trabalhador: %s\nPrazo restante: %dh %02dmin · Em bolsa: %d/%d unidades\nPagamento total: %d G · Retirada no Mercado / Custódia."%[c["owner_name"],c["worker_name"] if c["worker_name"]!="" else "—",remaining/3600,(remaining%3600)/60,world.item_quantity(c["item"]),c["quantity"],c["reward"]]

func refresh_cost()->void:
	if cost==null or reward==null:return
	var n:=int(reward.value)
	var fee:=maxi(1,ceili(float(n)/100.0))
	cost.text="Pagamento reservado: %d G  ·  Taxa: %d G  ·  Total: %d G"%[n,fee,n+fee]

func review_create()->void:
	if pending or catalog.selected<0 or catalog.selected>=items.size():return
	var body:Dictionary={"op":"create","item":items[catalog.selected],"quantity":int(qty.value),"reward":int(reward.value),"hours":int(hours.value)}
	var n:int=body["reward"]
	if int(world.village.inventory.get("gold",0))<n+maxi(1,ceili(float(n)/100.0)):
		notice.text="Gold insuficiente para pagamento e taxa.";return
	if last_create.is_empty() or last_create.get("item")!=body["item"] or last_create.get("quantity")!=body["quantity"] or last_create.get("reward")!=n or last_create.get("hours")!=body["hours"]:
		body["request_id"]=Crypto.new().generate_random_bytes(16).hex_encode()
		last_create=body.duplicate()
	else:body=last_create.duplicate()
	confirm_body=body
	confirm.dialog_text="Publicar %d × %s?\n%s\nPrazo: %d horas."%[body["quantity"],world.item_catalog[body["item"]]["name"],cost.text,body["hours"]]
	confirm.popup_centered()

func review_action(op:String)->void:
	if pending:return
	var c:=entry()
	if c.is_empty():return
	confirm_body={"op":op,"id":selected}
	confirm.dialog_text={"accept":"Aceitar este trabalho?","deliver":"Entregar todos os itens e receber o pagamento?","cancel":"Cancelar e devolver o pagamento à custódia? A taxa não é devolvida.","abandon":"Abandonar? A encomenda voltará ao quadro."}.get(op,"Confirmar?")
	confirm.popup_centered()
