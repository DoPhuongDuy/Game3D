extends RefCounted
const Store = preload("res://scripts/save/inventory_store.gd")
const Items = Store.Items
const Craft = preload("res://scripts/inventory/crafting.gd")
const Stacks = Craft.Stacks
const DB = Items.DB
const Rules = preload("res://scripts/building/placement.gd")
const Actions = preload("res://scripts/inventory/item_actions.gd")
const Workshop = preload("res://scripts/building/workshop.gd")

## Chạy công thức trên kho độc lập, kể cả đầu vào ở nhiều ô và đầu ra hết chỗ.
func database(suite) -> void:
	var seen := {}
	for id in Items.catalog():
		var data := Items.definition(id)
		suite.check(not seen.has(id) and data.get("id")==id and data.limit>0 and Items.code(data.key)==id and not data.title.is_empty(),"database "+str(id))
		seen[id] = true
	for key in Items.Gear.ITEMS:
		if key!="": suite.check(Items.gear_id(Items.code(key))==key,"stable id "+key)
	suite.check(Items.code("sword")==1004 and Items.code("item.pine")==5 and Items.code("iron")==3001,"legacy IDs")
	suite.check(Actions.hits("pick",3)==1 and Actions.hits("sword",3)==0 and Actions.hits("",3)==3,"tool capabilities")
	for i in Craft.RECIPES.size():
		var row: Array = Craft.RECIPES[i]
		var slots := Stacks.empty(Store.Bag.SIZE)
		for id in row[2]: Stacks.add(slots,id,row[2][id],Store.Bag.PACK)
		var result := Craft.plan(slots,i,1,true)
		suite.check(result.error=="" and Stacks.count(result.slots,row[0],Store.Bag.PACK)==row[1],"recipe "+str(i))
		if row[4]: suite.check(Craft.plan(slots,i,1,false).error!="","requires lit forge")
	var full := Stacks.empty(Store.Bag.SIZE)
	for i in Store.Bag.PACK: full[i] = Vector2i(DB.WOOD,64)
	var before := full.duplicate()
	suite.check(Craft.plan(full,0,1,false).error!="" and before==full,"full bag atomic")
	full[0] = Vector2i(DB.WOOD,1)
	suite.check(Craft.plan(full,0,1,false).slots[0]==Vector2i(DB.PLANK,4),"freed ingredient slot")
	suite.check(Craft.plan(full,0,-1,false).error!="" and Craft.plan(full,2,1,false).error!="","reject missing or invalid")
	for owner in ["npc:smith","house:BT-1","dungeon:gate"]:
		var store := Store.new(Store.World.new(3508,""))
		suite.check(store.cargo.transfer(store,owner,true,0,2) and store.cargo.transfer(store,owner,false,0,2) and store.bag.slots[0].y==16,"owner transfer "+owner)

	var loot := Store.new(Store.World.new(3508,""))
	var pos := Vector3(520,8.3,520)
	suite.check(not loot.cargo.spawn_loot(loot,Vector2i(DB.SEAL,2),pos),"reject invalid loot")
	suite.check(loot.cargo.spawn_loot(loot,Vector2i(DB.SEAL,1),pos) and loot.cargo.pickup(loot,0,pos),"quest loot")
	for id in [DB.IRON,DB.FOOD,Items.code("sword")]:
		suite.check(preload("res://scripts/rendering/item_mesh.gd").icon(id)!=null,"3D loot "+str(id))

