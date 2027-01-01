extends RefCounted
## Kiểm tra bằng giao diện thật, hồ sơ test riêng và các bia thật của thế giới.
const World = preload("res://scripts/world/the_gioi_lon.gd")
const Gear = preload("res://scripts/player/equipment.gd")
const Look = preload("res://scripts/player/appearance.gd")
const Items = preload("res://scripts/inventory/items.gd")
var root: Window


func _click(x: int,y: int) -> void:
	var mouse:=InputEventMouseButton.new()
	mouse.position=Vector2(x,y)
	mouse.button_index=MOUSE_BUTTON_LEFT
	mouse.pressed=true
	root.push_input(mouse,true)
	mouse.pressed=false
	root.push_input(mouse,true)


func _key(code: int) -> void:
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	root.push_input(event,true)
	event.pressed=false
	root.push_input(event,true)


func run(suite: Node, scene: Node) -> void:
	root=suite.get_tree().root
	var level=scene.valley
	var p=level.player
	var gear: Gear=p.avatar.profile.gear
	var check: Callable=suite.check
	for n in 4: await suite.get_tree().physics_frame
	check.call(not World.Blocks.Block.new("test","ffffff").breakable,"new blocks default locked")
	p.equip_hand("pick")
	var cell:=Vector3i(520,7,520)
	var hit:={"cell":cell,"normal":Vector3i.UP}
	var initial: Array=level.tool.bag.slots.duplicate()
	check.call(not level.map.edit(cell,World.AIR),"locked even for direct edit")
	check.call(not level.tool.apply_hit(hit,false) and p.avatar.swing_time==0 and p.stats.stamina==100,"locked before swing")
	check.call(level.tool.bag.slots==initial and level.map.get_block(cell)==World.PLANK,"no loot or block loss")
	var planks:=World.Blocks.find(World.PLANK)
	planks.breakable=true
	check.call(level.tool.apply_hit(hit,false),"opt in only this type")
	planks.breakable=false
	for n in 50: await suite.get_tree().physics_frame
	check.call(level.map.get_block(cell)==World.PLANK and level.tool.bag.slots==initial,"recheck permission at contact")
	level.tool.slot=1
	check.call(level.tool.apply_hit(hit,true),"placement unaffected by lock")
	check.call(not level.map.edit(cell+Vector3i.UP,World.AIR),"placed grass protected too")
	World.Blocks.find(World.GRASS).breakable=true
	check.call(level.map.edit(cell+Vector3i.UP,0) and not level.map.edit(cell,0),"grass permission independent")
	World.Blocks.find(World.GRASS).breakable=false
	level.tool.bag.slots=initial
	p.equip_hand("sword")
	p.stats.hp=79
	p.stats.stamina=64
	suite.key(KEY_I)
	await suite.capture("locked_inventory")
	var ui: Control=scene.ui.get_node("Inventory")
	var bag=level.tool.bag
	# Kho kiểu Minecraft: bấm món trong ô chứa rồi bấm ô cổ để đeo.
	_drag(ui._cell(bag.find(Items.code("jade"))),ui._socket(3))
	check.call(gear.worn.neck=="jade" and not gear.reserve.has("jade"),"drag pendant onto neck")
	_drag(ui._cell(bag.find(Items.code("ruby"))),ui._socket(3))
	check.call(gear.worn.neck=="ruby" and gear.reserve.count("jade")==1 and p.stats.attack==14,"replace pendant")
	for pair in [["earrings",4],["bangle",5],["ring",6]]:
		_drag(ui._cell(bag.find(Items.code(pair[0]))),ui._socket(pair[1]))
	check.call(p.stats.max_hp==105 and p.stats.max_stamina==115,"all jewelry effects")
	check.call(p.stats.hp==79 and p.stats.stamina==64,"no free refill")
	var saved: Look=Look.read_profile()
	check.call(saved.gear.worn==gear.worn and not saved.gear.reserve.has("ruby") and saved.gear.reserve.has("jade"),"durable equipped and spare")
	check.call(not p.equip_item("head","ring") and not Gear.new({},[]).equip("finger","ring"),"wrong type or unowned")
	var helm_at: int=bag.find(Items.code("steel_helm"))
	_drag(ui._cell(helm_at),ui._socket(3))
	check.call(gear.worn.neck=="ruby" and bag.slots[helm_at].x==Items.code("steel_helm"),"socket refuses wrong type")
	await suite.capture("accessories")
	for i in [3,4,5,6]: ui.quick(ui._socket_index(i))
	check.call(gear.reserve.has("ring") and p.stats.max_hp==100 and p.stats.max_stamina==100,"shift click removes jewelry")
	ui.quick(helm_at)
	check.call(gear.worn.head=="steel_helm" and p.stats.armor==16 and p.avatar.upper.has_node("Headgear"),"shift click wears helmet")
	await suite.capture("armor")
	ui.quick(ui._socket_index(0))
	check.call(gear.worn.head=="" and p.stats.armor==13,"remove helmet")
	_drag(ui._cell(bag.find(Items.code("spear"))),ui._cell(bag.selected))
	check.call(p.hand()=="spear","move spear into hand")
	var shield: int=bag.at("off")
	_key(KEY_V)
	check.call(bag.at("off")==Items.code("spear") and bag.held()==shield and p.hand()=="","V swaps main and off hand")
	_key(KEY_V)
	check.call(p.hand()=="spear" and bag.at("off")==shield,"V swaps back")
	await suite.capture("weapons")
	suite.key(KEY_ESCAPE)
	p.stats.hp=100
	p.stats.stamina=100
	await _combat(suite,level)


