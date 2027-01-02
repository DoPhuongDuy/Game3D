extends RefCounted
const World = preload("res://scripts/world/the_gioi_lon.gd")
const Store = preload("res://scripts/save/inventory_store.gd")
const Builder = preload("res://scripts/building/builder.gd")
const Rules = preload("res://scripts/building/placement.gd")
const Homes = preload("res://scripts/building/housing.gd")
const Materials = preload("res://scripts/building/materials.gd")
const UP := Vector3i.UP

## Tạo thế giới thử hai cột kề nhau, dùng thư mục tạm riêng hoặc chỉ lưu trong RAM.
func _data(path: String) -> World:
	var world := World.new(3508,path)
	for x in [31,32]:
		var c := Vector2i(x,32)
		world.load_column(c)
		world.visible_columns[c] = true
	return world

## Đối chiếu kho và bố trí trước/sau khi tải lại. Gửi kết quả về bộ đếm suite.check.
func _persistence(suite: Node, player) -> void:
	var path := "user://test_build4_%d" % Time.get_ticks_usec()
	var world := _data(path)
	var store := Store.new(world)
	var plan := Rules.new(store,player)
	var start := Vector3i(520,8,520)
	var before := store.bag.slots.duplicate()
	suite.check(plan.put("bed",start,1)=="","two-cell bed on planks")
	suite.check(Materials.count(store.bag,World.WOOD)==13,"paid once")
	suite.check(not world.can_break(start-UP) and not world.edit(start+Vector3i.RIGHT,World.ROCK),"protected object footprint")
	suite.check(plan.put("chair",start+Vector3i.RIGHT,0)!="","reject overlaps")
	suite.check(plan.put("bed",start,0,1)=="" and not world.plot.occupied.has(start+Vector3i.RIGHT),"rotate releases old tile")
	suite.check(plan.put("bed",start+Vector3i.RIGHT,1,1)=="" and Materials.count(store.bag,World.WOOD)==13,"move without charge")
	suite.check(plan.put("bed",start+Vector3i.BACK,0,1)!="" and world.plot.objects[1].turn==1,"unsupported move rolls back")
	suite.check(plan.put("tile",start,0)=="","tile paid with rock")
	var again := _data(path)
	# Khởi tạo lại Store để buộc đọc pending từ tệp, không dùng kết quả còn trong RAM.
	var restored := Store.new(again)
	plan = Rules.new(restored,player)
	suite.check(not restored.locked and again.plot.serial==2 and again.plot.objects[1].cell==start+Vector3i.RIGHT,"restore furniture")
	suite.check(again.get_block(start)==Builder.Catalog.TILE and again.plot.receipts.get(start)==World.ROCK,"recover pending voxel receipt")
	suite.check(plan.remove(start)=="" and plan.remove(start)!="","refund roof once")
	var slots := restored.bag.slots
	# Lấp tất cả các ô để thử thất bại, rồi trả lại kho ban đầu và tháo từ cuối giường.
	restored.bag.slots = slots.duplicate()
	restored.bag.slots.fill(Vector2i(World.ROCK,64))
	suite.check(plan.remove(start+Vector3i.RIGHT)!="" and again.plot.objects.size()==1,"full bag keeps furniture")
	restored.bag.slots = slots
	suite.check(plan.remove(start+Vector3i.RIGHT*2)=="" and restored.bag.slots==before,"refund all from far half")
	suite.check(plan.remove(start+Vector3i.RIGHT)!="" and Store.new(_data(path)).bag.slots==before,"no double refund on reload")
	suite.check(plan.put("lamp",start,0)=="" and plan.toggle(2)=="","lamp toggle")
	var last := Store.new(_data(path))
	suite.check(not last.world.plot.objects[2].on,"lamp state saved")
	# Đục trên phôi ván, dời rồi đọc lại từ đĩa. Tháo phải trả đúng loại phôi.
	var sculpt := preload("res://scripts/building/carving.gd").new()
	sculpt.preset(5)
	var slot := last.bag.find(World.PLANK)
	last.bag.selected = slot
	last.bag.slots[Store.Bag.socket("off")] = Vector2i(Store.Items.code("chisel"),1)
	var stock := Materials.count(last.bag,World.PLANK)
	plan = Rules.new(last,player)
	var draft := {"carving":sculpt.bits,"stock":World.PLANK}
	suite.check(slot>=0 and plan.put("stairs",start+Vector3i.RIGHT,1,0,draft)=="","carve planks")
	suite.check(plan.put("stairs",start+Vector3i.RIGHT*2,2,3)=="","rotate carved stairs")
	var loaded := Store.new(_data(path))
	suite.check(loaded.world.plot.objects.get(3,{}).get("carving")==sculpt.bits,"saved carving")
	suite.check(Materials.count(loaded.bag,World.PLANK)==stock-1,"one plank paid")
	suite.check(Rules.new(loaded,player).remove(start+Vector3i.RIGHT*2)=="" and Materials.count(loaded.bag,World.PLANK)==stock,"refund plank")
	var cfg := ConfigFile.new()
	# Làm sai bộ đếm ID của bản thử. Store phải từ chối ghi đè dữ liệu hỏng.
	cfg.load(last.path)
	cfg.set_value("building","serial",1)
	cfg.save(last.path)
	var invalid := Store.new(_data(path))
	suite.check(invalid.locked and not invalid.rearrange(invalid.bag.slots),"reject invalid object serial")
	for file in DirAccess.get_files_at(path): DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)