## Thử cất bản đục cuối, dời rương, tải lại hai lần và nhặt sau khi thoát.
func persistence(suite, player) -> void:
	var path := "user://test_items_%d" % Time.get_ticks_usec()
	var fixture := preload("res://tests/building_suite.gd").new()
	var store := Store.new(fixture._data(path))
	var target := Vector3i(521,8,520)
	var plan := Rules.new(store,player)
	suite.check(plan.put("chest",target,0)=="","place chest")
	store.bag.selected = store.bag.find(DB.WOOD)
	store.bag.slots[Store.Bag.socket("off")] = Vector2i(Items.code("chisel"),1)
	var block := Items.Furniture.Block.new()
	block.preset("stairs")
	block.chip(Vector3i.ZERO)
	suite.check(Workshop.finish(store,"stairs",block.bits,false,3)=="","prepare carved cargo")
	var item := store.bag.held()
	suite.check(Items.code(Items.definition(item).key)==item,"custom design key")
	suite.check(store.cargo.transfer(store,1,true,store.bag.selected,3),"store carved stack")
	suite.check(plan.remove(target)!="" and plan.put("chest",target+Vector3i.LEFT,1,1)=="","full chest moves but cannot break")
	store = Store.new(fixture._data(path))
	suite.check(not store.locked and store.cargo.contents(1)[0]==Vector2i(item,3) and store.furniture.designs[item].carving==block.bits,"load chest design")
	suite.check(store.cargo.transfer(store,1,false,0,3),"withdraw")
	var pos := Vector3(520,8.3,520)
	suite.check(store.cargo.release(store,store.bag.find(item),3,pos),"drop exactly one stack")
	store = Store.new(fixture._data(path))
	suite.check(not store.locked and store.cargo.drops.size()==1 and store.furniture.designs.has(item),"load drops")
	suite.check(not store.cargo.pickup(store,0,Vector3.ZERO),"out of reach")
	suite.check(store.cargo.pickup(store,0,pos) and not store.cargo.pickup(store,0,pos),"pickup once")
	suite.check(Rules.new(store,player).remove(target+Vector3i.LEFT)=="","empty chest removed")
	var cfg := ConfigFile.new()
	cfg.load(store.path)
	cfg.set_value("cargo","drops",[{"pos":pos,"stack":Vector2i(DB.FOOD,500)}])
	cfg.save(store.path)
	store = Store.new(fixture._data(path))
	suite.check(store.locked and store.cargo.drops.is_empty(),"damaged drop locks save")
	for file in DirAccess.get_files_at(path): DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)

## Kiểm tra giao diện thật rồi trả kho và thanh nhanh về trạng thái ban đầu.
func run(suite, page) -> void:
	var level = page.valley
	var store: Store = level.tool.storage
	var before := store.bag.slots.duplicate()
	var selected := store.bag.selected
	var tree: SceneTree = suite.get_tree()
	database(suite)
	persistence(suite,level.player)
	# Mở bảng thật, làm rương và đặt trên mặt cầu thử nghiệm.
	suite.key(KEY_J)
	suite.click_button("Next")
	suite.click_button("Recipe6")
	await suite.capture("craft")
	suite.click_button("Make")
	suite.key(KEY_ESCAPE)
	var chest := Items.Furniture.standard("chest")
	suite.check(store.bag.find(chest)>=0,"craft chest UI")
	store.select(store.bag.find(chest))
	var cell := Vector3i(521,8,520)
	suite.check(level.builder.place({"cell":cell+Vector3i.DOWN,"normal":Vector3i.UP}),"place held chest")
	for i in 3: await tree.physics_frame
	var uid: int = level.map.plot.occupied.get(cell,0)
	if uid:
		var pixel: Vector2 = level.camera.unproject_position(Vector3(cell)+Vector3(0.5,0.5,0.5))
		level.tool.use_or_place(pixel)
		suite.check(tree.paused and page.item_page!=null,"right click opens chest")
		if page.item_page:
			var panel = page.item_page
			var e := InputEventMouseButton.new()
			e.pressed = true
			e.button_index = MOUSE_BUTTON_RIGHT
			e.position = panel.cell(45).get_center()
			panel._gui_input(e)
			suite.check(store.cargo.contents(uid)[0].y==1,"deposit one")
			await suite.capture("chest")
			e.position = panel.cell(0).get_center()
			panel._gui_input(e)
			suite.key(KEY_ESCAPE)
		level.builder.rules.remove(cell)
	# Thả qua phím thật rồi nhận đúng một lần.
	store.select(0)
	var keys := preload("res://tests/building_suite.gd").new()
	keys._key(tree.root,KEY_H)
	for i in 4: await tree.physics_frame
	suite.check(store.cargo.drops.size()==1 and level.ground.nearby>=0,"drop and target")
	await suite.capture("drop")
	keys._key(tree.root,KEY_L)
	for i in 3: await tree.physics_frame
	suite.check(store.cargo.drops.is_empty() and store.bag.slots[0]==before[0],"collect hotkey")
	var stats = level.player.stats
	stats.hp = stats.max_hp-15
	store.rearrange(store.bag.put(0,DB.FOOD,2))
	suite.check(Actions.eat(store,stats)=="+15 máu" and stats.hp==stats.max_hp,"eat limited to max")
	Actions.eat(store,stats)
	suite.check(store.bag.slots[0].y==1,"full hp preserves food")
	store.rearrange(before)
	store.select(selected)