func _tap(rect: Rect2) -> void:
	_click(roundi(rect.get_center().x),roundi(rect.get_center().y))


func _combat(suite: Node, level: Node) -> void:
	var p=level.player
	var check: Callable=suite.check
	var start: Vector3=p.position
	_key(KEY_T)
	var targets: Array=level.practice.targets
	check.call(targets.size()==3,"T creates 3 practice targets")
	if targets.size()!=3: return
	p.set_physics_process(false)
	level.camera.zoom=9
	level.camera.track(level.view.center,p.position,1.0)
	for id in ["spear","sword","dagger"]:
		var w:=Gear.weapon(id)
		p.equip_hand(id)
		check.call(w.contains(Vector3.BACK*w.reach,0) and not w.contains(Vector3.BACK*(w.reach+0.02),0),"reach "+id)
		check.call(not w.contains(Vector3.FORWARD,0) and not w.contains(Vector3.UP*2,0),"back and height "+id)
		check.call(p.attack(PI/2),"attack "+id)
		var old: int=targets[0].hits
		p.advance(Vector3.ZERO,w.seconds[0]*(w.contact-0.03))
		check.call(targets[0].hits==old,"no early hit "+id)
		p.advance(Vector3.ZERO,0.04)
		check.call(targets[0].hits==old+1 and targets[0].last_damage==p.stats.attack,"contact damage "+id)
		if id=="spear": await suite.capture("spear")
		p.advance(Vector3.ZERO,w.seconds[0])
		p.avatar.action.cancel()
	check.call(targets[0].hits==3 and targets[1].hits==2 and targets[2].hits==1,"dagger 1 sword 2 spear 3")
	var diagonal:=Vector3.BACK.rotated(Vector3.UP,deg_to_rad(30))
	check.call(Gear.weapon("sword").contains(diagonal,0) and not Gear.weapon("spear").contains(diagonal,0),"narrow thrust")
	# Dựng tường chắn và bấm thẳng lên bia thứ ba qua viewport thật.
	var wall := Vector3i(520,9,520)
	check.call(level.map.edit(wall,World.ROCK),"wall between attacker and dummy")
	for i in 3: await suite.get_tree().physics_frame
	p.equip_hand("spear")
	p.avatar.rotation.y=0
	var pixel: Vector2=level.camera.unproject_position(targets[2].global_position+Vector3.UP)
	_click(roundi(pixel.x),roundi(pixel.y))
	for i in 2: await suite.get_tree().physics_frame
	check.call(p.avatar.swing_time>0 and absf(p.avatar.action.aim-PI/2)<0.02,"mouse aims at practice dummy")
	p.advance(Vector3.ZERO,0.50)
	check.call(targets[2].hits==1,"wall blocks spear damage")
	p.advance(Vector3.ZERO,0.40)
	World.Blocks.find(World.ROCK).breakable=true
	level.map.edit(wall,World.AIR)
	World.Blocks.find(World.ROCK).breakable=false
	if "--ranges" in OS.get_cmdline_user_args():
		await _record_ranges(level)
	_key(KEY_T)
	check.call(targets.is_empty(),"remove practice targets")
	p.equip_hand("sword")
	p.stats.stamina=100
	p.avatar.rotation.y=0.35
	p.position=start
	level.camera.zoom=13
	level.camera.track(level.view.center,p.position,1.0)
	p.set_physics_process(true)


