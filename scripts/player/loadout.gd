extends RefCounted
## Đồ đạc trên người nhân vật, đọc từ kho của thế giới. Kho là nơi giữ đồ
## thật: ô đang chọn trên thanh công cụ là tay chính, cùng tay trái và các ô
## đeo. Lớp này phản chiếu kho lên mô hình, chỉ số và hồ sơ, và làm các thao
## tác cầm, đeo, tháo, đổi tay. Player chỉ chuyển lời gọi sang đây.
const ItemMesh = preload("res://scripts/rendering/item_mesh.gd")
const Items = preload("res://scripts/inventory/items.gd")
const Inventory = preload("res://scripts/inventory/backpack.gd")
const Storage = preload("res://scripts/save/inventory_store.gd")
var player
var store: Storage


func _init(owner) -> void:
	player = owner


func use(inventory: Storage) -> void:
	store = inventory
	store.changed.connect(sync)
	sync()


## Phản chiếu kho lên người. Chỉ lưu hồ sơ khi đồ trên người thực sự đổi để
## màn Nhân vật ở Home hiện đúng món đang mặc.
func sync() -> void:
	if not store: return
	var bag := store.bag
	var avatar = player.avatar
	var blocks := {"main":0,"off":0}
	# Lấy đúng hình đục theo mã trong kho của thế giới hiện tại.
	avatar.held_meshes.main = ItemMesh.held(store.furniture,bag.held())
	avatar.held_meshes.off = ItemMesh.held(store.furniture,bag.at("off"))
	if avatar.held_meshes.main or Items.is_block(bag.held()): blocks.main = bag.held()
	if avatar.held_meshes.off or Items.is_block(bag.at("off")): blocks.off = bag.at("off")
	var gear = avatar.profile.gear
	var before: Dictionary = gear.worn.duplicate()
	var changed: Array = gear.mirror(bag.worn(),bag.spare())
	for slot in ["main","off"]:
		if blocks[slot]!=avatar.held[slot]:
			avatar.held[slot] = blocks[slot]
			if not slot in changed: changed.append(slot)
	if changed.is_empty(): return
	var rebuild := false
	for slot in changed:
		if slot!="main" and slot!="off": rebuild = true
	if rebuild: avatar.refresh_gear("body")
	else:
		for slot in changed: avatar.refresh_gear(slot)
	player.stats.refresh(gear)
	if before!=gear.worn and not avatar.profile.save():
		player.hint.emit("Không lưu được hồ sơ nhân vật")


func _busy() -> bool:
	return not store or player.avatar.swing_time>0


## Như phím F của Minecraft: đổi đồ giữa tay chính và tay trái.
func swap_hands() -> bool:
	if _busy(): return false
	return store.rearrange(store.bag.swap_hands())


## Cầm một món theo id. Nếu món nằm trên thanh công cụ thì chọn ô đó, nếu
## nằm trong ô chứa thì đưa lên ô trống đầu tiên của thanh, hết chỗ mới tráo
## ô đang chọn. "" là tay không: chọn ô trống, thanh đầy thì cất món đang cầm.
func equip_hand(id: String) -> bool:
	if _busy(): return false
	var bag := store.bag
	if id=="":
		for i in Inventory.BAR:
			if bag.slots[i]==Vector2i.ZERO: return store.select(i)
		for i in range(Inventory.BAR,Inventory.PACK):
			if bag.slots[i]==Vector2i.ZERO: return store.rearrange(bag.move_stack(bag.selected,i,false))
		return false
	var from := bag.find(Items.code(id))
	if from<0: return false
	if from<Inventory.BAR:
		store.select(from)
		return player.hand()==id
	var dest := bag.selected
	for i in Inventory.BAR:
		if bag.slots[i]==Vector2i.ZERO:
			dest = i
			break
	if not store.rearrange(bag.move_stack(from,dest,false)): return false
	store.select(dest)
	return player.hand()==id


## Đeo một món vào ô trên người hoặc tháo ra với id "".
func equip_item(slot: String, id: String) -> bool:
	if slot=="main": return equip_hand(id)
	if _busy() or not slot in Inventory.SOCKETS: return false
	var bag := store.bag
	if id=="": return bag.at(slot)==0 or store.rearrange(bag.take_off(slot))
	var item := Items.code(id)
	if not Items.fits(item,slot): return false
	if bag.at(slot)==item: return true
	var from := bag.find(item)
	return from>=0 and store.rearrange(bag.move_stack(from,Inventory.socket(slot),false))
