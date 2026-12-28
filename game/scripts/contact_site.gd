extends MeshInstance3D

const Guide=preload("res://scripts/story_guide.gd")
var members:Array[int]=[]
var available:Array[int]=[]
var tint:Color
var icon:Texture2D

func _init()->void:
	var ring:=TorusMesh.new()
	ring.inner_radius=.87
	ring.outer_radius=.97
	ring.rings=40
	ring.ring_segments=6
	mesh=ring
	scale.y=.2
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end=23
	var paint:=StandardMaterial3D.new()
	paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material_override=paint
	hide()

func refresh(g:Node)->void:
	available.clear()
	for id in members:
		if id not in g.city.done: available.append(id)
	visible=g.city_mode and g.city.active<0 and g.waypoint<0 and not available.is_empty()
	if not visible: return
	var story_id:=available[0]+2
	icon=Guide.symbol(story_id)
	tint=Guide.color_for(story_id) if available.size()==1 else Color("f6d793")
	material_override.albedo_color=Color(tint,.83)