## Quay trực tiếp từ Godot với --fixed-fps 30 -- --test --ranges.
## Chỉ thay góc máy và nhãn trong cảnh kiểm thử, đánh bằng phương thức của game.
func _record_ranges(level: Node) -> void:
	var cam=level.camera
	var p=level.player
	var page=level.get_parent()
	var yaw: float=cam.yaw
	var pitch: float=cam.pitch
	level.set_process(false)
	page.ui.hide()
	level.tool.hide()
	cam.pitch=0.55
	cam.target_yaw=0.24
	cam.zoom=6.6
	cam.track(level.view.center,p.position+Vector3.RIGHT*1.42,2.0)
	var overlay:=CanvasLayer.new()
	level.add_child(overlay)
	var panel:=Panel.new()
	panel.position=Vector2(477,174)
	panel.size=Vector2(326,44)
	panel.add_theme_stylebox_override("panel",page._box(Color("143e40"),12))
	overlay.add_child(panel)
	var nameplate:=Label.new()
	panel.add_child(nameplate)
	nameplate.size=panel.size
	nameplate.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	nameplate.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	nameplate.add_theme_font_override("font",page.bold)
	nameplate.add_theme_font_size_override("font_size",22)
	nameplate.add_theme_color_override("font_color",Color("ffcf73"))
	DirAccess.make_dir_recursive_absolute("user://ranges")
	# Chờ số sát thương của lượt kiểm tra trước mờ đi để clip bắt đầu từ bia trống.
	for n in 32: await root.get_tree().process_frame
	for i in 132:
		if i%44==0:
			var id: String=["dagger","sword","spear"][i/44]
			var weapon:=Gear.weapon(id)
			p.equip_hand(id)
			p.stats.stamina=100
			p.avatar.rotation.y=PI/2
			nameplate.text="%s     ·     %s block" % [weapon.title,str(weapon.reach).replace(".",",")]
		if i%44==5: p.attack(PI/2)
		for n in 2: p.advance(Vector3.ZERO,1.0/60)
		await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		var origin:=image.get_size()/2-Vector2i(282,187)
		image.get_region(Rect2i(origin,Vector2i(564,374))).save_png("user://ranges/%03d.png" % i)
	overlay.free()
	page.ui.show()
	level.tool.show()
	level.set_process(true)
	cam.pitch=pitch
	cam.target_yaw=yaw


## Nhấn ở ô nguồn, rê sang ô đích rồi thả, như người chơi kéo thả thật.
func _drag(from: Rect2, to: Rect2, button := MOUSE_BUTTON_LEFT) -> void:
	var mouse:=InputEventMouseButton.new()
	mouse.button_index=button
	mouse.position=from.get_center()
	mouse.pressed=true
	root.push_input(mouse,true)
	var move:=InputEventMouseMotion.new()
	move.position=to.get_center()
	root.push_input(move,true)
	mouse.position=to.get_center()
	mouse.pressed=false
	root.push_input(mouse,true)
