extends RefCounted
## Công thức dùng mã cố định, không phụ thuộc tên dịch hoặc vị trí nút.
const Items = preload("res://scripts/inventory/items.gd")
const DB = Items.DB
const Stacks = preload("res://scripts/inventory/stacks.gd")
const Bag = preload("res://scripts/inventory/backpack.gd")
const Modes = preload("res://scripts/modes/modes.gd")
## Mỗi dòng gồm đầu ra, lượng mỗi lượt, nguyên liệu, thao tác và yêu cầu lò đang cháy.
const RECIPES := [
	[DB.PLANK,4,{DB.WOOD:1},"Cưa gỗ",false],
	[DB.FIBER,2,{DB.GRASS:1},"Tách sợi",false],
	[DB.CLOTH,1,{DB.FIBER:3},"Dệt vải",false],
	[DB.FOOD,1,{DB.GRASS:2},"Hái quả từ bụi cỏ",false],
	[DB.ORE,1,{DB.STONE:2},"Đãi quặng",false],
	[DB.IRON,2,{DB.ORE:1,DB.WOOD:1},"Luyện sắt",true],
	[2011,1,{DB.PLANK:4},"Đóng rương",false],
	[2008,1,{DB.STONE:5,DB.WOOD:1},"Xây lò",false],
	[2004,1,{DB.PLANK:3,DB.CLOTH:2},"Đóng giường",false],
	[2007,1,{DB.WOOD:1,DB.FIBER:2},"Làm đèn",false],
	[1005,1,{DB.WOOD:2,DB.STONE:3},"Ghép cuốc",false],
	[1014,1,{DB.WOOD:1,DB.STONE:1},"Mài đục",false],
	[1007,1,{DB.IRON:1,DB.WOOD:1},"Rèn dao",true],
	[1006,1,{DB.IRON:2,DB.WOOD:2},"Rèn thương",true],
	[1004,1,{DB.IRON:3,DB.WOOD:1},"Rèn kiếm",true],
	[1008,1,{DB.PLANK:3,DB.IRON:1},"Gia cố khiên",false],
	[1001,1,{DB.IRON:3,DB.CLOTH:1},"Rèn mũ",true],
	[1002,1,{DB.IRON:5,DB.CLOTH:2},"Rèn giáp",true],
	[1000,1,{DB.FIBER:4},"Đan mũ",false],
	[DB.SEAL,1,{DB.IRON:1,DB.CLOTH:1},"Đúc ấn nhiệm vụ",true],
	[14,4,{DB.STONE:2,2:1},"Trộn vôi",false],
	[15,4,{2:2,DB.WOOD:1},"Nung ngói",true]
]

## Tìm đúng lò rèn đã bật trong bán kính bốn ô quanh người chế tạo.
static func near_forge(world, pos: Vector3) -> bool:
	for obj in world.plot.objects.values():
		if obj.kind=="forge" and obj.on and pos.distance_to(Vector3(obj.cell)+Vector3.ONE*0.5)<=4.0: return true
	return false

## Tính cả sản lượng trên kho tạm. Dùng cho xem trước và kiểm tra lại lúc bấm.
static func plan(slots: Array, index: int, batches: int, forge: bool) -> Dictionary:
	if index<0 or index>=RECIPES.size() or batches<1 or batches>64: return {"error":"Số lượng không hợp lệ"}
	var recipe: Array = RECIPES[index]
	if recipe[4] and not forge: return {"error":"Cần lò rèn đang bật trong 4 ô"}
	var draft := slots.duplicate()
	for id in recipe[2]:
		if not Stacks.take(draft,id,recipe[2][id]*batches,Bag.PACK): return {"error":"Thiếu "+Items.title(id)}
	if not Stacks.add(draft,recipe[0],recipe[1]*batches,Bag.PACK): return {"error":"Không đủ chỗ trong kho"}
	return {"error":"","slots":draft}

## Chỉ công bố kho sau khi ghi thành công. Không trừ nguyên liệu nếu lỗi.
static func make(store, index: int, batches: int, pos: Vector3) -> String:
	if not Modes.current().uses_objects(): return Modes.current().refusal()
	var result := plan(store.bag.slots,index,batches,near_forge(store.world,pos))
	if result.error!="": return result.error
	return "" if store.rearrange(result.slots) else "Không lưu được kho"
