extends RefCounted
const Bag = preload("res://scripts/inventory/backpack.gd")

## Dự tính trên bản sao để có thể từ chối cả giao dịch nếu không đủ chỗ.
## Số âm là chi phí, số dương là hoàn trả. Mảng rỗng báo lỗi cho Placement.
static func change(bag: Bag, material: int, amount: int) -> Array:
	if amount == 0: return bag.slots.duplicate()
	var draft := Bag.new()
	# Dùng collect và consume hiện có để giữ quy tắc xếp chồng của kho.
	draft.slots = bag.slots.duplicate()
	for i in absi(amount):
		if amount < 0:
			var source := draft.find(material)
			if source < 0: return []
			draft.slots = draft.consume(source)
		else:
			draft.slots = draft.collect(material)
		if draft.slots.is_empty(): return []
	return draft.slots

## Cộng số vật liệu ở thanh nhanh và túi, trả số cho bảng chọn và phép thử trước khi đặt.
static func count(bag: Bag, material: int) -> int:
	var total := 0
	for i in Bag.PACK:
		if bag.slots[i].x == material: total += bag.slots[i].y
	return total
