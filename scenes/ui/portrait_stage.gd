extends SubViewportContainer
## Phòng chụp có thế giới, camera và nguồn sáng riêng. Kéo trong vùng
## này chỉ xoay mẫu thử, không làm đổi góc camera đang dùng trong game.
const Model = preload("res://scripts/player/traveler_model.gd")
const Look = preload("res://scripts/player/appearance.gd")
const Part = preload("res://scripts/player/model/voxel_part.gd")
var viewport := SubViewport.new()
var turntable := Node3D.new()
var model: Model
var camera := Camera3D.new()


func _ready() -> void:
	stretch = true
	size = Vector2(600,540)
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	viewport.size = Vector2i(600,540)
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	viewport.add_child(turntable)
	viewport.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 63.0
	camera.position = Vector3(46,43,91)
	camera.look_at(Vector3(0,22,0))
	camera.current = true
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c4d9ff")
	env.ambient_light_energy = 0.74
	env.ssao_enabled = true
	env.ssao_radius = 2.2
	env.ssao_intensity = 1.6
	camera.environment = env
	_light(Vector3(-41,-35,0),"ffe4ca",1.35,true)
	_light(Vector3(-12,24,0),"ffe6d5",0.24,false)
	_light(Vector3(-32,132,0),"a1e9ff",1.2,false)
	Part.attach(turntable,"stone_stand",_pedestal)


func _light(angle:Vector3, tint:String, power:float, shadows:bool) -> void:
	var sun := DirectionalLight3D.new()
	viewport.add_child(sun)
	sun.rotation_degrees = angle
	sun.light_color = Color(tint)
	sun.light_energy = power
	sun.shadow_enabled = shadows
	sun.directional_shadow_max_distance = 175
	sun.shadow_normal_bias = 0.25


## Bệ lát đá bo góc, có viền kim loại và các phiến đá lệch tông.
func _pedestal(p:Part) -> void:
	var stone := [Color("aeb0aa"),Color("c7c3b5"),Color("b7b9b0"),Color("ccc7b2")]
	for x in range(-4,4):
		for z in range(-3,3):
			if absf(x+0.5)+absf(z+0.5)>5: continue
			p.b(x*4,-4,z*4,4,2,4,Color("40585b"))
			p.b(x*4,-3,z*4,4,1,4,Color("ba8b51"))
			p.b(x*4,-2,z*4,4,2,4,stone[absi(x*11+z*3+x*z)%4])


func show_profile(profile:Look) -> void:
	if is_instance_valid(model):
		turntable.remove_child(model)
		model.queue_free()
	model = Model.new()
	model.profile = profile
	turntable.add_child(model)
	# Chỉnh riêng hướng bày của món dài, giữ nguyên phần xoay bằng chuột.
	var weapon := Model.Gear.weapon(profile.gear.worn.main)
	if weapon: model.rotation.y=weapon.preview_yaw


func _gui_input(event:InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		turntable.rotation.y += event.relative.x*0.012
		accept_event()
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP: camera.size=maxf(38,camera.size-4)
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN: camera.size=minf(80,camera.size+4)
		camera.position.y = 43 + maxf(0,63-camera.size)*0.47


func _process(dt:float) -> void:
	if is_instance_valid(model): model.animate(0.0,dt,0)
