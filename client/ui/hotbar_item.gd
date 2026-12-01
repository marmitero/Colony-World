extends Button
var binding:=""
var world:Control
func _get_drag_data(_at:Vector2)->Variant:
	if binding=="" or not is_instance_valid(world) or world.market_panel.visible or not world.can_assign_hotbar(binding):return null
	var preview:=TextureRect.new()
	preview.texture=icon
	preview.custom_minimum_size=Vector2(42,42)
	preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	set_drag_preview(preview)
	return {"cw_hotbar":binding}
