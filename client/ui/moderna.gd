extends RefCounted
const DIR = "res://ui/moderna/"
static func tex(name_:String)->Texture2D:
	return load(DIR+name_+".png")
static func skin(name_:String, edge:int=5, x:float=7, y:float=3)->StyleBoxTexture:
	var s:=StyleBoxTexture.new()
	s.texture=tex(name_)
	var e:=mini(edge,mini(s.texture.get_width(),s.texture.get_height())/2)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		s.set_texture_margin(side,e)
		s.set_content_margin(side,x if side in [SIDE_LEFT,SIDE_RIGHT] else y)
	return s
static func panel(old:StyleBoxFlat)->StyleBoxTexture:
	var s:=skin("panel",10,8,6)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		s.set_content_margin(side,old.get_content_margin(side))
	return s
static func bar(c:Color)->StyleBoxTexture:
	var s:=skin("hp" if c.r>.35 and c.g<c.r*.65 else "mana" if c.b>.35 else "input",3,0,0)
	s.modulate_color=c if c.g>=c.r*.65 and c.b<=.35 else Color.WHITE
	return s
static func button(b:Button,primary:bool=false)->void:
	for pair in [["normal","blue_button" if primary else "button"],["hover","blue_hover" if primary else "button_hover"],["pressed","blue_pressed" if primary else "button_pressed"],["disabled","button_disabled"]]:
		var state:=skin(pair[1])
		if not primary and pair[0]=="hover":state.modulate_color=Color(1.25,1.25,1.25)
		if not primary and pair[0]=="pressed":state.modulate_color=Color(.75,.75,.75)
		b.add_theme_stylebox_override(pair[0],state)
	var t:=b.text.to_lower()
	var icon:=""
	if t.contains("bolsa") or t.contains("inventário"):icon="bag"
	elif t.contains("config") or t=="menu":icon="settings"
	elif t.contains("chat"):icon="chat"
	elif t.contains("atrib") or t.contains("personage"):icon="character"
	elif t.contains("miss") or t.contains("diário"):icon="quest"
	elif t.contains("constru"):icon="build"
	elif t.contains("fechar"):icon="close"
	if icon!="":
		b.icon=tex(icon if icon=="close" else "icon_"+icon)
		b.add_theme_constant_override("icon_max_width",16)
static func theme_default()->Theme:
	var t:=Theme.new()
	t.default_font_size=14
	for type in ["Panel","PanelContainer","PopupPanel","PopupMenu","Window","AcceptDialog"]:
		t.set_stylebox("panel",type,skin("panel",10,10,8))
	for type in ["Button","OptionButton","CheckButton","CheckBox"]:
		for pair in [["normal","button"],["hover","button_hover"],["pressed","button_pressed"],["disabled","button_disabled"]]:
			t.set_stylebox(pair[0],type,skin(pair[1]))
	for type in ["LineEdit","TextEdit","ItemList","Tree"]:
		t.set_stylebox("normal" if type in ["LineEdit","TextEdit"] else "panel",type,skin("input"))
	for type in ["TabBar","TabContainer"]:
		t.set_stylebox("tab_selected",type,skin("blue_button"))
		t.set_stylebox("tab_unselected",type,skin("button_disabled"))
		t.set_stylebox("tab_hovered",type,skin("blue_hover"))
	for type in ["HSlider","VSlider"]:
		t.set_icon("grabber",type,tex("scroll_thumb"))
		t.set_icon("grabber_highlight",type,tex("move"))
		t.set_stylebox("slider",type,skin("scroll_track",2,0,0))
		t.set_stylebox("grabber_area",type,skin("mana",2,0,0))
	t.set_icon("increment","VScrollBar",tex("scroll_down"))
	t.set_icon("decrement","VScrollBar",tex("scroll_up"))
	t.set_stylebox("background","ProgressBar",skin("input",3,0,0))
	t.set_stylebox("fill","ProgressBar",skin("hp",3,0,0))
	for type in ["VScrollBar","HScrollBar"]:
		t.set_stylebox("scroll",type,skin("scroll_track",2,0,0))
		t.set_stylebox("grabber",type,skin("scroll_thumb",3,3,3))
		t.set_stylebox("grabber_highlight",type,skin("blue_hover",3,3,3))
		t.set_stylebox("grabber_pressed",type,skin("blue_pressed",3,3,3))
	return t

static func title(text_:String, size_:int=18)->Control:
	var panel:=PanelContainer.new()
	panel.add_theme_stylebox_override("panel",skin("crystal",9,12,6))
	var label:=Label.new()
	label.text=text_
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",size_)
	label.add_theme_color_override("font_color",Color.WHITE)
	panel.add_child(label)
	return panel

# Optional in-game art reference: all exported components, including art for
# features that do not yet exist. Never presented as active controls.
static func show_gallery(parent:Control)->void:
	var window:=Window.new()
	window.title="Interface Moderna — recursos e créditos"
	window.size=Vector2i(760,500)
	window.transient=true
	window.exclusive=true
	window.close_requested.connect(window.queue_free)
	parent.add_child(window)
	var outer:=VBoxContainer.new()
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	window.add_child(outer)
	var note:=Label.new()
	note.text="Moderna Graphical Interface · Jorge Avila · CC BY 3.0"
	note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	outer.add_child(note)
	var scroll:=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	outer.add_child(scroll)
	var grid:=GridContainer.new()
	grid.columns=5
	grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	var names:Array[String]=["action_bar","blue_button","blue_hover","blue_pressed","button","button_disabled","button_hover","button_pressed","close","coin_copper","coin_gold","coin_pile","coin_silver","crystal","cursor","gloss","gold_panel","gray_panel","header","hp","hud","icon_bag","icon_build","icon_character","icon_chat","icon_quest","icon_settings","input","mana","move","panel","paper","portrait","red_panel","scroll_down","scroll_thumb","scroll_track","scroll_up","seal_blue","seal_red","slot","spell_fire","spell_magic","spell_shield","spell_sword","system_bar","tag"]
	for name_ in names:
		var cell:=VBoxContainer.new()
		cell.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		grid.add_child(cell)
		var preview:=TextureRect.new()
		preview.texture=tex(name_)
		preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		preview.custom_minimum_size=Vector2(115,64)
		cell.add_child(preview)
		var caption:=Label.new()
		caption.text=name_.replace("_"," ")
		caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(caption)
	var close:=Button.new()
	close.text="Fechar"
	button(close,true)
	close.pressed.connect(window.queue_free)
	outer.add_child(close)
	window.popup_centered()
