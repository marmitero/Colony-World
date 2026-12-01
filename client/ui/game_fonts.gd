extends RefCounted
static var ui_font:Font
static var narrative_font:Font

static func narrative()->Font:
	if narrative_font==null:
		narrative_font=load("res://ui/fonts/BlackChancery.ttf")
		narrative_font.fallbacks=[ThemeDB.fallback_font]
	return narrative_font

static func ui()->Font:
	if ui_font==null:
		ui_font=load("res://ui/fonts/BebasNeue-Regular.ttf")
		ui_font.fallbacks=[ThemeDB.fallback_font]
		print("CW_UI_FONT Bebas Neue")
	return ui_font

static func story(label:Label,size_:int=20)->void:
	label.add_theme_font_override("font",narrative())
	label.add_theme_font_size_override("font_size",size_)