## Xây phòng qua biên cột rồi thay từng điều kiện. Đọc Homes.houses để xác nhận.
func _house(suite: Node) -> void:
	var world := _data("")
	var homes := Homes.new(world)
	world.ignore_locks = true
	var origin := Vector3i(511,25,520)
	for x in range(-2,3):
		for z in range(-2,3):
			var p := origin+Vector3i(x,0,z)
			world.edit(p-UP,World.PLANK)
			if maxi(absi(x),absi(z))==2 and (x!=0 or z!=2):
				world.edit(p,World.ROCK)
				world.edit(p+UP,World.WOOD)
	var door := origin+Vector3i.BACK*2
	# Cùng một phòng, thử lần lượt thiếu cửa, thiếu diện tích và thiếu sàn.
	world.edit(door+Vector3i.BACK-UP,World.PLANK)
	homes.refresh()
	suite.check(homes.houses.is_empty(),"no door")
	var objects := {1:Rules.dict_for("door",door,0,false,true)}
	world.plot.install(objects,2)
	homes.refresh()
	suite.check(homes.houses.get("BT-1",{}).get("area")==9,"cross chunk room recognized")
	homes.min_area = 10
	homes.refresh()
	suite.check(homes.houses.is_empty(),"minimum area")
	homes.min_area = 6
	world.edit(origin-UP,0)
	homes.refresh()
	suite.check(homes.houses.is_empty(),"floor hole")
	world.edit(origin-UP,World.PLANK)
	var window := origin+Vector3i.LEFT*2+UP
	# Thay tường bằng khoảng trống rồi lắp cửa sổ, thêm ghế và lợp mái.
	world.edit(window,0)
	homes.refresh()
	suite.check(homes.houses.is_empty(),"gap at eye height")
	objects[2] = Rules.dict_for("window",window,1,false,true)
	objects[3] = Rules.dict_for("chair",origin+Vector3i.LEFT,0,false,true)
	world.plot.install(objects,4)
	for x in range(-1,2):
		for z in range(-1,2): world.edit(origin+Vector3i(x,2,z),Builder.Catalog.TILE)
	homes.refresh()
	suite.check(homes.houses.get("BT-1",{}).get("quality")==3,"window completes wall and roof plus interior score")
	world.edit(door+Vector3i.BACK,World.ROCK)
	homes.refresh()
	suite.check(homes.houses.is_empty(),"blocked entrance")
	world.edit(door+Vector3i.BACK,0)
	world.visible_columns.erase(Vector2i(32,32))
	homes.refresh()
	suite.check(homes.houses.is_empty(),"incomplete streaming window")

