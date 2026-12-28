class_name ModelView
extends TextureRect
## Kucuk pencerede tek bir 3D modelin resmi. Bir kez cizilir, sonra maliyeti yoktur.


static func make(id: String, px: float) -> ModelView:
	var v := ModelView.new()
	v.custom_minimum_size = Vector2(px, px)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	v.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var vp := SubViewport.new()
	vp.size = Vector2i(int(px), int(px))
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	v.add_child(vp)
	var m := GameData.model(id)
	vp.add_child(m)
	var box := AABB()
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		box = box.merge(mi.transform * mi.get_aabb()) if box.size != Vector3.ZERO else mi.transform * mi.get_aabb()
	var cam := Camera3D.new()
	cam.fov = 30.0
	vp.add_child(cam)
	var r := box.size.length() * 0.5
	var dir := Vector3(0.45, 0.42, 1.0).normalized()
	cam.look_at_from_position(box.get_center() + dir * r / sin(deg_to_rad(15.0)) * 0.86, box.get_center())
	v.texture = vp.get_texture()
	return v
