extends RefCounted
const GameFonts=preload("res://ui/game_fonts.gd")
const DIR = "res://ui/rpg_ui/"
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
	var s:=skin("panel",16,8,6)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		s.set_content_margin(side,old.get_content_margin(side))
	return s
static func bar(c:Color)->StyleBoxTexture:
	var name_:String="bar_frame"
	if c.r>.5 and c.g<c.r*.7:name_="hp"
	elif c.b>.55 and c.b>c.r:name_="mana"
	elif c.r>.55 and c.g>.45:name_="gold"
	elif c.g>.45:name_="green"
	return skin(name_,3,0,0)

static func button(b:Button,primary:bool=false)->void:
	var prefix:="primary" if primary else "button"
	for pair in [["normal",prefix],["hover",prefix+"_hover"],["pressed",prefix+"_pressed"],["disabled","disabled"]]:
		b.add_theme_stylebox_override(pair[0],skin(pair[1],9,9,4))
	var focus:=StyleBoxFlat.new()
	focus.bg_color=Color(0,0,0,0)
	focus.border_color=Color("#e8bc68")
	focus.set_border_width_all(1)
	focus.set_corner_radius_all(5)
	b.add_theme_stylebox_override("focus",focus)
	var t:=b.text.to_lower()
	if t.contains("constru"):
		b.icon=tex("icon_build")
		b.add_theme_constant_override("icon_max_width",16)

static func theme_default()->Theme:
	var t:=Theme.new()
	t.default_font=GameFonts.ui()
	t.default_font_size=13
	# Editable credentials and chat retain case-sensitive sans-serif legibility.
	t.set_font("font","LineEdit",ThemeDB.fallback_font)
	t.set_font("font","TextEdit",ThemeDB.fallback_font)
	for type in ["Panel","PanelContainer","PopupPanel","PopupMenu","Window","AcceptDialog"]:
		t.set_stylebox("panel",type,skin("panel",16,10,8))
	for type in ["Button","OptionButton","CheckButton","CheckBox"]:
		for pair in [["normal","button"],["hover","button_hover"],["pressed","button_pressed"],["disabled","disabled"]]:
			t.set_stylebox(pair[0],type,skin(pair[1],9,9,4))
	for type in ["LineEdit","TextEdit","ItemList","Tree"]:
		t.set_stylebox("normal" if type in ["LineEdit","TextEdit"] else "panel",type,skin("input"))
	for type in ["TabBar","TabContainer"]:
		t.set_stylebox("tab_selected",type,skin("tab",8,9,4))
		t.set_stylebox("tab_unselected",type,skin("input",8,9,4))
		t.set_stylebox("tab_hovered",type,skin("tab_hover",8,9,4))
	for type in ["HSlider","VSlider"]:
		t.set_icon("grabber",type,tex("scroll_thumb"))
		t.set_icon("grabber_highlight",type,tex("scroll_thumb"))
		t.set_stylebox("slider",type,skin("bar_frame" if type=="HSlider" else "scroll_track",2,0,0))
		t.set_stylebox("grabber_area",type,skin("mana",2,0,0))
	t.set_icon("increment","VScrollBar",tex("scroll_down"))
	t.set_icon("decrement","VScrollBar",tex("scroll_up"))
	t.set_icon("checked","CheckBox",tex("check_on"))
	t.set_icon("unchecked","CheckBox",tex("check_off"))
	t.set_stylebox("background","ProgressBar",skin("bar_frame",3,0,0))
	t.set_stylebox("fill","ProgressBar",skin("hp",3,0,0))
	for type in ["VScrollBar","HScrollBar"]:
		t.set_stylebox("scroll",type,skin("bar_frame" if type=="HScrollBar" else "scroll_track",2,0,0))
		t.set_stylebox("grabber",type,skin("scroll_thumb",3,3,3))
		t.set_stylebox("grabber_highlight",type,skin("tab_hover",3,3,3))
		t.set_stylebox("grabber_pressed",type,skin("tab_pressed",3,3,3))
	return t

static func title(text_:String, size_:int=18)->Control:
	var panel:=PanelContainer.new()
	panel.add_theme_stylebox_override("panel",skin("header",8,12,6))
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
	window.title="Interface RPG — recursos e créditos"
	window.size=Vector2i(760,500)
	window.transient=true
	window.exclusive=true
	window.close_requested.connect(window.queue_free)
	parent.add_child(window)
	var outer:=VBoxContainer.new()
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	window.add_child(outer)
	var note:=Label.new()
	note.text="RPG User Interface · KodiakGraphics · CC0"
	note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	outer.add_child(note)
	var scroll:=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	outer.add_child(scroll)
	var grid:=GridContainer.new()
	grid.columns=5
	grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	var names:Array[String]=["action_bar", "bar_frame", "button", "button_hover", "button_pressed", "check_off", "check_on", "check_on_alt", "coin_gold", "cursor", "disabled", "gold", "green", "header", "hp", "icon_build", "icon_craft", "icon_house", "icon_settings", "input", "mana", "panel", "paper", "primary", "primary_hover", "primary_pressed", "scroll_down", "scroll_thumb", "scroll_track", "scroll_up", "skill_sample", "slot", "tab", "tab_hover", "tab_pressed", "xp", "xp_track"]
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
