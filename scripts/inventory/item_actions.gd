extends RefCounted
## Xử lý công cụ và tiêu hao tách khỏi dữ liệu tĩnh và hoạt ảnh chiến đấu.
const Items = preload("res://scripts/inventory/items.gd")
const Modes = preload("res://scripts/modes/modes.gd")

## Tra số lần chạm theo mã. Trả 0 nếu món đang cầm không dùng để đào.
static func hits(hand: String, unarmed: int) -> int:
	if hand=="": return unarmed
	var rule: Dictionary = Items.DB.TOOLS.get(Items.code(hand),{})
	return rule.get("hits",0) if rule.get("action")=="mine" else 0

## Kiểm tra khả năng đục ở tay phụ bằng dữ liệu công cụ.
static func can_carve(id: int) -> bool:
	return Items.DB.TOOLS.get(id,{}).get("action")=="carve"

## Chỉ hồi sau khi kho chấp nhận giao dịch. Đầy máu không mất thức ăn.
static func eat(store, stats) -> String:
	var item := Items.definition(store.bag.held())
	if item.get("type")!="food" or not Modes.current().uses_objects(): return "Không dùng được"
	if stats.hp>=stats.max_hp: return "Máu đã đầy"
	if Modes.current().uses_items() and not store.rearrange(store.bag.consume()): return "Không lưu được kho"
	var gain := mini(item.heal,stats.max_hp-stats.hp)
	stats.hp+=gain
	return "+%d máu" % gain