## Đẩy một cặp nhấn và nhả vào cửa sổ thật để kiểm tra đường nhận phím.
func _key(root: Window, code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	root.push_input(e,true)
	e.pressed = false
	root.push_input(e,true)

## Runner gọi với Valley đang chơi. Kết quả gồm các phép kiểm tra và ảnh khi bật --capture.
func run(suite: Node, level) -> void:
	var tree := suite.get_tree()
	var b: Builder = level.builder
	for i in 4: await tree.physics_frame
	_persistence(suite,level.player)
	_house(suite)
	for k in Builder.Catalog.LIST:
		var mesh := Builder.Models.get_mesh(k)
		suite.check(mesh.get_surface_count()==1 and mesh.get_aabb().size.y>0,"model "+k)
	var start := Vector3i(521,8,520)
	suite.check(b.rules.check("table",Vector3i(519,8,520),0)!="","protect player")
	_key(tree.root,KEY_B)
	_key(tree.root,KEY_TAB)
	_key(tree.root,KEY_F)
	suite.check(b.enabled and b.turn==1 and b.index==8,"build input and page")
	b.select(6)
	# Chuyển mặt cầu ra tọa độ màn hình, bấm thật qua Viewport rồi dò cánh cửa.
	var aim: Vector2 = level.camera.unproject_position(Vector3(start)+Vector3(0.5,0,0.5))
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = aim
	tree.root.push_input(e,true)
	e.pressed = false
	tree.root.push_input(e,true)
	for i in 3: await tree.physics_frame
	suite.check(b.instances.size()==1 and b.world.plot.occupied.get(start)==1,"mouse places a single door")
	if b.instances.has(1):
		var p: Vector2 = level.camera.unproject_position(b.instances[1].to_global(Vector3(0,1,-0.37)))
		var hit: Dictionary = level.tool.pick(p)
		suite.check(hit.get("uid")==1,"ray picks door instead of terrain")
		b.toggle_build()
		level.tool.use_or_place(p)
		suite.check(b.world.plot.objects[1].on,"right click opens door")
		b.rules.remove(start)
		b.toggle_build()
	b.select(11)
	await suite.capture("building")
	_key(tree.root,KEY_ESCAPE)
	suite.check(not b.enabled and not tree.paused,"escape closes build first")
	Settings.change("game_mode",1)
	var before: Array = level.tool.bag.slots.duplicate()
	# Đổi chế độ giữa chừng không được biến đồ miễn phí thành vật liệu Sinh tồn.
	suite.check(b.rules.put("table",start,0)=="","creative furniture")
	Settings.change("game_mode",2)
	suite.check(b.rules.remove(start)!="","adventure refuses changes")
	Settings.change("game_mode",0)
	suite.check(b.rules.remove(start)=="" and level.tool.bag.slots==before,"free furniture cannot mint supplies")
	# Đi qua giao diện thật rồi gửi bản đục đến cùng lệnh đặt với chuột.
	var selected: int = level.tool.bag.selected
	level.tool.storage.select(level.tool.bag.find(World.WOOD))
	_key(tree.root,KEY_K)
	var panel = level.get_parent().carving
	suite.check(panel!=null and tree.paused,"K opens carving")
	if panel:
		suite.check(panel.block.count==3072,"two step preset")
		panel.preset(-1)
		suite.check(panel.model=="chair","chair preset")
		panel.preset(5)
		var shape: PackedByteArray = panel.block.bits.duplicate()
		var click := InputEventMouseButton.new()
		click.position = panel.size/2
		click.pressed = true
		click.button_index = MOUSE_BUTTON_LEFT
		panel._gui_input(click)
		suite.check(panel.block.bits!=shape,"pick and carve")
		_key(tree.root,KEY_Z)
		suite.check(panel.block.bits==shape,"undo carve")
		await suite.capture("chisel")
		suite.click_button("Preview")
		suite.check(not tree.paused and b.enabled and b.draft.get("carving")==shape,"preview carving")
		b.action = "place"
		b._execute({"cell":start-UP,"normal":UP})
		suite.check(not b.enabled and b.world.plot.occupied.has(start),"place draft")
		b.rules.remove(start)
	level.tool.storage.rearrange(before)
	level.tool.storage.select(selected)
	for i in 3: await tree.physics_frame

## Tạo nhà mẫu trên thế giới test rồi gửi ảnh thật của renderer đến Suite.capture.
func showroom(suite: Node, level) -> void:
	Settings.change("game_mode",1)
	Settings.change("shadows",true)
	Settings.change("perspective",0)
	var b: Builder = level.builder
	var center := Vector3i(531,8,520)
	level.player.position = Vector3(center)+Vector3(0.5,0.01,0.5)
	level.view.focus(Vector2i(center.x,center.z)/16)
	# Dựng nền, hai tường sau cao và hai tường trước thấp để nhìn được từ góc chéo.
	var failures := 0
	# Sân mẫu nằm sát sườn đồi. Tạo lối đi và luống cây để máy ảnh ngoài nhà thấy bậc cửa.
	for x in range(-4,7):
		for z in range(4,11):
			var garden := center+Vector3i(x,-2,z)
			if z==4 and absi(x)<=3: continue
			for y in range(garden.y,World.HEIGHT):
				var at := Vector3i(garden.x,y,garden.z)
				if b.world.get_block(at)!=0: b.world.edit(at,0)
			b.world.edit(garden,World.PATH if x==0 else World.GRASS)
			if absi(x)==3 and z in [5,6,7]:
				b.world.edit(garden+UP,World.LEAVES)
			if x in [-2,2] and z==5:
				b.rules.put("lamp",garden+UP,0)
	for x in range(-3,4):
		for z in range(-3,5):
			var p := center+Vector3i(x,0,z)
			# San bậc ngoài cửa theo cùng cao độ ở mọi seed, kể cả khi sườn đồi cao.
			for y in range(6 if z==4 else 7,World.HEIGHT):
				var at := Vector3i(p.x,y,p.z)
				if b.world.get_block(at)!=0: b.world.edit(at,0)
			if z==4:
				b.world.edit(p-2*UP,World.ROCK)
				continue
			if not b.world.edit(p-UP,World.PLANK): failures+=1
			if maxi(absi(x),absi(z))<3 or (x==0 and z==3): continue
			for h in (3 if x==-3 or z==-3 else 2):
				if h==1 and ((z==-3 and x in [-1,1]) or (z==3 and x in [-1,1]) or (x==3 and z==0)):
					if b.rules.put("window",p+UP,h if x==3 else 0)!="": failures+=1
					continue
				var material := World.WOOD if (x%3==0 and z%3==0) or h==2 else Builder.Catalog.LIME
				if not b.world.edit(p+UP*h,material): failures+=1
	# Chỉ dùng cùng API đặt đồ như khi bấm chuột để kiểm tra chiếm chỗ, hình và va chạm.
	for item in [["door",0,3,0],["shelf",-2,-2,0],["forge",-2,0,1],["lamp",-2,2,0],
			["bed",2,-2,0],["table",0,-1,0],["chair",1,-1,3],["chair",-1,-1,1],["lamp",0,-2,0],
			["stairs",0,4,2],["fence",-2,4,0],["fence",2,4,0]]:
		var p := center+Vector3i(item[1],0,item[2])
		if item[2]==4:
			p.y = b.world.surface(p.x,p.z)
		if b.rules.put(item[0],p,item[3])!="": failures+=1
	if not b.enabled: b.toggle_build()
	b.select(12)
	level.camera.yaw = 0.60
	level.camera.target_yaw = 0.60
	level.camera.pitch = 0.86
	level.camera.zoom = 13.5
	level.camera.initialized = false
	for i in 12: await suite.get_tree().physics_frame
	suite.check(failures==0,"showroom placement failures = %d" % failures)
	suite.check(not b.housing.houses.is_empty(),"rendered furnished house · "+b.housing.reason)
	await suite.capture("house")
	b.toggle_build()
	# Ảnh thứ hai dùng cùng căn nhà. Mái bậc và hai đầu hồi phải nâng điểm lên 3.
	for x in range(-4,5):
		var height := 6-absi(x)
		for z in range(-4,5):
			var p := center+Vector3i(x,height,z)
			if absi(x)<=3 and absi(z)<=3 and (absi(z)==3 or absi(x)==3):
				for y in range(2,height):
					var gable := center+Vector3i(x,y,z)
					if b.world.get_block(gable)==0:
						b.world.edit(gable,World.WOOD if y==2 or x==0 else World.PLANK)
			b.world.edit(p,Builder.Catalog.TILE)
	# Đặt máy quay bên ngoài để thấy lối vào, ngói, hàng rào và bậc thềm.
	level.player.position = Vector3(center)+Vector3(0.5,0.02,4.5)
	level.camera.yaw = 0.32
	level.camera.target_yaw = 0.32
	level.camera.pitch = 0.39
	level.camera.zoom = 18.5
	level.camera.initialized = false
	for i in 6: await suite.get_tree().physics_frame
	suite.check(not b.housing.houses.is_empty() and b.housing.houses.values()[0].quality==3,"roof completes quality")
	await suite.capture("roof")
	Settings.change("game_mode",0)
