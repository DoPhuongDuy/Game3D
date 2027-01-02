extends RefCounted
## Giao dịch thuần trên mảng Vector2i cho túi, rương và kho của các thực thể khác.
const Items = preload("res://scripts/inventory/items.gd")

## Tạo kho trống không tặng đồ. Chủ sở hữu quy định số ô.
static func empty(capacity: int) -> Array:
	var slots := []
	slots.resize(capacity)
	slots.fill(Vector2i.ZERO)
	return slots

## Kiểm tra đúng kiểu, mã, số lượng trước khi sử dụng bản lưu.
static func valid(stack: Variant) -> bool:
	return stack is Vector2i and (stack==Vector2i.ZERO or (Items.known(stack.x) and stack.y>0 and stack.y<=Items.limit(stack.x)))

## Đếm trong vùng chứa thường, loại trừ ô trang bị của người chơi.
static func count(slots: Array, id: int, capacity: int) -> int:
	var total := 0
	for i in mini(slots.size(),capacity):
		if slots[i].x==id: total+=slots[i].y
	return total

## Chỉ sửa bản nháp. Gộp trước, dùng ô trống sau. Bên gọi hủy bản nháp nếu trả false.
static func add(slots: Array, id: int, amount: int, capacity: int) -> bool:
	if not Items.known(id) or amount<1: return false
	for match_id in [id,0]:
		for i in mini(slots.size(),capacity):
			var old: Vector2i = slots[i]
			if old.x!=match_id: continue
			var n := mini(amount,Items.limit(id)-old.y)
			slots[i] = Vector2i(id,old.y+n)
			amount-=n
			if amount==0: return true
	return false

## Bớt nguyên liệu qua nhiều ô trên bản sao. Ô hết vật phẩm được dùng lại ngay.
static func take(slots: Array, id: int, amount: int, capacity: int) -> bool:
	if amount<1 or not Items.known(id): return false
	for i in mini(slots.size(),capacity):
		var old: Vector2i = slots[i]
		if old.x!=id: continue
		var n := mini(amount,old.y)
		slots[i] = Vector2i(id,old.y-n) if n<old.y else Vector2i.ZERO
		amount-=n
		if amount==0: return true
	return false

## Trả hai mảng mới hoặc {} nếu không chuyển đủ. Không bao giờ thay ô nguồn tại chỗ.
static func transfer(source: Array, dest: Array, index: int, amount: int, capacity: int) -> Dictionary:
	if is_same(source,dest) or index<0 or index>=source.size() or amount<=0: return {}
	var stack: Vector2i = source[index]
	if amount>stack.y: return {}
	var target := dest.duplicate()
	if not add(target,stack.x,amount,capacity): return {}
	var rest := source.duplicate()
	rest[index] = Vector2i(stack.x,stack.y-amount) if amount<stack.y else Vector2i.ZERO
	return {"source":rest,"dest":target}
