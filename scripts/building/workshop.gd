extends RefCounted
## Xưởng chỉ chuyển nguyên liệu thành vật phẩm. Việc chọn vị trí thuộc Builder.
const Store = preload("res://scripts/save/inventory_store.gd")
const Modes = preload("res://scripts/modes/modes.gd")
const Catalog = preload("res://scripts/building/catalog.gd")
const Block = preload("res://scripts/building/carving.gd")

## Nhận phôi từ màn đục. Ghi hình và kho cùng lúc, trả thông báo lỗi cho màn đục.
static func finish(store: Store, model: String, bits: PackedByteArray, decorated: bool, quantity := 1) -> String:
	var bag := store.bag
	if not Modes.current().edits_blocks(): return Modes.current().refusal()
	if model not in Catalog.CARVABLE or not Block.valid(bits): return "Chọn mẫu trước"
	if bag.held() not in [Store.World.WOOD,Store.World.PLANK] or not preload("res://scripts/inventory/item_actions.gd").can_carve(bag.at("off")): return "Cần gỗ và đục"
	var held: Vector2i = bag.slots[bag.selected]
	if quantity<1 or quantity>held.y: return "Kiểm tra lại số khối trên tay"
	# Trừ một lần trên bản sao. Chỉ lấy đúng chồng đang cầm, kể cả khi kho còn gỗ khác.
	var temp := Store.Bag.new()
	temp.slots = bag.slots.duplicate()
	if Modes.current().uses_items():
		temp.slots[bag.selected] = Vector2i(held.x,held.y-quantity) if held.y>quantity else Vector2i.ZERO
	var design := {"model":model,"stock":held.x,"carving":bits.duplicate(),"decorated":decorated}
	var id := store.furniture.code_for(design)
	# Gộp vào chồng giống hệt trước. Không đủ chỗ cho cả đợt thì hủy toàn bộ.
	var slot := -1
	for i in quantity:
		var slots := temp.collect(id)
		if slots.is_empty(): return "Kho đầy, không đủ chỗ cho cả đợt"
		for j in Store.Bag.PACK:
			if slots[j]!=temp.slots[j]:
				if slot<0 or j<slot: slot = j
				break
		temp.slots = slots
	var previous := bag.selected
	if slot>=0 and slot<Store.Bag.BAR: bag.selected = slot
	store.furniture.designs[id] = design
	if not store.rearrange(temp.slots):
		bag.selected = previous
		store.furniture.retain(bag.slots+store.cargo.references())
		return "Không ghi được kho"
	return ""
